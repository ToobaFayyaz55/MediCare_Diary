import 'package:flutter/foundation.dart';
import 'package:medicare_diary/controller/database_helper.dart';
import 'package:medicare_diary/controller/notification_service.dart';
import 'package:medicare_diary/controller/reminder_planner.dart';
import 'package:medicare_diary/model/dose.dart';
import 'package:medicare_diary/model/medicine.dart';
import 'package:medicare_diary/model/person.dart';
import 'package:medicare_diary/util/dates.dart';

/// Holds what the pages show. Every change is saved to SQLite first, then the
/// phone reminders are planned again from the saved data.
class MedicineStore extends ChangeNotifier {
  MedicineStore({
    required DatabaseHelper database,
    required ReminderScheduler scheduler,
    DateTime Function() clock = DateTime.now,
  }) : _database = database,
       _scheduler = scheduler,
       _clock = clock;

  final DatabaseHelper _database;
  final ReminderScheduler _scheduler;
  final DateTime Function() _clock;

  List<Person> _people = [];
  List<Medicine> _medicines = [];
  Map<DoseKey, DateTime> _takenDoses = {};
  Future<void> _scheduling = Future.value();

  bool loaded = false;

  /// True when medicines are saved but the phone will not alert the user.
  bool remindersBlocked = false;

  DateTime get now => _clock();
  List<Person> get people => _people;
  bool get remindersSupported => _scheduler.isSupported;

  Future<void> load() async {
    _people = await _database.getPeople();
    _medicines = await _database.getMedicines();
    _takenDoses = await _database.getTakenDoses();
    loaded = true;
    notifyListeners();
    await _syncReminders();
  }

  List<Medicine> medicinesOf(int personId) =>
      _medicines.where((medicine) => medicine.personId == personId).toList();

  List<Dose> dosesFor(int personId, DateTime date) =>
      dosesOn(date, medicinesOf(personId), _takenDoses);

  /// Doses that count towards the diary on [date]: taken ones, and ones that
  /// were due since their schedule was saved.
  List<Dose> diaryFor(int personId, DateTime date) => dosesFor(personId, date)
      .where(
        (dose) =>
            dose.takenAt != null ||
            (!dose.dueAt.isAfter(now) &&
                !dose.dueAt.isBefore(dose.medicine.scheduledAt)),
      )
      .toList();

  /// Returns false if the name is already used.
  Future<bool> addPerson(String name) async {
    final trimmed = name.trim();
    if (_people.any((p) => p.name.toLowerCase() == trimmed.toLowerCase())) {
      return false;
    }
    await _database.insertPerson(Person(name: trimmed));
    await load();
    return true;
  }

  Future<void> deletePerson(int id) async {
    await _database.deletePerson(id);
    await load();
  }

  Future<void> saveMedicine(Medicine medicine) async {
    await _database.saveMedicine(medicine);
    await load();
    try {
      await _scheduler.requestPermission();
    } catch (error) {
      debugPrint('Could not ask for notification permission: $error');
    }
    await _syncReminders();
  }

  Future<void> deleteMedicine(int id) async {
    await _database.deleteMedicine(id);
    await load();
  }

  Future<void> setTaken(Dose dose, bool taken) async {
    if (taken) {
      await _database.markTaken(dose.key, now);
      await _scheduler.cancel(reminderId(dose.key));
    } else {
      await _database.unmarkTaken(dose.key);
    }
    await load();
  }

  /// Runs one at a time, so two quick changes cannot mix their reminders.
  Future<void> _syncReminders() {
    final reminders = planReminders(
      people: _people,
      medicines: _medicines,
      takenDoses: _takenDoses,
      now: now,
    );
    return _scheduling = _scheduling
        .then((_) async {
          await _scheduler.replaceAll(reminders);
          remindersBlocked =
              _medicines.isNotEmpty && !await _scheduler.isAllowed();
          notifyListeners();
        })
        .catchError((Object error) {
          debugPrint('Could not schedule reminders: $error');
          remindersBlocked = true;
          notifyListeners();
        });
  }

  DateTime get today => dateOnly(now);
}
