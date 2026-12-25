import 'package:flutter/material.dart';
import 'package:medicare_diary/controller/database_helper.dart';
import 'package:medicare_diary/controller/database_platform.dart'
    if (dart.library.js_interop) 'package:medicare_diary/controller/database_platform_web.dart';
import 'package:medicare_diary/controller/medicine_store.dart';
import 'package:medicare_diary/controller/notification_service.dart';
import 'package:medicare_diary/view/people_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setUpDatabasePlatform();
  final scheduler = createReminderScheduler();
  await scheduler.init();
  final store = MedicineStore(database: DatabaseHelper(), scheduler: scheduler);
  await store.load();
  runApp(MediCareApp(store: store));
}

class MediCareApp extends StatefulWidget {
  const MediCareApp({super.key, required this.store});

  final MedicineStore store;

  @override
  State<MediCareApp> createState() => _MediCareAppState();
}

class _MediCareAppState extends State<MediCareApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Coming back to the app may mean a new day, and renews the reminders.
    _lifecycle = AppLifecycleListener(onResume: widget.store.load);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const cream = Color(0xFFFFF8E1);
    const teal = Color(0xFF80CBC4);
    const deepTeal = Color(0xFF00695C);
    return MaterialApp(
      title: 'MediCare Diary',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: deepTeal,
          primary: deepTeal,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: cream,
        appBarTheme: const AppBarTheme(
          backgroundColor: teal,
          foregroundColor: Colors.black,
          centerTitle: true,
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: deepTeal,
          foregroundColor: Colors.white,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 1,
          margin: const EdgeInsets.symmetric(vertical: 5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      home: PeoplePage(store: widget.store),
    );
  }
}
