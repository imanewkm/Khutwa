import 'package:flutter/material.dart';

import '../theme.dart';

/// The Khutwa symbol: two bars, one ahead of the other. While [walking], they
/// take turns moving forward (unless the phone asks for less motion).
class KhutwaMark extends StatefulWidget {
  final double height;
  final Color color;
  final bool walking;
  const KhutwaMark({
    super.key,
    this.height = 200,
    this.color = Brand.night,
    this.walking = false,
  });

  @override
  State<KhutwaMark> createState() => _KhutwaMarkState();
}

class _KhutwaMarkState extends State<KhutwaMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _step = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700));

  void _update() {
    if (widget.walking && !MediaQuery.disableAnimationsOf(context)) {
      if (!_step.isAnimating) _step.repeat(reverse: true);
    } else {
      _step
        ..stop()
        ..value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update();
  }

  @override
  void didUpdateWidget(KhutwaMark old) {
    super.didUpdateWidget(old);
    _update();
  }

  @override
  void dispose() {
    _step.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(widget.height * 0.75, widget.height),
        painter: _BarsPainter(
            CurvedAnimation(parent: _step, curve: Curves.easeInOut),
            widget.color),
      );
}

class _BarsPainter extends CustomPainter {
  final Animation<double> step;
  final Color color;
  _BarsPainter(this.step, this.color) : super(repaint: step);

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on the logo's own grid: 48 wide, 64 high.
    canvas.scale(size.height / 64);
    final paint = Paint()..color = color;
    void bar(double x, double y) => canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, 19, 48), const Radius.circular(9.5)),
        paint);
    bar(0, 16 * (1 - step.value));
    bar(29, 16 * step.value);
  }

  @override
  bool shouldRepaint(_BarsPainter old) => old.color != color;
}

/// The "careful" symbol: the raised dots of a warning tile.
class WarningDots extends StatelessWidget {
  final double size;
  const WarningDots({super.key, this.size = 200});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _DotsPainter());
}

class _DotsPainter extends CustomPainter {
  const _DotsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 73);
    final paint = Paint()..color = Brand.night;
    for (var y = 0; y < 4; y++) {
      for (var x = 0; x < 4; x++) {
        canvas.drawCircle(Offset(6.5 + 20 * x, 6.5 + 20 * y), 6.5, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => false;
}

/// The app icon followed by the name, for the first-setup screen.
class KhutwaLogo extends StatelessWidget {
  final String name;
  const KhutwaLogo({super.key, required this.name});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 88,
            height: 88,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: Brand.yellow, borderRadius: BorderRadius.circular(23)),
            child: const KhutwaMark(height: 56),
          ),
          const SizedBox(width: 20),
          Flexible(
            child: Text(name,
                style:
                    const TextStyle(fontSize: 44, fontWeight: FontWeight.w700)),
          ),
        ],
      );
}
