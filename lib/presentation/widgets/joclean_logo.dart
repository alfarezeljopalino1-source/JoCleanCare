import 'package:flutter/material.dart';

class JoCleanLogo extends StatelessWidget {
  final double size;
  final bool showBadge;

  const JoCleanLogo({
    super.key,
    this.size = 54,
    this.showBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _JoCleanLogoPainter(),
      ),
    );
  }
}

class _JoCleanLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Dark Petrol Base Shield/Hexagon with soft rounded corners
    final RRect containerRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, w, h),
      Radius.circular(w * 0.28),
    );

    final Paint bgPaint = Paint()
      ..color = const Color(0xFF0F2E2B) // Deep Forest Petrol
      ..style = PaintingStyle.fill;
    canvas.drawRRect(containerRRect, bgPaint);

    final Paint borderPaint = Paint()
      ..color = const Color(0xFF1E4E49)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawRRect(containerRRect, borderPaint);

    // 2. Geometric Monogram "J" + Sparkle Precision
    // A clean hygienic sweeping "J" crafted with thick stroke
    final Paint jPaint = Paint()
      ..color = const Color(0xFF5EEAD4) // Bright Mint/Aqua
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.12
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Path jPath = Path();
    // Top stem of J
    jPath.moveTo(w * 0.58, h * 0.26);
    jPath.lineTo(w * 0.58, h * 0.58);
    // Smooth bottom curve sweep of J
    jPath.arcToPoint(
      Offset(w * 0.32, h * 0.60),
      radius: Radius.circular(w * 0.18),
      clockwise: true,
    );
    canvas.drawPath(jPath, jPaint);

    // 3. Precision Spark / Sanitation Diamond at top-right
    final Paint sparkPaint = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.fill;

    final Path sparkPath = Path();
    final double sx = w * 0.74;
    final double sy = h * 0.28;
    final double sr = w * 0.09;

    sparkPath.moveTo(sx, sy - sr);
    sparkPath.quadraticBezierTo(sx, sy, sx + sr, sy);
    sparkPath.quadraticBezierTo(sx, sy, sx, sy + sr);
    sparkPath.quadraticBezierTo(sx, sy, sx - sr, sy);
    sparkPath.quadraticBezierTo(sx, sy, sx, sy - sr);
    sparkPath.close();

    canvas.drawPath(sparkPath, sparkPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
