import 'package:flutter_test/flutter_test.dart';
import 'package:medicare_diary/controller/reminder_planner.dart';
import 'package:medicare_diary/model/dose.dart';
import 'package:medicare_diary/model/medicine.dart';
import 'package:medicare_diary/model/person.dart';

import 'helpers.dart';

void main() {
  final now = DateTime(2026, 3, 10, 12);
  const people = [Person(id: 1, name: 'Mom')];

  List<Reminder> plan(
    List<Medicine> medicines, [
    Map<DoseKey, DateTime> taken = const {},
  ]) => planReminders(
    people: people,
    medicines: medicines,
    takenDoses: taken,
    now: now,
  );

  test('skips past and taken doses', () {
    final reminders = plan(
      [
        medicine(
          start: DateTime(2026, 3, 9),
          end: DateTime(2026, 3, 11),
          times: [480, 1200],
        ),
      ],
      {(medicineId: 1, date: '2026-03-10', minutes: 1200): now},
    );
    expect(reminders.map((r) => r.at), [
      DateTime(2026, 3, 11, 8),
      DateTime(2026, 3, 11, 20),
    ]);
    expect(reminders.first.title, 'Time for Panadol');
    expect(reminders.first.body, 'Mom: 1 pill');
  });

  test('stays under the limit and asks the user to renew', () {
    final reminders = plan([
      for (var id = 1; id <= 3; id++)
        medicine(id: id, start: now, times: [60, 480, 840, 1200]),
    ]);
    expect(reminders, hasLength(maxReminders + 1));
    expect(reminders.last.title, 'Keep your reminders on');
    expect(reminders.last.at.isAfter(reminders[maxReminders - 1].at), isTrue);
  });

  test('asks to renew when a course continues past the window', () {
    final open = plan([medicine(start: now)]);
    expect(open.last.title, 'Keep your reminders on');
    final future = plan([medicine(start: DateTime(2026, 5, 1))]);
    expect(future.single.title, 'Keep your reminders on');
    expect(future.single.at, DateTime(2026, 3, 23, 9));
  });

  test('a finished course has no reminders', () {
    expect(
      plan([medicine(start: DateTime(2026, 3, 1), end: DateTime(2026, 3, 5))]),
      isEmpty,
    );
  });

  test('ids are unique, stable and fit in 32 bits', () {
    final medicines = [
      for (var id = 1; id <= 4; id++)
        medicine(id: id, start: now, times: [0, 1439]),
    ];
    final ids = plan(medicines).map((r) => r.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
    expect(ids.every((id) => id >= 0 && id <= 0x7fffffff), isTrue);
    expect(plan(medicines).map((r) => r.id), ids);
  });
}
