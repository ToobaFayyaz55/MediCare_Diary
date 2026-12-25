import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:medicare_diary/controller/medicine_store.dart';
import 'package:medicare_diary/model/dose.dart';
import 'package:medicare_diary/model/medicine.dart';
import 'package:medicare_diary/model/person.dart';
import 'package:medicare_diary/util/dates.dart';
import 'package:medicare_diary/view/add_medicine_page.dart';
import 'package:medicare_diary/view/confirm_delete.dart';

class MedicineRemindersPage extends StatelessWidget {
  const MedicineRemindersPage({
    super.key,
    required this.store,
    required this.person,
  });

  final MedicineStore store;
  final Person person;

  void _openForm(BuildContext context, [Medicine? medicine]) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            AddMedicinePage(store: store, person: person, medicine: medicine),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) => Scaffold(
          appBar: AppBar(
            title: Text("${person.name}'s Medication"),
            bottom: const TabBar(
              labelColor: Colors.black,
              tabs: [
                Tab(text: 'Schedule'),
                Tab(text: 'Medicines'),
                Tab(text: 'Diary'),
              ],
            ),
          ),
          body: Column(
            children: [
              if (store.remindersBlocked)
                const _Notice(
                  'Notifications are off, so reminders will not appear. '
                  'Allow them for MediCare Diary in your phone settings.',
                )
              else if (!store.remindersSupported)
                const _Notice('Reminder alerts work in the phone app only.'),
              Expanded(
                child: TabBarView(
                  children: [
                    _ScheduleTab(store: store, person: person),
                    _MedicinesTab(
                      store: store,
                      person: person,
                      onEdit: (medicine) => _openForm(context, medicine),
                    ),
                    _DiaryTab(store: store, person: person),
                  ],
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            icon: const Icon(Icons.add),
            label: const Text('Add medicine'),
            onPressed: () => _openForm(context),
          ),
        ),
      ),
    );
  }
}

const _listPadding = EdgeInsets.fromLTRB(16, 16, 16, 96);

class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: const Color(0xFFFFE0B2),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Text(text),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 4),
    child: Text(
      text,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    ),
  );
}

class _ScheduleTab extends StatelessWidget {
  const _ScheduleTab({required this.store, required this.person});

  final MedicineStore store;
  final Person person;

  @override
  Widget build(BuildContext context) {
    final today = store.dosesFor(person.id!, store.today);
    final tomorrow = store.dosesFor(person.id!, addDays(store.today, 1));
    return ListView(
      padding: _listPadding,
      children: [
        const _SectionTitle('Today'),
        if (today.isEmpty) const Text('No medicines'),
        for (final dose in today)
          _DoseCard(
            dose: dose,
            status: dose.statusAt(store.now),
            onChanged: (taken) => store.setTaken(dose, taken),
          ),
        const SizedBox(height: 16),
        const _SectionTitle('Tomorrow'),
        if (tomorrow.isEmpty) const Text('No medicines'),
        for (final dose in tomorrow)
          _DoseCard(dose: dose, status: dose.statusAt(store.now)),
      ],
    );
  }
}

class _DoseCard extends StatelessWidget {
  const _DoseCard({required this.dose, required this.status, this.onChanged});

  final Dose dose;
  final DoseStatus status;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      DoseStatus.taken => (
        'Taken at ${DateFormat('hh:mm a').format(dose.takenAt!)}',
        const Color(0xFF2E7D32),
      ),
      DoseStatus.missed => ('Missed', const Color(0xFFC62828)),
      DoseStatus.due => ('Due', const Color(0xFFB45309)),
      DoseStatus.upcoming => (dayPeriod(dose.minutes), Colors.black54),
    };
    final title = Text(
      dose.medicine.name,
      style: const TextStyle(fontWeight: FontWeight.bold),
    );
    final subtitle = Text.rich(
      TextSpan(
        text: '${dose.medicine.dosage}\n',
        children: [
          TextSpan(
            text: label,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
    final time = Text(
      formatMinutes(dose.minutes),
      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: onChanged == null
          ? ListTile(
              leading: const Icon(Icons.schedule),
              title: title,
              subtitle: subtitle,
              isThreeLine: true,
              trailing: time,
            )
          : CheckboxListTile(
              controlAffinity: ListTileControlAffinity.leading,
              value: dose.takenAt != null,
              onChanged: (value) => onChanged!(value!),
              title: title,
              subtitle: subtitle,
              isThreeLine: true,
              secondary: time,
            ),
    );
  }
}

class _MedicinesTab extends StatelessWidget {
  const _MedicinesTab({
    required this.store,
    required this.person,
    required this.onEdit,
  });

  final MedicineStore store;
  final Person person;
  final ValueChanged<Medicine> onEdit;

  Future<void> _delete(BuildContext context, Medicine medicine) async {
    final confirmed = await confirmDelete(
      context,
      title: 'Delete ${medicine.name}?',
      message:
          'Its diary entries will be deleted too. To stop a course and keep '
          'its diary, edit the medicine and set an end date.',
    );
    if (confirmed) await store.deleteMedicine(medicine.id!);
  }

  @override
  Widget build(BuildContext context) {
    final medicines = store.medicinesOf(person.id!);
    if (medicines.isEmpty) {
      return const Center(child: Text('No medicines added yet'));
    }
    final format = DateFormat('d MMM yyyy');
    return ListView(
      padding: _listPadding,
      children: [
        for (final medicine in medicines)
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              title: Text(
                medicine.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${medicine.dosage}\n'
                '${medicine.times.map(formatMinutes).join(', ')}\n'
                '${format.format(medicine.startDate)} to '
                '${medicine.endDate == null ? 'no end date' : format.format(medicine.endDate!)}',
              ),
              isThreeLine: true,
              onTap: () => onEdit(medicine),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit ${medicine.name}',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => onEdit(medicine),
                  ),
                  IconButton(
                    tooltip: 'Delete ${medicine.name}',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(context, medicine),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _DiaryTab extends StatelessWidget {
  const _DiaryTab({required this.store, required this.person});

  final MedicineStore store;
  final Person person;

  @override
  Widget build(BuildContext context) {
    final days = [for (var i = 0; i < 7; i++) addDays(store.today, -i)];
    final diary = {
      for (final day in days) day: store.diaryFor(person.id!, day),
    };
    final all = diary.values.expand((doses) => doses);
    final taken = all.where((dose) => dose.takenAt != null).length;
    if (all.isEmpty) {
      return const Center(child: Text('No doses due in the last 7 days'));
    }
    return ListView(
      padding: _listPadding,
      children: [
        Text(
          '$taken of ${all.length} doses taken in the last 7 days',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: taken / all.length,
          minHeight: 10,
          borderRadius: BorderRadius.circular(5),
        ),
        const SizedBox(height: 12),
        for (final MapEntry(key: day, value: doses) in diary.entries)
          if (doses.isNotEmpty) ...[
            _SectionTitle(
              day == store.today
                  ? 'Today'
                  : DateFormat('EEEE, d MMM').format(day),
            ),
            for (final dose in doses)
              _DoseCard(dose: dose, status: dose.statusAt(store.now)),
          ],
      ],
    );
  }
}
