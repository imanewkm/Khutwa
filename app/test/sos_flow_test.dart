import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khutwa/constants/commands.dart';
import 'package:khutwa/controller/app_controller.dart';
import 'package:khutwa/models/emergency_contact.dart';
import 'package:khutwa/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Runs the real controller with fake phone services and records every text and
/// call it tries to make.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final texts = <String>[];
  final calls = <String>[];
  final failing = <String>{};
  late final AppController c;

  void mock(String channel, Object? Function(MethodCall) reply) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              MethodChannel(channel), (call) async => reply(call));

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await SettingsService.instance.init();
    SettingsService.instance.emergencyContacts = const [
      EmergencyContact(name: 'A', phone: '0612345678'),
      EmergencyContact(name: 'B', phone: '0687654321'),
    ];
    mock('xyz.luan/audioplayers.global', (_) => null);
    mock('xyz.luan/audioplayers.global/events', (_) => null);
    mock('xyz.luan/audioplayers', (m) {
      final id = (m.arguments as Map)['playerId'];
      if (m.method == 'create') {
        mock('xyz.luan/audioplayers/events/$id', (_) => null);
      }
      return null;
    });
    c = AppController.instance..curLang = 'en';
    mock('flutter_tts', (m) => m.method.startsWith('get') ? <Object>[] : 1);
    mock('plugin.csdcorp.com/speech_to_text', (_) => false);
    mock('flutter.baseflow.com/permissions/methods', (m) =>
        m.method == 'requestPermissions'
            ? {for (final p in m.arguments as List) p: 1}
            : 1);
    mock('com.khutwa.app/sms', (m) {
      final a = m.arguments as Map;
      texts.add('${a['phone']}: ${a['message']}');
      return !failing.contains(a['phone']);
    });
    mock('com.khutwa.app/call', (m) {
      calls.add('${(m.arguments as Map)['phone']}');
      return true;
    });
  });

  setUp(() {
    texts.clear();
    calls.clear();
    failing.clear();
  });

  /// Runs [body], then lets pending timers finish.
  Future<void> run(WidgetTester tester, Future<void> Function() body) async {
    await tester.pumpWidget(const SizedBox());
    await body();
    c.stopListeningToIdle();
    await tester.pump(const Duration(seconds: 60));
  }

  testWidgets('practice never texts or calls, even with no answer',
      (tester) async {
    await run(tester, () async {
      await c.startPractice();
      expect((c.sosConfirming, c.sosPractice), (true, true));
      await tester.pump(const Duration(seconds: 1));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(c.sosConfirming, isFalse);
      expect(texts + calls, isEmpty);
      expect(c.canSendAllClear, isFalse);
    });
  });

  testWidgets('saying yes in practice sends nothing', (tester) async {
    await run(tester, () async {
      await c.startPractice();
      final done = c.handleTranscript('yes send it now');
      await tester.pump(const Duration(seconds: 30));
      await done;
      expect(texts + calls, isEmpty);
    });
  });

  testWidgets('a real trigger during practice sends a real alert, which a '
      'false alarm message can then call off', (tester) async {
    await run(tester, () async {
      await c.startPractice();
      final sos = c.handleTranscript('help');
      await tester.pump();
      expect((c.sosConfirming, c.sosPractice), (true, false));
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await sos;
      expect(texts.where((t) => t.contains('SOS from Khutwa')), hasLength(2));
      expect(calls, ['0612345678']);
      expect(c.canSendAllClear, isTrue);

      // It asks first, and "no" sends nothing.
      texts.clear();
      for (final s in ['false alarm', 'no']) {
        final f = c.handleTranscript(s);
        await tester.pump(const Duration(seconds: 5));
        await f;
      }
      expect(texts, isEmpty);
      expect(c.canSendAllClear, isTrue);

      // One text fails: only that contact is retried.
      failing.add('0687654321');
      for (final s in ['false alarm', 'yes']) {
        final f = c.handleTranscript(s);
        await tester.pump(const Duration(seconds: 5));
        await f;
      }
      expect(texts, hasLength(2));
      expect(texts, everyElement(contains('I am safe')));
      expect(c.canSendAllClear, isTrue);

      texts.clear();
      failing.clear();
      for (final s in ['false alarm', 'yes']) {
        final f = c.handleTranscript(s);
        await tester.pump(const Duration(seconds: 5));
        await f;
      }
      expect(texts.single, startsWith('0687654321'));
      expect(c.canSendAllClear, isFalse);
    });
  });

  testWidgets('a stuck speech engine cannot stop the texts or the call',
      (tester) async {
    await run(tester, () async {
      final stuck = Completer<Object?>();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('flutter_tts'),
              (m) => m.method == 'speak' ? stuck.future : Future.value(1));
      c.triggerSOS().ignore();
      for (var i = 0; i < 70; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(texts, hasLength(2));
      expect(calls, ['0612345678']);
      stuck.complete(1);
      mock('flutter_tts', (_) => 1);
    });
  });

  testWidgets('"false alarm" during the countdown cancels it', (tester) async {
    await run(tester, () async {
      final sos = c.triggerSOS();
      await tester.pump();
      await sos;
      final f = c.handleTranscript('false alarm');
      await tester.pump(const Duration(seconds: 5));
      await f;
      await tester.pump(const Duration(seconds: 40));
      expect((c.sosConfirming, texts.length, calls.length), (false, 0, 0));
    });
  });

  test('phrases: SOS words win, and "not a false alarm" is not one', () {
    expect(matchCommand('false alarm', 'en'), 'false_alarm');
    expect(matchCommand('i’m safe', 'en'), 'false_alarm');
    expect(matchCommand('fausse alerte', 'fr'), 'false_alarm');
    expect(matchCommand('إنذار كاذب', 'ar'), 'false_alarm');
    expect(matchCommand('practice', 'en'), 'practice');
    expect(matchCommand('entraînement', 'fr'), 'practice');
    expect(matchCommand('تدريب', 'ar'), 'practice');
    expect(matchCommand('practice no help me', 'en'), 'sos');
    expect(isFalseAlarm('this is not a false alarm', 'en'), isFalse);
    expect(isFalseAlarm("ce n'est pas une fausse alerte", 'fr'), isFalse);
  });
}
