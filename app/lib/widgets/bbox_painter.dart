import 'package:flutter/material.dart';

import '../models/detection.dart';
import '../theme.dart';

/// Outlines detected obstacles (normalized [0,1] coordinates) on the preview.
class BBoxPainter extends CustomPainter {
  final List<RawBox> boxes;
  const BBoxPainter(this.boxes);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width / 32
      ..color = Brand.yellow;
    for (final b in boxes) {
      canvas.drawRect(
          Rect.fromLTRB(b.x1 * size.width, b.y1 * size.height,
              b.x2 * size.width, b.y2 * size.height),
          paint);
    }
  }

  @override
  bool shouldRepaint(BBoxPainter old) => old.boxes != boxes;
}
