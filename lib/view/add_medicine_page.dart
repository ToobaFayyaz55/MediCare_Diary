import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:medicare_diary/controller/medicine_store.dart';
import 'package:medicare_diary/model/medicine.dart';
import 'package:medicare_diary/model/person.dart';
import 'package:medicare_diary/util/dates.dart';

const _maxTimes = 6;
const _quickTimes = [8 * 60, 14 * 60, 20 * 60];

/// Adds a medicine, or edits [medicine] when it is given.
class AddMedicinePage extends StatefulWidget {
  const AddMedicinePage({
    super.key,
    required this.store,
    required this.person,
    this.medicine,
  });

  final MedicineStore store;
  final Person person;
  final Medicine? medicine;

  @override
  State<AddMedicinePage> createState() => _AddMedicinePageState();
}

class _AddMedicinePageState extends State<AddMedicinePage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.medicine?.name);
  late final _dosage = TextEditingController(text: widget.medicine?.dosage);
  late DateTime _startDate = widget.medicine?.startDate ?? widget.store.today;
  late DateTime? _endDate = widget.medicine?.endDate;
  late final Set<int> _times = {...?widget.medicine?.times};
  bool _submitted = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _dosage.dispose();
    super.dispose();
  }

  bool get _endsBeforeStart =>
      _endDate != null && _endDate!.isBefore(_startDate);

  Future<DateTime?> _pickDate(DateTime initial, {DateTime? first}) =>
      showDatePicker(
        context: context,
        initialDate: first != null && initial.isBefore(first) ? first : initial,
        firstDate: first ?? DateTime(2020),
        lastDate: DateTime(2100),
      );

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(widget.store.now),
    );
    if (picked != null && mounted) _addTime(picked.hour * 60 + picked.minute);
  }

  void _addTime(int minutes) => setState(() => _times.add(minutes));

  Future<void> _save() async {
    setState(() => _submitted = true);
    final fieldsValid = _formKey.currentState!.validate();
    if (!fieldsValid || _times.isEmpty || _endsBeforeStart || _saving) return;

    setState(() => _saving = true);
    final old = widget.medicine;
    Medicine build(DateTime scheduledAt) => Medicine(
      id: old?.id,
      personId: widget.person.id!,
      name: _name.text.trim(),
      dosage: _dosage.text.trim(),
      startDate: _startDate,
      endDate: _endDate,
      times: _times.toList(),
      scheduledAt: scheduledAt,
    );
    var medicine = build(widget.store.now);
    if (old != null && medicine.hasSameSchedule(old)) {
      medicine = build(old.scheduledAt);
    }
    try {
      await widget.store.saveMedicine(medicine);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      debugPrint('Could not save medicine: $error');
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final format = DateFormat('d MMM yyyy');
    final times = _times.toList()..sort();
    final canAddTime = times.length < _maxTimes;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.medicine == null ? 'Add medicine' : 'Edit medicine'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Medicine name'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Please enter medicine name'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _dosage,
              decoration: const InputDecoration(
                labelText: 'Dosage (e.g. 1 pill)',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Please enter dosage'
                  : null,
            ),
            const SizedBox(height: 14),
            _DateField(
              label: 'Start date',
              text: format.format(_startDate),
              onTap: () async {
                final picked = await _pickDate(_startDate);
                if (picked != null) setState(() => _startDate = picked);
              },
            ),
            const SizedBox(height: 14),
            _DateField(
              label: 'End date (optional)',
              text: _endDate == null ? 'No end date' : format.format(_endDate!),
              error: _endsBeforeStart ? 'End date is before start date' : null,
              onClear: _endDate == null
                  ? null
                  : () => setState(() => _endDate = null),
              onTap: () async {
                final picked = await _pickDate(
                  _endDate ?? _startDate,
                  first: _startDate,
                );
                if (picked != null) setState(() => _endDate = picked);
              },
            ),
            const SizedBox(height: 20),
            const Text(
              'Times',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final minutes in times)
                  InputChip(
                    label: Text(
                      '${dayPeriod(minutes)}, ${formatMinutes(minutes)}',
                    ),
                    selected: true,
                    showCheckmark: false,
                    deleteButtonTooltipMessage:
                        'Remove ${formatMinutes(minutes)}',
                    onDeleted: () => setState(() => _times.remove(minutes)),
                  ),
                if (canAddTime)
                  for (final minutes in _quickTimes)
                    if (!_times.contains(minutes))
                      ActionChip(
                        avatar: const Icon(Icons.add, size: 18),
                        label: Text(formatMinutes(minutes)),
                        onPressed: () => _addTime(minutes),
                      ),
                if (canAddTime)
                  ActionChip(
                    avatar: const Icon(Icons.schedule, size: 18),
                    label: const Text('Other time'),
                    onPressed: _pickTime,
                  ),
              ],
            ),
            if (_submitted && times.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Please add at least one time',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Save medicine', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.text,
    required this.onTap,
    this.onClear,
    this.error,
  });

  final String label;
  final String text;
  final String? error;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        errorText: error,
        suffixIcon: onClear == null
            ? const Icon(Icons.calendar_today)
            : IconButton(
                tooltip: 'Clear $label',
                icon: const Icon(Icons.clear),
                onPressed: onClear,
              ),
      ),
      child: Text(text),
    ),
  );
}
