import 'package:material_ui/material_ui.dart';

class GoldWaveBackground extends StatelessWidget {
  final Widget child;

  const GoldWaveBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0.0, -0.1),
          radius: 1.1,
          colors: [
            Color(0xFF17181C),
            Color(0xFF0A0B0E),
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _GoldWavePainter(),
          ),
          child,
        ],
      ),
    );
  }
}

class _GoldWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Top-left subtle outer glow wave
    final topGlowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFFFBBF24).withValues(alpha: 0.25),
          const Color(0xFFD97706).withValues(alpha: 0.04),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w * 0.85, h * 0.24));

    final topGlowPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.72, 0)
      ..cubicTo(
        w * 0.45,
        h * 0.09,
        w * 0.25,
        h * 0.17,
        0,
        h * 0.20,
      )
      ..close();
    canvas.drawPath(topGlowPath, topGlowPaint);

    // Top-left primary golden wave
    final topPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFFDE047),
          Color(0xFFF59E0B),
          Color(0xFFB45309),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w * 0.65, h * 0.15));

    final topPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.56, 0)
      ..cubicTo(
        w * 0.36,
        h * 0.055,
        w * 0.18,
        h * 0.11,
        0,
        h * 0.135,
      )
      ..close();
    canvas.drawPath(topPath, topPaint);

    // Bottom-right subtle outer glow wave
    final bottomGlowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomRight,
        end: Alignment.topLeft,
        colors: [
          const Color(0xFFFBBF24).withValues(alpha: 0.24),
          const Color(0xFFD97706).withValues(alpha: 0.03),
        ],
      ).createShader(Rect.fromLTWH(w * 0.1, h * 0.76, w * 0.9, h * 0.24));

    final bottomGlowPath = Path()
      ..moveTo(w, h)
      ..lineTo(w * 0.18, h)
      ..cubicTo(
        w * 0.48,
        h * 0.93,
        w * 0.68,
        h * 0.83,
        w,
        h * 0.78,
      )
      ..close();
    canvas.drawPath(bottomGlowPath, bottomGlowPaint);

    // Bottom-right primary golden wave
    final bottomPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.bottomRight,
        end: Alignment.topLeft,
        colors: [
          Color(0xFFFDE047),
          Color(0xFFF59E0B),
          Color(0xFFB45309),
        ],
      ).createShader(Rect.fromLTWH(w * 0.25, h * 0.83, w * 0.75, h * 0.17));

    final bottomPath = Path()
      ..moveTo(w, h)
      ..lineTo(w * 0.34, h)
      ..cubicTo(
        w * 0.56,
        h * 0.95,
        w * 0.76,
        h * 0.87,
        w,
        h * 0.835,
      )
      ..close();
    canvas.drawPath(bottomPath, bottomPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
