import 'package:medicare_diary/model/medicine.dart';
import 'package:medicare_diary/util/dates.dart';

/// Identifies one dose: which medicine, on which day, at which time.
typedef DoseKey = ({int medicineId, String date, int minutes});

enum DoseStatus { taken, missed, due, upcoming }

/// How long after its time a dose still counts as due rather than missed.
const missedAfter = Duration(hours: 1);

class Dose {
  final Medicine medicine;
  final DateTime dueAt;
  final DateTime? takenAt;

  const Dose({required this.medicine, required this.dueAt, this.takenAt});

  int get minutes => dueAt.hour * 60 + dueAt.minute;

  DoseKey get key =>
      (medicineId: medicine.id!, date: dateKey(dueAt), minutes: minutes);

  DoseStatus statusAt(DateTime now) {
    if (takenAt != null) return DoseStatus.taken;
    if (dueAt.isAfter(now)) return DoseStatus.upcoming;
    final late = now.difference(dueAt) > missedAfter;
    return late && !dueAt.isBefore(medicine.scheduledAt)
        ? DoseStatus.missed
        : DoseStatus.due;
  }
}

/// Every dose planned for [date], earliest first.
List<Dose> dosesOn(
  DateTime date,
  Iterable<Medicine> medicines,
  Map<DoseKey, DateTime> takenDoses,
) {
  final doses = <Dose>[
    for (final medicine in medicines)
      if (medicine.isActiveOn(date))
        for (final minutes in medicine.times)
          Dose(
            medicine: medicine,
            dueAt: DateTime(date.year, date.month, date.day, 0, minutes),
            takenAt:
                takenDoses[(
                  medicineId: medicine.id!,
                  date: dateKey(date),
                  minutes: minutes,
                )],
          ),
  ];
  doses.sort((a, b) {
    final byTime = a.minutes.compareTo(b.minutes);
    return byTime != 0 ? byTime : a.medicine.name.compareTo(b.medicine.name);
  });
  return doses;
}
