import 'package:medicare_diary/util/dates.dart';

class Medicine {
  final int? id;
  final int personId;
  final String name;
  final String dosage;
  final DateTime startDate;

  /// The last day of the course. Null means it has no planned end.
  final DateTime? endDate;

  /// Dose times as minutes since midnight, in ascending order.
  final List<int> times;

  /// When the current schedule was saved. Doses due before this moment are
  /// never reported as missed.
  final DateTime scheduledAt;

  Medicine({
    this.id,
    required this.personId,
    required this.name,
    required this.dosage,
    required DateTime startDate,
    DateTime? endDate,
    required List<int> times,
    required this.scheduledAt,
  }) : startDate = dateOnly(startDate),
       endDate = endDate == null ? null : dateOnly(endDate),
       times = List.unmodifiable(times.toSet().toList()..sort());

  factory Medicine.fromMap(Map<String, Object?> map) => Medicine(
    id: map['id'] as int,
    personId: map['personId'] as int,
    name: map['name'] as String,
    dosage: map['dosage'] as String,
    startDate: DateTime.parse(map['startDate'] as String),
    endDate: map['endDate'] == null
        ? null
        : DateTime.parse(map['endDate'] as String),
    times: (map['times'] as String).split(',').map(int.parse).toList(),
    scheduledAt: DateTime.parse(map['scheduledAt'] as String),
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'personId': personId,
    'name': name,
    'dosage': dosage,
    'startDate': dateKey(startDate),
    'endDate': endDate == null ? null : dateKey(endDate!),
    'times': times.join(','),
    'scheduledAt': scheduledAt.toIso8601String(),
  };

  /// Both the first and the last day of the course count as active.
  bool isActiveOn(DateTime date) {
    final day = dateOnly(date);
    return !day.isBefore(startDate) &&
        (endDate == null || !day.isAfter(endDate!));
  }

  bool hasSameSchedule(Medicine other) =>
      startDate == other.startDate &&
      endDate == other.endDate &&
      times.join(',') == other.times.join(',');
}
