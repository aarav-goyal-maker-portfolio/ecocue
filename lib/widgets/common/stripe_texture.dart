import 'package:flutter/material.dart';

/// Subtle diagonal stripes for card texture — the result hero's treatment,
/// lifted so hero and tip cards can share it. Meant to sit in a
/// `Positioned.fill` inside a clipped card, at ~2–3% alpha.
class StripeTexture extends StatelessWidget {
  final Color color;

  const StripeTexture({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(painter: _StripePainter(color: color)),
    );
  }
}

class _StripePainter extends CustomPainter {
  final Color color;
  _StripePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    const gap = 26.0;
    for (double x = -size.height; x < size.width; x += gap) {
      canvas.drawLine(
          Offset(x, size.height), Offset(x + size.height, 0), paint);
    }
  }

  @override
  bool shouldRepaint(_StripePainter oldDelegate) => oldDelegate.color != color;
}
