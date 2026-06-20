import 'package:flutter/material.dart';

class EmptyFeedState extends StatelessWidget {
  const EmptyFeedState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _IllustrationPainter(),
            const SizedBox(height: 32),
            const Text(
              'Nothing here yet',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'When people you follow post something, it will show up here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.45),
                fontSize: 14,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Custom painter that draws a minimal "blank canvas + sparkles" illustration
class _IllustrationPainter extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      height: 160,
      child: CustomPaint(painter: _CanvasPainter()),
    );
  }
}

class _CanvasPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFF1E1E28);
    final framePaint = Paint()
      ..color = const Color(0xFF2E2E3E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final accentPaint = Paint()..color = const Color(0xFF7C6AF7);
    final dotPaint = Paint()..color = const Color(0xFFAB9EFF);

    // canvas frame
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(20, 10, size.width - 40, size.height - 20),
      const Radius.circular(16),
    );
    canvas.drawRRect(rect, bgPaint);
    canvas.drawRRect(rect, framePaint);

    // "photo" placeholder inside
    final inner = RRect.fromRectAndRadius(
      Rect.fromLTWH(36, 26, size.width - 72, 70),
      const Radius.circular(10),
    );
    canvas.drawRRect(inner, Paint()..color = const Color(0xFF28283A));

    // mountain lines inside inner
    final mPaint = Paint()
      ..color = const Color(0xFF3C3C56)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(40, 84)
      ..lineTo(72, 50)
      ..lineTo(100, 70)
      ..lineTo(120, 42)
      ..lineTo(size.width - 36, 84);
    canvas.drawPath(path, mPaint);

    // sparkle dots
    final positions = [
      Offset(30, 8),
      Offset(size.width - 28, 16),
      Offset(size.width - 18, size.height - 28),
      Offset(22, size.height - 22),
    ];
    for (final p in positions) {
      canvas.drawCircle(p, 3, accentPaint);
    }

    // small dots scattered
    for (final p in [
      Offset(size.width * 0.5, size.height - 14),
      Offset(size.width * 0.35, size.height - 8),
      Offset(size.width * 0.65, size.height - 10),
    ]) {
      canvas.drawCircle(p, 2, dotPaint..color = dotPaint.color.withValues(alpha: 0.4));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
