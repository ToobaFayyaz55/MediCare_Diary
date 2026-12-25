import 'package:flutter_test/flutter_test.dart';
import 'package:medicare_diary/model/dose.dart';
import 'package:medicare_diary/util/dates.dart';

import 'helpers.dart';

void main() {
  final day = DateTime(2026, 3, 10);

  test('the first and last day of a course are both active', () {
    final course = medicine(start: day, end: DateTime(2026, 3, 12));
    expect(course.isActiveOn(DateTime(2026, 3, 9, 23, 59)), isFalse);
    expect(course.isActiveOn(DateTime(2026, 3, 10, 15)), isTrue);
    expect(course.isActiveOn(DateTime(2026, 3, 12, 23, 59)), isTrue);
    expect(course.isActiveOn(DateTime(2026, 3, 13)), isFalse);
  });

  test('a course without an end date stays active', () {
    expect(medicine(start: day).isActiveOn(DateTime(2030)), isTrue);
  });

  test('times are sorted and duplicates are dropped', () {
    expect(medicine(start: day, times: [1200, 480, 480]).times, [480, 1200]);
  });

  test('doses of several medicines are listed by time', () {
    final doses = dosesOn(day, [
      medicine(id: 1, name: 'B', start: day, times: [480, 1200]),
      medicine(id: 2, name: 'A', start: day, times: [480, 840]),
    ], {});
    expect(doses.map((d) => '${d.medicine.name}${d.minutes}'), [
      'A480',
      'B480',
      'A840',
      'B1200',
    ]);
  });

  group('dose status', () {
    final dose = Dose(
      medicine: medicine(start: day),
      dueAt: addMinutes(480),
    );

    test('changes from upcoming to due to missed', () {
      expect(dose.statusAt(addMinutes(479)), DoseStatus.upcoming);
      expect(dose.statusAt(addMinutes(480)), DoseStatus.due);
      expect(dose.statusAt(addMinutes(540)), DoseStatus.due);
      expect(dose.statusAt(addMinutes(541)), DoseStatus.missed);
    });

    test('is not missed if the medicine was added after its time', () {
      final late = Dose(
        medicine: medicine(start: day, scheduledAt: addMinutes(900)),
        dueAt: addMinutes(480),
      );
      expect(late.statusAt(addMinutes(1000)), DoseStatus.due);
    });
  });

  test('formats times and periods', () {
    expect(formatMinutes(0), '12:00 AM');
    expect(formatMinutes(510), '08:30 AM');
    expect(formatMinutes(1200), '08:00 PM');
    expect([299, 300, 720, 1020, 1260].map(dayPeriod), [
      'Night',
      'Morning',
      'Afternoon',
      'Evening',
      'Night',
    ]);
  });
}

DateTime addMinutes(int minutes) => DateTime(2026, 3, 10, 0, minutes);
