import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'medical.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE medicines(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            dosage TEXT NOT NULL,
            startDate TEXT NOT NULL,
            endDate TEXT,
            times TEXT NOT NULL
          )
        ''');
      },
    );
  }

  /// ✅ Insert medicine with validation
  Future<int> insertMedicine(Map<String, dynamic> medicine) async {
    if (medicine['name'] == null || medicine['name'].toString().trim().isEmpty) return -1;
    if (medicine['dosage'] == null || medicine['dosage'].toString().trim().isEmpty) return -1;
    if (medicine['startDate'] == null || medicine['startDate'].toString().trim().isEmpty) return -1;
    if (medicine['times'] == null || medicine['times'].toString().trim().isEmpty) return -1;

    final db = await database;
    return await db.insert('medicines', medicine);
  }

  /// ✅ Fetch all medicines
  Future<List<Map<String, dynamic>>> getMedicines() async {
    final db = await database;
    return await db.query('medicines');
  }
}
