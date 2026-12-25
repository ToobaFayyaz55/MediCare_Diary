import 'package:intl/intl.dart';
import 'package:medicare_diary/model/dose.dart';
import 'package:medicare_diary/model/medicine.dart';
import 'package:medicare_diary/model/person.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper({this.databasePath});

  /// Overrides the default file, for tests.
  final String? databasePath;

  Future<Database>? _opening;

  Future<Database> get database => _opening ??= _open();

  Future<Database> _open() async {
    return openDatabase(
      databasePath ?? join(await getDatabasesPath(), 'medical.db'),
      version: 2,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) => _createTables(db),
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _upgradeToV2(db);
      },
    );
  }

  static Future<void> _createTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE people(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL COLLATE NOCASE UNIQUE
      )
    ''');
    await db.execute('''
      CREATE TABLE medicines(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        personId INTEGER NOT NULL REFERENCES people(id) ON DELETE CASCADE,
        name TEXT NOT NULL,
        dosage TEXT NOT NULL,
        startDate TEXT NOT NULL,
        endDate TEXT,
        times TEXT NOT NULL,
        scheduledAt TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE taken_doses(
        medicineId INTEGER NOT NULL REFERENCES medicines(id) ON DELETE CASCADE,
        date TEXT NOT NULL,
        minutes INTEGER NOT NULL,
        takenAt TEXT NOT NULL,
        PRIMARY KEY(medicineId, date, minutes)
      )
    ''');
  }

  /// Version 1 had one shared medicine list and stored times as "08:00 AM".
  static Future<void> _upgradeToV2(Database db) async {
    await db.transaction((txn) async {
      await txn.execute('ALTER TABLE medicines RENAME TO medicines_v1');
      await _createTables(txn);
      final oldRows = await txn.query('medicines_v1');
      if (oldRows.isNotEmpty) {
        final personId = await txn.insert('people', {'name': 'My medicines'});
        final format = DateFormat('hh:mm a');
        for (final row in oldRows) {
          final start = row['startDate'] as String;
          final end = row['endDate'] as String?;
          final times = (row['times'] as String).split(',').map((text) {
            final time = format.parse(text.trim());
            return time.hour * 60 + time.minute;
          });
          await txn.insert(
            'medicines',
            Medicine(
              id: row['id'] as int,
              personId: personId,
              name: row['name'] as String,
              dosage: row['dosage'] as String,
              startDate: DateTime.parse(start),
              // Version 1 treated an empty end date as a one-day course.
              endDate: DateTime.parse(end == null || end.isEmpty ? start : end),
              times: times.toList(),
              scheduledAt: DateTime.now(),
            ).toMap(),
          );
        }
      }
      await txn.execute('DROP TABLE medicines_v1');
    });
  }

  Future<List<Person>> getPeople() async {
    final rows = await (await database).query('people', orderBy: 'name');
    return rows.map(Person.fromMap).toList();
  }

  Future<int> insertPerson(Person person) async =>
      (await database).insert('people', person.toMap());

  /// Also deletes the person's medicines and diary, through foreign keys.
  Future<void> deletePerson(int id) async =>
      (await database).delete('people', where: 'id = ?', whereArgs: [id]);

  Future<List<Medicine>> getMedicines() async {
    final rows = await (await database).query('medicines', orderBy: 'name');
    return rows.map(Medicine.fromMap).toList();
  }

  /// Inserts a new medicine, or updates it if it already has an id.
  Future<void> saveMedicine(Medicine medicine) async {
    final db = await database;
    if (medicine.id == null) {
      await db.insert('medicines', medicine.toMap());
    } else {
      await db.update(
        'medicines',
        medicine.toMap(),
        where: 'id = ?',
        whereArgs: [medicine.id],
      );
    }
  }

  Future<void> deleteMedicine(int id) async =>
      (await database).delete('medicines', where: 'id = ?', whereArgs: [id]);

  Future<Map<DoseKey, DateTime>> getTakenDoses() async {
    final rows = await (await database).query('taken_doses');
    return {
      for (final row in rows)
        (
          medicineId: row['medicineId'] as int,
          date: row['date'] as String,
          minutes: row['minutes'] as int,
        ): DateTime.parse(
          row['takenAt'] as String,
        ),
    };
  }

  Future<void> markTaken(DoseKey key, DateTime takenAt) async =>
      (await database).insert('taken_doses', {
        'medicineId': key.medicineId,
        'date': key.date,
        'minutes': key.minutes,
        'takenAt': takenAt.toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> unmarkTaken(DoseKey key) async => (await database).delete(
    'taken_doses',
    where: 'medicineId = ? AND date = ? AND minutes = ?',
    whereArgs: [key.medicineId, key.date, key.minutes],
  );

  Future<void> close() async {
    await (await _opening)?.close();
    _opening = null;
  }
}
