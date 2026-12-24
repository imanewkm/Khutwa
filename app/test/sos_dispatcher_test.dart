import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:khutwa/constants/labels.dart';
import 'package:khutwa/models/emergency_contact.dart';
import 'package:khutwa/services/sos_dispatcher.dart';

const _a = EmergencyContact(name: 'A', phone: '0612345678');
const _b = EmergencyContact(name: 'B', phone: '0687654321');
const _short = Duration(milliseconds: 30);

Future<T> _never<T>() => Completer<T>().future;

SosDispatcher _dispatcher({
  Future<SosLocation?> Function()? live,
  Future<SosLocation?> Function()? last,
  Future<bool> Function(String, String)? sms,
}) =>
    SosDispatcher(
      liveLocation: live ?? () async => const SosLocation(33.5, -7.6),
      lastKnownLocation: last ?? () async => null,
      sendSms: sms ?? (_, __) async => true,
      liveTimeout: _short,
      lastKnownTimeout: _short,
      smsTimeout: _short,
    );

void main() {
  group('location never blocks the alert', () {
    test('a stuck GPS falls back to the last known position', () async {
      final l = await _dispatcher(
        live: _never,
        last: () async =>
            const SosLocation(1, 2, age: Duration(minutes: 12)),
      ).locate();
      expect(l!.age, const Duration(minutes: 12));
    });

    test('no position at all still sends the text', () async {
      final bodies = <String>[];
      final d = _dispatcher(
        live: _never,
        last: () => throw Exception('no permission'),
        sms: (_, body) async {
          bodies.add(body);
          return true;
        },
      );
      final r = await d.send([_a], 'en', await d.locate());
      expect(r.anySent, isTrue);
      expect(bodies.single, contains('Location unavailable'));
    });
  });

  group('only confirmed texts count as sent', () {
    test('a failed, stuck or crashing text is not counted', () async {
      expect((await _dispatcher(sms: (_, __) async => false).send([_a], 'en', null)).anySent, isFalse);
      expect((await _dispatcher(sms: (_, __) => _never()).send([_a], 'en', null)).anySent, isFalse);
      expect((await _dispatcher(sms: (_, __) => throw Exception()).send([_a], 'en', null)).anySent, isFalse);
    });

    test('one stuck contact does not stop the others', () async {
      final r = await _dispatcher(
        sms: (phone, _) => phone == _a.phone ? _never() : Future.value(true),
      ).send([_a, _b], 'en', null);
      expect((r.sent, r.total), (1, 2));
    });
  });

  group('countdown', () {
    const tick = Duration(milliseconds: 5);

    test('no answer sends the alert, once', () async {
      var ticks = 0, expired = 0;
      final c = SosCountdown()
        ..start(seconds: 3, tick: tick, onTick: () => ticks++, onExpired: () => expired++);
      await Future.delayed(const Duration(milliseconds: 150));
      expect((ticks, expired, c.running), (2, 1, false));
    });

    test('cancelling stops the alert', () async {
      var expired = 0;
      final c = SosCountdown()
        ..start(seconds: 3, tick: tick, onTick: () {}, onExpired: () => expired++);
      c.stop();
      await Future.delayed(const Duration(milliseconds: 100));
      expect(expired, 0);
    });
  });

  group('messages say only what is known', () {
    test('an old position is labelled with its age', () {
      expect(buildSosSms('en', 1, 2, age: const Duration(minutes: 12)),
          contains('12 min ago'));
      expect(buildSosSms('en', 1, 2), isNot(contains('ago')));
    });

    test('partial sends and a missing location are spoken', () {
      final s = sosSentMessage('en', 1, 3, hasLocation: false, calling: false);
      expect(s, contains('1 of 3'));
      expect(s, contains('could not find your location'));
    });

    test('no language promises that help is coming', () {
      for (final lang in kLangs) {
        final s = sosSentMessage(lang, 1, 1, hasLocation: true, calling: true) +
            t(lang, 'alert_sent');
        for (final promise in ['on the way', 'is coming', 'en route', 'arrive', 'في الطريق']) {
          expect(s, isNot(contains(promise)));
        }
      }
    });
  });
}
