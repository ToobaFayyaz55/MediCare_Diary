import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:medicare_diary/controller/database_helper.dart';
import 'package:medicare_diary/view/addMedicinePage.dart';

class MedicineRemindersPage extends StatefulWidget {
  final String personName;

  const MedicineRemindersPage({super.key, required this.personName});

  @override
  State<MedicineRemindersPage> createState() => _MedicineRemindersPageState();
}

class _MedicineRemindersPageState extends State<MedicineRemindersPage> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> _medicines = [];

  @override
  void initState() {
    super.initState();
    _loadMedicines();
  }

  Future<void> _loadMedicines() async {
    final medicines = await _dbHelper.getMedicines();
    setState(() {
      _medicines = medicines;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E1), 
      appBar: AppBar(
        backgroundColor: const Color(0xFF80CBC4),
        title: Text("${widget.personName}'s Medication"),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _medicines.isEmpty
            ? const Center(
                child: Text(
                  "No medicines added yet",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                ),
              )
            : Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: ListView(
                    children: [
                      _buildSectionTitle("Today"),
                      const SizedBox(height: 8),
                      ..._buildMedicineList(forToday: true),
                      const SizedBox(height: 20),
                      _buildSectionTitle("Tomorrow"),
                      const SizedBox(height: 8),
                      ..._buildMedicineList(forToday: false),
                    ],
                  ),
                ),
              ),
      ),

      // ✅ Add Medicine Button
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF80CBC4),
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddMedicinePage(personName: widget.personName),
            ),
          );
          if (result == true) {
            _loadMedicines(); // refresh after adding new medicine
          }
        },
      ),
    );
  }

  /// Build section titles like "Today" / "Tomorrow"
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
    );
  }

  /// Build medicine list filtered by Today / Tomorrow
  List<Widget> _buildMedicineList({required bool forToday}) {
    DateTime now = DateTime.now();
    String today = DateFormat('yyyy-MM-dd').format(now);
    String tomorrow = DateFormat('yyyy-MM-dd').format(now.add(const Duration(days: 1)));

    final filtered = _medicines.where((med) {
      final startDate = DateTime.parse(med['startDate']);
      final endDate = (med['endDate'] != null && med['endDate'].toString().isNotEmpty)
          ? DateTime.parse(med['endDate'])
          : startDate;

      if (forToday) {
        return (startDate.isBefore(now) || startDate.isAtSameMomentAs(now)) &&
              (endDate.isAfter(now) || endDate.isAtSameMomentAs(now));
      } else {
        DateTime tmrw = DateTime(now.year, now.month, now.day + 1);
        return (startDate.isBefore(tmrw) || startDate.isAtSameMomentAs(tmrw)) &&
              (endDate.isAfter(tmrw) || endDate.isAtSameMomentAs(tmrw));
      }
    }).toList();

    if (filtered.isEmpty) {
      return [
        const Text(
          "No medicines",
          style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
        )
      ];
    }

    return filtered.map((med) {
      final times = (med['times'] as String).split(",");
      return Column(
        children: times.map((time) {
          return _buildMedicineCard(med['name'], med['dosage'], time.trim());
        }).toList(),
      );
    }).toList();
}


  /// Medicine card UI
  Widget _buildMedicineCard(String name, String dosage, String time) {
    return Card(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFB2DFDB),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.medical_services, color: Colors.black54),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(dosage, style: const TextStyle(color: Colors.grey)),
                ],
              ),
            ),
            Text(
              time,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
