import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khutwa/constants/labels.dart';
import 'package:khutwa/controller/app_controller.dart';
import 'package:khutwa/models/app_state.dart';
import 'package:khutwa/models/detection.dart';
import 'package:khutwa/models/emergency_contact.dart';
import 'package:khutwa/screens/main_screen.dart';
import 'package:khutwa/screens/onboarding_screen.dart';
import 'package:khutwa/screens/settings_screen.dart';
import 'package:khutwa/services/settings_service.dart';
import 'package:khutwa/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/fakes.dart';

// ignore_for_file: invalid_use_of_visible_for_testing_member

/// Not a check: draws the real screens into `brand/screens/`. Run with
/// `flutter test tool/screenshots_test.dart --update-goldens`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('screenshots', (t) async {
    final s = SettingsService.instance;
    await t.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      await s.init();
      final fonts =
          jsonDecode(await rootBundle.loadString('FontManifest.json'));
      for (final f in fonts as List) {
        final loader = FontLoader(f['family'] as String);
        for (final a in f['fonts'] as List) {
          loader.addFont(rootBundle.load(a['asset'] as String));
        }
        await loader.load();
      }
    });
    fakePhone();
    final c = AppController.instance;
    t.view.devicePixelRatio = 2;
    t.view.physicalSize = const Size(780, 1688);
    addTearDown(t.view.reset);

    Future<void> shot(String name, Widget screen, String lang) async {
      s.lang = c.curLang = lang;
      await t.pumpWidget(MaterialApp(
          key: UniqueKey(),
          debugShowCheckedModeBanner: false,
          theme: khutwaTheme(),
          home: screen));
      await t.pump();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('../../brand/screens/$name.png'));
    }

    await shot('setup', const OnboardingScreen(), 'en');
    s.emergencyContacts = const [
      EmergencyContact(name: 'Mum', phone: '0612345678'),
      EmergencyContact(name: 'Sara', phone: '0687654321'),
    ];
    for (final lang in ['en', 'ar']) {
      c
        ..state = AppState.listening
        ..statusText = stateLabels['listening']![lang]!;
      await shot('listening-$lang', const MainScreen(), lang);
    }
    c
      ..state = AppState.responding
      ..cameraOn = true
      ..hazard = Detection(
          label: 'stairs',
          distance: 'close',
          position: 'center',
          confidence: 1,
          box: Rect.zero,
          spoken: buildSpoken('stairs', 'close', 'center'));
    await shot('obstacle', const MainScreen(), 'en');
    c
      ..hazard = null
      ..cameraOn = false;
    await shot('settings', const SettingsScreen(), 'en');
    await c.triggerSOS();
    await shot('sos', const MainScreen(), 'en');
    final cancel = c.cancelSosConfirm();
    await t.pump(const Duration(seconds: 5));
    await cancel;
    await c.startPractice();
    await shot('practice', const MainScreen(), 'en');
    await t.pumpWidget(const SizedBox());
    final stop = c.cancelSosConfirm();
    await t.pump(const Duration(seconds: 5));
    await stop;
    c.stopListeningToIdle();
    await t.pump(const Duration(seconds: 60));
  });
}
