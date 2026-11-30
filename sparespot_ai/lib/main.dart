import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'firebase_options.dart';
import 'services/inventory_service.dart';
import 'services/hybrid_ai_service.dart';
import 'services/app_localizations.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Firebase initialisation ───────────────────────────────────────────────
  // On Android with google-services.json, FirebaseInitProvider may already
  // initialize [DEFAULT] natively (and hot restart also keeps it alive).
  if (Firebase.apps.isEmpty) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } on FirebaseException catch (e) {
      if (e.code != 'duplicate-app') rethrow;
    }
  }

  // App Check — required by the Firebase AI Logic hackathon rules.
  // Debug provider is accepted for contest submissions (see contest rules §6).
  try {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: const AndroidDebugProvider(),
      // Switch to AndroidPlayIntegrityProvider() for production release builds.
    );
  } catch (e) {
    debugPrint('[FirebaseAppCheck] Activation skipped/deferred: $e');
  }

  // ── App services ──────────────────────────────────────────────────────────
  await InventoryService().initialize();
  await HybridAIService().initialize();

  runApp(const SpareSpotApp());
}

class SpareSpotApp extends StatelessWidget {
  const SpareSpotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: HybridAIService(),
      builder: (context, _) {
        return MaterialApp(
          title: L10n.t('app_title'),
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF0F172A),
              primary: const Color(0xFF0F172A),
              secondary: const Color(0xFF2563EB),
              surface: Colors.white,
            ),
            textTheme: GoogleFonts.interTextTheme(Theme.of(context).textTheme),
            scaffoldBackgroundColor: const Color(0xFFF8FAFC),
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              foregroundColor: Color(0xFF0F172A),
              elevation: 0,
            ),
          ),
          builder: (context, child) => ColoredBox(
            color: Colors.white,
            child: SafeArea(top: false, child: child!),
          ),
          home: const HomeScreen(),
        );
      },
    );
  }
}
