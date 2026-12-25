import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:khutwa/constants/labels.dart';
import 'package:khutwa/controller/app_controller.dart';
import 'package:khutwa/models/detection.dart';
import 'package:khutwa/services/hazard_tracker.dart';
import 'package:khutwa/services/settings_service.dart';
import 'package:khutwa/services/traffic_light.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

Obstacle o(String label, String distance, [String position = 'center']) =>
    (label: label, distance: distance, position: position);

void main() {
  group('HazardTracker', () {
    late HazardTracker tracker;
    var now = DateTime(2026);
    setUp(() => tracker = HazardTracker());

    /// Feeds frames 200 ms apart.
    void see(List<List<Obstacle>> frames, {String? light}) {
      for (final f in frames) {
        now = now.add(const Duration(milliseconds: 200));
        tracker.update(f, now, light: light);
      }
    }

    test('one frame is not enough, two are', () {
      see([[o('stairs', 'close')]]);
      expect(tracker.next(), isEmpty);
      see([[o('stairs', 'close')]]);
      expect(tracker.next(), [o('stairs', 'close')]);
    });

    test('a flicker is not repeated', () {
      see([[o('car', 'close')], [o('car', 'close')]]);
      tracker.next();
      see([[], [o('car', 'close')], [], [], [o('car', 'close')]]);
      expect(tracker.next(), isEmpty);
    });

    test('is announced again when closer, not when farther', () {
      see([[o('car', 'medium')], [o('car', 'medium')]]);
      tracker.next();
      see([[o('car', 'far')], [o('car', 'far')]]);
      expect(tracker.next(), isEmpty);
      see([[o('car', 'close')], [o('car', 'close')]]);
      expect(tracker.next(), [o('car', 'close')]);
    });

    test('is announced again after it left', () {
      see([[o('car', 'close')], [o('car', 'close')]]);
      tracker.next();
      now = now.add(const Duration(seconds: 3));
      see([[], [o('car', 'close')], [o('car', 'close')]]);
      expect(tracker.next(), [o('car', 'close')]);
    });

    test('the closest comes first and very close is urgent', () {
      final scene = [o('car', 'far'), o('stairs', 'very_close')];
      see([scene, scene]);
      expect(tracker.hasUrgent, isTrue);
      expect(tracker.next(), [o('stairs', 'very_close')]);
      expect(tracker.hasUrgent, isFalse);
      expect(tracker.hasNear, isFalse); // the stairs were already announced
      expect(tracker.next(), [o('car', 'far')]);
    });

    test('a light colour needs three frames in a row', () {
      see([[], []], light: 'red');
      expect(tracker.nextLight(now), isNull);
      see([[]], light: 'red');
      expect(tracker.nextLight(now), 'red');
      expect(tracker.nextLight(now), isNull);
    });
  });

  test('traffic lights: red is reported, leaves and green never are', () {
    String? colour(int r, int g, int b) {
      final image = img.Image(width: 60, height: 60);
      img.fill(image, color: img.ColorRgb8(20, 20, 20));
      img.fillRect(image,
          x1: 20, y1: 20, x2: 40, y2: 40, color: img.ColorRgb8(r, g, b));
      return trafficLightColour(image, 0, 0, 1, 1);
    }

    expect(colour(230, 40, 30), 'red');
    expect(colour(95, 130, 60), isNull); // leaves
    expect(colour(40, 210, 120), isNull); // a real green light
  });

  group('controller', () {
    final spoken = <String>[];
    late final AppController c;

    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      await SettingsService.instance.init();
      fakePhone();
      mock('flutter_tts', (m) {
        if (m.method == 'speak') {
          final a = m.arguments;
          spoken.add('${a is Map ? a['text'] : a}');
        }
        return m.method.startsWith('get') ? <Object>[] : 1;
      });
      c = AppController.instance..curLang = 'en';
    });
    setUp(spoken.clear);

    Future<void> finish(WidgetTester t) async {
      c.stopListeningToIdle();
      await t.pump(const Duration(seconds: 60));
    }

    RawBox box(String label, double x1, double y1, double x2, double y2) =>
        RawBox(0, label, 0.9, x1, y1, x2, y2);

    testWidgets('stairs at your feet come before a distant car', (t) async {
      await t.pumpWidget(const SizedBox());
      c.cameraOn = true;
      final scene = [
        box('car', 0.1, 0.4, 0.2, 0.5),
        box('stairs', 0.1, 0.4, 0.9, 1),
      ];
      for (var i = 0; i < 2; i++) {
        c.processBoxes(scene, DateTime.now());
      }
      await t.pump(const Duration(milliseconds: 200));
      await t.pump();
      expect(spoken.first, 'Caution: Stairs ahead of you, very close. Stop.');
      await finish(t);
    });

    testWidgets('says so when detection stops, instead of "nothing seen"',
        (t) async {
      await t.pumpWidget(const SizedBox());
      c.cameraOn = true;
      c.checkDetection(DateTime.now());
      await t.pump(const Duration(seconds: 1));
      expect(c.detectionLost, isTrue);
      expect(spoken.first, msgDetectionLost['en']);
      spoken.clear();
      c.describeScene();
      await t.pump(const Duration(seconds: 1));
      expect(spoken.first, msgDetectionLost['en']); // never "nothing seen"
      await finish(t);
      expect(c.detectionLost, isFalse);
    });
  });
}
