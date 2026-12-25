import 'package:flutter/material.dart';
import 'package:medicare_diary/controller/medicine_store.dart';
import 'package:medicare_diary/model/person.dart';
import 'package:medicare_diary/view/confirm_delete.dart';
import 'package:medicare_diary/view/medicine_reminders_page.dart';

/// Home page: everyone whose medicines are tracked on this phone.
class PeoplePage extends StatelessWidget {
  const PeoplePage({super.key, required this.store});

  final MedicineStore store;

  Future<void> _addPerson(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _AddPersonDialog(store: store),
    );
    if (name != null) await store.addPerson(name);
  }

  Future<void> _deletePerson(BuildContext context, Person person) async {
    final confirmed = await confirmDelete(
      context,
      title: 'Remove ${person.name}?',
      message: 'Their medicines and diary will be deleted from this device.',
    );
    if (confirmed) await store.deletePerson(person.id!);
  }

  String _summary(Person person) {
    if (store.medicinesOf(person.id!).isEmpty) return 'No medicines yet';
    final doses = store.dosesFor(person.id!, store.today);
    if (doses.isEmpty) return 'Nothing due today';
    final taken = doses.where((dose) => dose.takenAt != null).length;
    return '$taken of ${doses.length} doses taken today';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('MediCare Diary')),
        body: store.people.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Add a person to start their medicine diary.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18),
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  for (final person in store.people)
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFFB2DFDB),
                          child: Text(
                            person.name.characters.first.toUpperCase(),
                          ),
                        ),
                        title: Text(
                          person.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(_summary(person)),
                        trailing: IconButton(
                          tooltip: 'Remove ${person.name}',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _deletePerson(context, person),
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => MedicineRemindersPage(
                              store: store,
                              person: person,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
        floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.person_add),
          label: const Text('Add person'),
          onPressed: () => _addPerson(context),
        ),
      ),
    );
  }
}

class _AddPersonDialog extends StatefulWidget {
  const _AddPersonDialog({required this.store});

  final MedicineStore store;

  @override
  State<_AddPersonDialog> createState() => _AddPersonDialogState();
}

class _AddPersonDialogState extends State<_AddPersonDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? _validate(String? value) {
    final name = (value ?? '').trim().toLowerCase();
    if (name.isEmpty) return "Please enter a person's name";
    if (widget.store.people.any((p) => p.name.toLowerCase() == name)) {
      return 'This name is already in the list';
    }
    return null;
  }

  void _submit() {
    if (_formKey.currentState!.validate()) Navigator.pop(context, _name.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add person'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _name,
          autofocus: true,
          maxLength: 40,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Name',
            hintText: 'e.g. Ali, Mom, Dad',
          ),
          validator: _validate,
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Add')),
      ],
    );
  }
}
