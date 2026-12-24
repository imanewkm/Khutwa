import 'dart:async';

import '../constants/labels.dart';
import '../models/emergency_contact.dart';

/// A position to put in an SOS text. [age] is null for a live fix and set when
/// it is the last known position, so the message never passes off an old place
/// as the current one.
class SosLocation {
  final double lat;
  final double lng;
  final Duration? age;
  const SosLocation(this.lat, this.lng, {this.age});
}

/// What actually happened, so the app only announces what it knows.
class SosResult {
  final int sent;
  final int total;
  final SosLocation? location;
  const SosResult({required this.sent, required this.total, this.location});

  bool get anySent => sent > 0;
}

/// Finds a location and texts every contact. Each step has a time limit: a
/// missing GPS fix or a stuck text must never hold back the alert.
class SosDispatcher {
  final Future<SosLocation?> Function() liveLocation;
  final Future<SosLocation?> Function() lastKnownLocation;
  final Future<bool> Function(String phone, String message) sendSms;
  final Duration liveTimeout;
  final Duration lastKnownTimeout;
  final Duration smsTimeout;

  const SosDispatcher({
    required this.liveLocation,
    required this.lastKnownLocation,
    required this.sendSms,
    this.liveTimeout = const Duration(seconds: 8),
    this.lastKnownTimeout = const Duration(seconds: 2),
    this.smsTimeout = const Duration(seconds: 25),
  });

  Future<SosLocation?> locate() async =>
      await _within(liveLocation, liveTimeout, null) ??
      await _within(lastKnownLocation, lastKnownTimeout, null);

  /// Texts [body] to all [contacts] at the same time, so one bad number can't
  /// delay the others. Returns the contacts whose text was not confirmed.
  Future<List<EmergencyContact>> textAll(
      List<EmergencyContact> contacts, String body) async {
    final ok = await Future.wait(contacts.map(
        (c) => _within<bool>(() => sendSms(c.phone, body), smsTimeout, false)));
    return [
      for (var i = 0; i < contacts.length; i++)
        if (!ok[i]) contacts[i]
    ];
  }

  Future<SosResult> send(List<EmergencyContact> contacts, String lang,
      SosLocation? location) async {
    final body = buildSosSms(lang, location?.lat, location?.lng,
        age: location?.age);
    final failed = await textAll(contacts, body);
    return SosResult(
      sent: contacts.length - failed.length,
      total: contacts.length,
      location: location,
    );
  }

  static Future<T> _within<T>(
      Future<T> Function() step, Duration limit, T fallback) async {
    try {
      return await step().timeout(limit);
    } catch (_) {
      return fallback;
    }
  }
}

/// The pause before an SOS goes out. If nobody answers, [onExpired] runs: the
/// person may be unable to respond, so silence means "send".
class SosCountdown {
  Timer? _timer;
  int remaining = 0;

  bool get running => _timer != null;

  void start({
    required int seconds,
    required void Function() onTick,
    required void Function() onExpired,
    Duration tick = const Duration(seconds: 1),
  }) {
    stop();
    remaining = seconds;
    _timer = Timer.periodic(tick, (_) {
      remaining--;
      if (remaining > 0) {
        onTick();
      } else {
        stop();
        onExpired();
      }
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    remaining = 0;
  }
}
