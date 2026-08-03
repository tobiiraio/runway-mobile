import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A subtle diagonal grid pattern widget — decorative background layer.
/// Uses CustomPainter to draw lines at ~30° across the canvas.
class RunwayGrid extends StatelessWidget {
  final Widget? child;

  const RunwayGrid({super.key, this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(painter: _GridPainter()),
        ),
        ?child,
      ],
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    const spacing = 40.0;
    final angleRad = 30.0 * math.pi / 180.0;
    final tan = math.tan(angleRad);

    // Draw diagonal lines at 30 degrees
    final diag = math.sqrt(size.width * size.width + size.height * size.height);
    final steps = (diag / spacing).ceil() + 4;

    for (int i = -steps; i <= steps; i++) {
      final offset = i * spacing;
      // Lines going bottom-left to top-right
      final startX = offset;
      final startY = size.height;
      final endX = offset + size.height / tan;
      final endY = 0.0;
      canvas.drawLine(Offset(startX, startY), Offset(endX, endY), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
