import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'controller/app_controller.dart';
import 'screens/family_screen.dart';
import 'screens/main_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/settings_screen.dart';
import 'services/settings_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
        ['Readex Pro'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  await AppController.instance.boot();
  runApp(const KhutwaApp());
}

class KhutwaApp extends StatelessWidget {
  const KhutwaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final s = SettingsService.instance;
    // First launch with no emergency contact → force the setup screen.
    final needsOnboarding = !s.firstRunDone && s.emergencyContacts.isEmpty;
    return MaterialApp(
      title: 'Khutwa',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: khutwaTheme(),
      initialRoute: needsOnboarding ? '/onboarding' : '/',
      routes: {
        '/': (_) => const MainScreen(),
        '/onboarding': (_) => const OnboardingScreen(),
        '/settings': (_) => const SettingsScreen(),
        '/family': (_) => const FamilyScreen(),
      },
    );
  }
}
