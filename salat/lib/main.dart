import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

// Local project dependencies
import 'data/models/mosque_models.dart';
import 'presentation/dashboard/dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 1. Initialize Hive on local disk storage
  await Hive.initFlutter();
  
  // Register manual/generated adapters for data serialization
  // In a real application, you would register:
  // Hive.registerAdapter(MosqueProfileAdapter());
  // Hive.registerAdapter(JamatScheduleAdapter());
  // For quick bootstrapping in IDX, we provide an option to bypass if using dynamic box mapping
  // or after running build_runner:

  final mosqueBox = await Hive.openBox('mosque_box');
  final jamatBox = await Hive.openBox('jamat_box');

  // 2. Seed Mock Data (Dhaka, Bangladesh mosque details for testing calculation offsets)
  final mockMosque = MosqueProfile(
    id: "baitul_mukarram_100",
    name: "বায়তুল মোকাররম জাতীয় মসজিদ",
    address: "ঢাকা, বাংলাদেশ",
    latitude: 23.7298,
    longitude: 90.4128,
    calculationMethod: "KARACHI",
    madhab: "HANAFI",
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );
  await mosqueBox.put('active_mosque', mockMosque);

  final mockJamat = JamatSchedule(
    mosqueId: "baitul_mukarram_100",
    dateKey: "2026-06-01",
    fajr: "04:45",
    dhuhr: "13:30",
    asr: "17:15",
    maghrib: "18:45",
    isha: "20:15",
    updatedAt: DateTime.now(),
    updatedBy: "local_moderator_99",
  );
  await jamatBox.put('active_jamat', mockJamat);

  runApp(const SalatApp());
}

class SalatApp extends StatelessWidget {
  const SalatApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Read local Hive data
    final mosqueBox = Hive.box('mosque_box');
    final jamatBox = Hive.box('jamat_box');

    final activeMosque = mosqueBox.get('active_mosque') as MosqueProfile;
    final activeJamat = jamatBox.get('active_jamat') as JamatSchedule;

    return MaterialApp(
      title: 'সালাত - স্থানীয় মসজিদ সময়সূচী',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F111E),
        textTheme: GoogleFonts.outfitTextTheme(
          ThemeData.dark().textTheme,
        ),
      ),
      home: SalatDashboard(
        activeMosque: activeMosque,
        jamatSchedule: activeJamat,
      ),
    );
  }
}
