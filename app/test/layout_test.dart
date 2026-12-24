import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khutwa/constants/labels.dart';
import 'package:khutwa/controller/app_controller.dart';
import 'package:khutwa/models/app_state.dart';
import 'package:khutwa/models/detection.dart';
import 'package:khutwa/models/emergency_contact.dart';
import 'package:khutwa/screens/family_screen.dart';
import 'package:khutwa/screens/main_screen.dart';
import 'package:khutwa/screens/onboarding_screen.dart';
import 'package:khutwa/screens/settings_screen.dart';
import 'package:khutwa/services/settings_service.dart';
import 'package:khutwa/theme.dart';
import 'package:khutwa/widgets/khutwa_mark.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

/// Opens every screen on a small phone, in three languages, with normal and
/// doubled text size. Flutter fails the test by itself if anything overflows.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final s = SettingsService.instance;
  late final AppController c;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await s.init();
    s.emergencyContacts = const [
      EmergencyContact(name: 'A', phone: '0612345678')
    ];
    fakePhone();
    c = AppController.instance;
  });

  Future<void> show(WidgetTester t, Widget screen, double scale) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 640);
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      theme: khutwaTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: KeyedSubtree(key: UniqueKey(), child: screen),
    ));
    await t.pump();
  }

  Future<void> finish(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    c.stopListeningToIdle();
    await t.pump(const Duration(seconds: 60));
  }

  for (final lang in kLangs) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('every screen fits: $lang, text x$scale', (t) async {
        s.lang = c.curLang = lang;
        // Not idle, so the main screen doesn't start its welcome speech.
        c.state = AppState.responding;
        for (final hc in [false, true]) {
          s.highContrast = hc;
          c.statusText = pick(msgHelp, lang); // the longest sentence
          await show(t, const MainScreen(), scale);
          expect(find.byType(KhutwaMark), findsOneWidget);
        }
        s.highContrast = false;
        await show(t, const FamilyScreen(), scale);
        for (final screen in const [SettingsScreen(), OnboardingScreen()]) {
          await show(t, screen, scale);
          for (var i = 0; i < 25; i++) {
            await t.drag(find.byType(ListView), const Offset(0, -400),
                warnIfMissed: false);
            await t.pump();
          }
        }
        await c.startPractice();
        await show(t, const MainScreen(), scale);
        expect(find.text(pick(lblCancelSos, lang)), findsOneWidget);
        await t.tap(find.text(pick(lblCancelSos, lang)));
        await finish(t);
      });
    }
  }

  testWidgets('a near obstacle shows dots, a far one shows bars', (t) async {
    c.curLang = 'en';
    for (final (distance, near) in [('close', true), ('far', false)]) {
      c
        ..state = AppState.responding
        ..hazard = Detection(
            label: 'stairs',
            distance: distance,
            position: 'center',
            confidence: 1,
            box: Rect.zero,
            spoken: buildSpoken('stairs', distance, 'center'));
      await show(t, const MainScreen(), 1);
      expect(find.byType(WarningDots), near ? findsOneWidget : findsNothing);
      expect(find.text(c.hazard!.spokenFor('en')), findsOneWidget);
    }
    c.hazard = null;
    await finish(t);
  });
}
