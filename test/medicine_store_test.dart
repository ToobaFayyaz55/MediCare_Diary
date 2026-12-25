import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medicare_diary/controller/database_helper.dart';
import 'package:medicare_diary/controller/medicine_store.dart';
import 'package:medicare_diary/model/dose.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory folder;
  late DatabaseHelper database;
  late FakeScheduler scheduler;
  late DateTime now;
  late MedicineStore store;

  MedicineStore newStore() =>
      MedicineStore(database: database, scheduler: scheduler, clock: () => now);

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('medicare_test');
    database = DatabaseHelper(databasePath: join(folder.path, 'test.db'));
    scheduler = FakeScheduler();
    now = DateTime(2026, 3, 10, 7);
    store = newStore();
  });

  tearDown(() async {
    await database.close();
    await folder.delete(recursive: true);
  });

  test('keeps each person\'s medicines apart, also after a restart', () async {
    await store.load();
    expect(await store.addPerson(' Mom '), isTrue);
    expect(await store.addPerson('mom'), isFalse);
    await store.addPerson('Dad');
    final dad = store.people.firstWhere((p) => p.name == 'Dad');
    final mom = store.people.firstWhere((p) => p.name == 'Mom');
    await store.saveMedicine(medicine(id: null, personId: mom.id!, start: now));

    final restarted = newStore();
    await restarted.load();
    expect(restarted.medicinesOf(mom.id!).single.name, 'Panadol');
    expect(restarted.medicinesOf(dad.id!), isEmpty);
  });

  test('taking a dose is saved and cancels its reminder', () async {
    await store.load();
    await store.addPerson('Mom');
    await store.saveMedicine(medicine(id: null, start: now, end: now));
    expect(scheduler.pending, hasLength(1));
    final id = scheduler.pending.single.id;

    await store.setTaken(store.dosesFor(1, now).single, true);
    expect(scheduler.pending, isEmpty);
    expect(scheduler.cancelled, [id]);
    final restarted = newStore();
    await restarted.load();
    expect(restarted.dosesFor(1, now).single.takenAt, now);

    await store.setTaken(store.dosesFor(1, now).single, false);
    expect(scheduler.pending.single.id, id);
  });

  test('the diary shows taken and missed doses, not future ones', () async {
    await store.load();
    await store.addPerson('Mom');
    await store.saveMedicine(
      medicine(id: null, start: now, times: [480, 840, 1200]),
    );
    now = DateTime(2026, 3, 10, 16);
    await store.setTaken(store.dosesFor(1, now).first, true);
    expect(store.diaryFor(1, now).map((dose) => dose.statusAt(now)), [
      DoseStatus.taken,
      DoseStatus.missed,
    ]);
    expect(store.diaryFor(1, DateTime(2026, 3, 9)), isEmpty);
  });

  test('deleting a person removes medicines, diary and reminders', () async {
    await store.load();
    await store.addPerson('Mom');
    await store.saveMedicine(medicine(id: null, start: now));
    await store.setTaken(store.dosesFor(1, now).single, true);
    await store.deletePerson(1);
    expect(await database.getMedicines(), isEmpty);
    expect(await database.getTakenDoses(), isEmpty);
    expect(scheduler.pending, isEmpty);
  });

  test('a scheduling failure keeps the medicine and warns the user', () async {
    await store.load();
    await store.addPerson('Mom');
    scheduler.failing = true;
    await store.saveMedicine(medicine(id: null, start: now));
    expect(store.medicinesOf(1), hasLength(1));
    expect(store.remindersBlocked, isTrue);

    scheduler.failing = false;
    await store.load();
    expect(store.remindersBlocked, isFalse);
    scheduler.allowed = false;
    await store.load();
    expect(store.remindersBlocked, isTrue);
  });

  test('upgrades a version 1 database without losing medicines', () async {
    final old = await openDatabase(
      database.databasePath!,
      version: 1,
      onCreate: (db, _) => db.execute('''
        CREATE TABLE medicines(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL, dosage TEXT NOT NULL,
          startDate TEXT NOT NULL, endDate TEXT, times TEXT NOT NULL)
      '''),
    );
    await old.insert('medicines', {
      'name': 'Aspirin',
      'dosage': '1 pill',
      'startDate': '2026-03-10',
      'endDate': '',
      'times': '08:30 AM, 12:00 AM, 09:15 PM',
    });
    await old.close();

    await store.load();
    expect(store.people.single.name, 'My medicines');
    final migrated = store.medicinesOf(store.people.single.id!).single;
    expect(migrated.name, 'Aspirin');
    expect(migrated.times, [0, 510, 1275]);
    expect(migrated.endDate, DateTime(2026, 3, 10));
  });
}
