import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khutwa/constants/labels.dart';
import 'package:khutwa/screens/settings_screen.dart';
import 'package:khutwa/services/settings_service.dart';
import 'package:khutwa/widgets/contacts_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final s = SettingsService.instance;
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({'khutwa_lang': 'en'});
    await s.init();
  });

  testWidgets('an incomplete number is flagged and not saved', (tester) async {
    bool? valid;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: ContactsEditor(onChanged: (v) => valid = v)))));
    await tester.enterText(find.byType(TextField).last, '0612');
    await tester.pump();
    expect(find.text(pick(errInvalidPhone, 'en')), findsOneWidget);
    expect(s.emergencyContacts, isEmpty);
    expect(valid, isFalse);

    await tester.enterText(find.byType(TextField).last, '0612345678');
    await tester.pump();
    expect(find.text(pick(errInvalidPhone, 'en')), findsNothing);
    expect(s.emergencyContacts.single.phone, '0612345678');
    expect(valid, isTrue);
  });

  testWidgets('settings toggles tell a screen reader if they are on',
      (tester) async {
    // Tall enough to show every setting without scrolling.
    tester.view.physicalSize = const Size(1200, 9000);
    addTearDown(tester.view.reset);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    final toggle = find.bySemanticsLabel(pick(lblBeepsHaptics, 'en'));
    expect(tester.getSemantics(toggle),
        matchesSemantics(label: pick(lblBeepsHaptics, 'en'), hasToggledState: true, isToggled: true, hasTapAction: true));
    handle.dispose();
  });
}
