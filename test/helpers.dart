import 'package:medicare_diary/controller/notification_service.dart';
import 'package:medicare_diary/controller/reminder_planner.dart';
import 'package:medicare_diary/model/medicine.dart';

class FakeScheduler implements ReminderScheduler {
  List<Reminder> pending = [];
  List<int> cancelled = [];
  bool allowed = true;
  bool failing = false;

  @override
  bool get isSupported => true;
  @override
  Future<void> init() async {}
  @override
  Future<void> requestPermission() async {}
  @override
  Future<bool> isAllowed() async => allowed;
  @override
  Future<void> replaceAll(List<Reminder> reminders) async {
    if (failing) throw StateError('scheduler failed');
    pending = reminders;
  }

  @override
  Future<void> cancel(int id) async => cancelled.add(id);
}

Medicine medicine({
  int? id = 1,
  int personId = 1,
  String name = 'Panadol',
  required DateTime start,
  DateTime? end,
  List<int> times = const [480],
  DateTime? scheduledAt,
}) => Medicine(
  id: id,
  personId: personId,
  name: name,
  dosage: '1 pill',
  startDate: start,
  endDate: end,
  times: times,
  scheduledAt: scheduledAt ?? start,
);
