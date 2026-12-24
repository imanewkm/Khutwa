import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void mock(String channel, Object? Function(MethodCall) reply) =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            MethodChannel(channel), (call) async => reply(call));

/// Fake phone services, so the real controller can run in a test. Call this
/// before touching `AppController.instance`.
void fakePhone() {
  mock('flutter_tts', (m) => m.method.startsWith('get') ? <Object>[] : 1);
  mock('plugin.csdcorp.com/speech_to_text', (_) => false);
  mock(
      'flutter.baseflow.com/permissions/methods',
      (m) => m.method == 'requestPermissions'
          ? {for (final p in m.arguments as List) p: 1}
          : 1);
  mock('xyz.luan/audioplayers.global', (_) => null);
  mock('xyz.luan/audioplayers.global/events', (_) => null);
  mock('xyz.luan/audioplayers', (m) {
    final id = (m.arguments as Map)['playerId'];
    if (m.method == 'create') {
      mock('xyz.luan/audioplayers/events/$id', (_) => null);
    }
    return null;
  });
}
