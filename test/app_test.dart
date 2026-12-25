import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicare_diary/controller/database_helper.dart';
import 'package:medicare_diary/controller/medicine_store.dart';
import 'package:medicare_diary/main.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfiNoIsolate;

  late DatabaseHelper database;
  late MedicineStore store;

  /// SQLite does real I/O, which needs real time as well as test frames.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
    }
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      database = DatabaseHelper(databasePath: inMemoryDatabasePath);
      store = MedicineStore(
        database: database,
        scheduler: FakeScheduler(),
        clock: () => DateTime(2026, 3, 10, 7),
      );
      await store.load();
    });
    addTearDown(() => tester.runAsync(database.close));
    await tester.pumpWidget(MediCareApp(store: store));
  }

  Future<void> addMom(WidgetTester tester) async {
    await tap(tester, find.text('Add person'));
    await tester.enterText(find.byType(TextFormField), 'Mom');
    await tap(tester, find.widgetWithText(FilledButton, 'Add'));
  }

  Future<void> addPanadol(WidgetTester tester) async {
    await tap(tester, find.text('Mom'));
    await tap(tester, find.text('Add medicine'));
    await tester.enterText(find.byType(TextFormField).first, 'Panadol');
    await tester.enterText(find.byType(TextFormField).last, '1 pill');
    await tap(tester, find.text('08:00 AM'));
    await tap(tester, find.text('Save medicine'));
  }

  testWidgets('adds a person and a medicine, then marks a dose', (
    tester,
  ) async {
    await start(tester);
    expect(find.textContaining('Add a person to start'), findsOneWidget);
    await addMom(tester);
    await addPanadol(tester);
    expect(find.text('Panadol'), findsNWidgets(2)); // today and tomorrow

    await tap(tester, find.byType(Checkbox));
    expect(find.textContaining('Taken at 07:00 AM'), findsOneWidget);
    await tap(tester, find.text('Diary'));
    expect(find.text('1 of 1 doses taken in the last 7 days'), findsOneWidget);
    await tap(tester, find.byType(BackButton));
    expect(find.text('1 of 1 doses taken today'), findsOneWidget);
  });

  testWidgets('will not save an incomplete medicine', (tester) async {
    await start(tester);
    await addMom(tester);
    await tap(tester, find.text('Mom'));
    await tap(tester, find.text('Add medicine'));
    await tap(tester, find.text('Save medicine'));
    expect(find.text('Please enter medicine name'), findsOneWidget);
    expect(find.text('Please enter dosage'), findsOneWidget);
    expect(find.text('Please add at least one time'), findsOneWidget);
    expect(store.medicinesOf(1), isEmpty);
  });

  testWidgets('rejects a duplicate name', (tester) async {
    await start(tester);
    await addMom(tester);
    await tap(tester, find.text('Add person'));
    await tester.enterText(find.byType(TextFormField), 'mom');
    await tap(tester, find.widgetWithText(FilledButton, 'Add'));
    expect(find.text('This name is already in the list'), findsOneWidget);
  });

  testWidgets('edits and deletes a medicine', (tester) async {
    await start(tester);
    await addMom(tester);
    await addPanadol(tester);
    await tap(tester, find.text('Medicines'));
    await tap(tester, find.byTooltip('Edit Panadol'));
    await tester.enterText(find.byType(TextFormField).last, '2 pills');
    await tap(tester, find.text('Save medicine'));
    expect(store.medicinesOf(1).single.dosage, '2 pills');

    await tap(tester, find.byTooltip('Delete Panadol'));
    await tap(tester, find.widgetWithText(FilledButton, 'Delete'));
    expect(find.text('No medicines added yet'), findsOneWidget);
  });
}
