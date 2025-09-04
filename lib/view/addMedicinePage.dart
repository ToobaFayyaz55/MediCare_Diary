// lib/addMedicinePage.dart
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:medicare_diary/controller/database_helper.dart';
import 'package:medicare_diary/view/MedicineRemindersPage.dart';

final _formKey = GlobalKey<FormState>();

class AddMedicinePage extends StatefulWidget {
  final String personName;
  const AddMedicinePage({super.key, required this.personName});

  @override
  State<AddMedicinePage> createState() => _AddMedicinePageState();
}

class _AddMedicinePageState extends State<AddMedicinePage> {
  final TextEditingController _medicineNameController = TextEditingController();
  final TextEditingController _dosageController = TextEditingController();
  final TextEditingController _startDateController = TextEditingController();
  final TextEditingController _endDateController = TextEditingController();
  final TextEditingController _timeController = TextEditingController();

  final List<DateTime> _timeList = [];
  bool _showInlinePicker = false;
  DateTime _tempPicked = DateTime.now();

  Future<void> _selectDate(
      BuildContext context, TextEditingController controller) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      controller.text = DateFormat('yyyy-MM-dd').format(picked);
    }
  }

  String _formatTime(DateTime dt) => DateFormat('hh:mm a').format(dt);

  String _timePeriod(DateTime dt) {
    final int h = dt.hour;
    if (h >= 5 && h < 12) return 'Morning';
    if (h >= 12 && h < 17) return 'Afternoon';
    if (h >= 17 && h < 21) return 'Evening';
    return 'Night';
  }

  void _toggleInlinePicker() {
    if (_timeList.length >= 3) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Maximum 3 times allowed.')));
      return;
    }
    setState(() {
      _tempPicked = DateTime.now();
      _showInlinePicker = !_showInlinePicker;
    });
  }

  void _confirmInlinePicker() {
    if (_timeList.length >= 3) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Maximum 3 times allowed.')));
      setState(() => _showInlinePicker = false);
      return;
    }

    setState(() {
      _timeList.add(_tempPicked);
       // Sort times in ascending order
    _timeList.sort((a, b) => a.compareTo(b));

    _timeController.text = _formatTime(_tempPicked);
    _showInlinePicker = false;
    });
  }

  void _cancelInlinePicker() {
    setState(() {
      _showInlinePicker = false;
    });
  }

  @override
  void dispose() {
    _medicineNameController.dispose();
    _dosageController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Color(0xFF80CBC4);
    const Color bgColor = Color(0xFFFFF8E1);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: primaryColor,
        title: Text("${widget.personName}'s Medication"),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child:        
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Add Medicine', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 18),

          // Medicine name
          TextFormField(
            controller: _medicineNameController,
            decoration: const InputDecoration(
              labelText: 'Medicine Name',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter medicine name';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),

          // Dosage
          TextFormField(
            controller: _dosageController,
            decoration: const InputDecoration(
              labelText: 'Dosage (e.g. 1 pill)',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter dosage name';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),

          // Start date
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _startDateController,
                  readOnly: true,
                  onTap: () => _selectDate(context, _startDateController),
                  decoration: const InputDecoration(
                    labelText: 'Start Date',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please select start date';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
     
          const SizedBox(height: 12),

          // End date
          TextFormField(
            controller: _endDateController,
            readOnly: true,
            onTap: () => _selectDate(context, _endDateController),
            decoration: const InputDecoration(
              labelText: 'End Date',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(),
              suffixIcon: Icon(Icons.calendar_today),
            ),
          ),
          const SizedBox(height: 12),

          // Time field with inline picker
          if (_timeList.length < 3)
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _timeController,
                    readOnly: true,
                    onTap: () => _toggleInlinePicker(),
                    decoration: const InputDecoration(
                      labelText: 'Time',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.add), // Plus icon inside
                    ),
                  ),
                ),
              ],
            ),


          const SizedBox(height: 12),

          // Inline centered picker region
          if (_showInlinePicker)
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Wheel-style time picker
                    SizedBox(
                      height: 180,
                      width: MediaQuery.of(context).size.width * 0.9,
                      child: CupertinoDatePicker(
                        mode: CupertinoDatePickerMode.time,
                        initialDateTime: _tempPicked,
                        use24hFormat: false,
                        onDateTimeChanged: (DateTime dt) {
                          _tempPicked = dt;
                        },
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Confirm / Cancel buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TextButton(
                          onPressed: _cancelInlinePicker,
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
                          onPressed: _confirmInlinePicker,
                          child: const Text('Add Time'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

          // Times list (display period and time)
          if (_timeList.isNotEmpty) const SizedBox(height: 5),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _timeList.map((dt) {
              final String period = _timePeriod(dt);
              final String formatted = _formatTime(dt);
              return Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(period, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(formatted, style: const TextStyle(fontSize: 16)),
                ]),
              );
            }).toList(),
          ),

          //const SizedBox(height: 15),

          // Before/after food example toggle
          // Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: const [
          //   Text('Before Food'),
            // (you can add switch here if needed)
          //   SizedBox(width: 50),
          // ]),

          const SizedBox(height: 20),

          // Add Medicine button
          Center(
            child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
                onPressed: () async {
                  if (_formKey.currentState!.validate()) {
                    final medicine = {
                      'name': _medicineNameController.text,
                      'dosage': _dosageController.text,
                      'startDate': _startDateController.text,
                      'endDate': _endDateController.text,
                      'times': _timeList.map((t) => _formatTime(t)).join(", "), // save multiple times
                    };

                    final dbHelper = DatabaseHelper();
                    int result = await dbHelper.insertMedicine(medicine);

                    if (result != -1) {
                      // ✅ Navigate to MedicineRemindersPage after saving
                      Navigator.pop(context, true);

                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Failed to save medicine")),
                      );
                    }
                  }
                },

                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 2),
                  child: Text('Add Medicine', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                ),
              ),
          ),
        ]),
      ),
      ),
    );
  }
}
