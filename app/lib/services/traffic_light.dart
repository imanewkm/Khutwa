import 'package:image/image.dart' as img;

/// Colour of the traffic light inside a box (normalized corners): 'red', 'yellow'
/// or null when unsure.
///
/// Green is never reported. This only counts coloured pixels, and leaves or grass
/// behind the light also look green. Being told "green" by mistake is dangerous.
String? trafficLightColour(
    img.Image rgb, double left, double top, double right, double bottom) {
  final w = rgb.width, h = rgb.height;
  final x1 = (left * w).floor().clamp(0, w - 1);
  final y1 = (top * h).floor().clamp(0, h - 1);
  final x2 = (right * w).ceil().clamp(0, w - 1);
  final y2 = (bottom * h).ceil().clamp(0, h - 1);
  if (x2 <= x1 || y2 <= y1) return null;

  final stepX = ((x2 - x1) / 24).ceil();
  final stepY = ((y2 - y1) / 24).ceil();
  int red = 0, green = 0, yellow = 0;
  for (int y = y1; y <= y2; y += stepY) {
    for (int x = x1; x <= x2; x += stepX) {
      final p = rgb.getPixel(x, y);
      final r = p.r.toInt(), g = p.g.toInt(), b = p.b.toInt();
      if (r < 90 && g < 90 && b < 90) continue; // the dark housing
      if (r > 110 && r > g + 40 && r > b + 30) {
        red++;
      } else if (g > 100 && g > r + 10 && g > b + 20) {
        green++;
      } else if (r > 120 && g > 110 && b < 110 && (r - g).abs() < 70) {
        yellow++;
      }
    }
  }
  if (red >= 3 && red >= green && red >= yellow) return 'red';
  if (yellow >= 3 && yellow > red && yellow > green) return 'yellow';
  return null;
}
