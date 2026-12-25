import 'package:medicare_diary/model/dose.dart';
import 'package:medicare_diary/model/medicine.dart';
import 'package:medicare_diary/model/person.dart';
import 'package:medicare_diary/util/dates.dart';

class Reminder {
  final int id;
  final DateTime at;
  final String title;
  final String body;

  const Reminder({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
  });
}

/// iOS keeps at most 64 pending notifications per app.
const maxReminders = 60;
const reminderDays = 14;

const _renewalId = 0x7fffffff;

/// Packs medicine, day and time into one positive 32-bit number, so the same
/// dose always gets the same notification id.
int reminderId(DoseKey key) {
  final date = DateTime.parse(key.date);
  final epochDay =
      DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  return (key.medicineId % 2048) << 20 | (epochDay % 512) << 11 | key.minutes;
}

/// Works out which notifications should be pending at [now].
///
/// Phones limit how many can wait at once, so this covers a rolling window
/// that is renewed whenever the app opens. If doses remain beyond the window,
/// the last entry asks the user to open the app, so reminders never stop
/// without warning.
List<Reminder> planReminders({
  required Iterable<Person> people,
  required Iterable<Medicine> medicines,
  required Map<DoseKey, DateTime> takenDoses,
  required DateTime now,
}) {
  final names = {for (final person in people) person.id: person.name};
  final doses = <Dose>[
    for (var day = 0; day < reminderDays; day++)
      ...dosesOn(addDays(now, day), medicines, takenDoses),
  ].where((dose) => dose.takenAt == null && dose.dueAt.isAfter(now)).toList();

  final windowEnd = addDays(now, reminderDays);
  final moreLater =
      doses.length > maxReminders ||
      medicines.any(
        (medicine) =>
            medicine.endDate == null || !medicine.endDate!.isBefore(windowEnd),
      );

  final reminders = [
    for (final dose in doses.take(maxReminders))
      Reminder(
        id: reminderId(dose.key),
        at: dose.dueAt,
        title: 'Time for ${dose.medicine.name}',
        body: '${names[dose.medicine.personId]}: ${dose.medicine.dosage}',
      ),
  ];
  if (moreLater) {
    reminders.add(
      Reminder(
        id: _renewalId,
        at: reminders.isEmpty
            ? addDays(now, reminderDays - 1).add(const Duration(hours: 9))
            : reminders.last.at.add(const Duration(minutes: 1)),
        title: 'Keep your reminders on',
        body: 'Open MediCare Diary to schedule the next medicine reminders.',
      ),
    );
  }
  return reminders;
}
