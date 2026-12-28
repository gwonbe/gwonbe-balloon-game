import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pangteojyo/utils/app_const.dart';

/// 회복된 하트에만 짧은 빛과 반짝임을 표시한다.
class LifeHeart extends StatelessWidget {
  final bool visible;
  final int? effectRevision;

  const LifeHeart({
    super.key,
    required this.visible,
    required this.effectRevision,
  });

  @override
  Widget build(BuildContext context) {
    final heart = Icon(
      Icons.favorite_rounded,
      size: 32,
      color: visible ? AppConst.infoChipIcon : Colors.transparent,
    );
    if (!visible || effectRevision == null) return heart;
    return TweenAnimationBuilder<double>(
      key: ValueKey(effectRevision),
      tween: Tween(begin: 1, end: 0),
      duration: const Duration(milliseconds: 1200),
      builder: (context, strength, child) {
        final bounce = math.sin((1 - strength) * math.pi * 5) * strength;
        return SizedBox(
          width: 32,
          height: 32,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Transform.scale(scale: 1 + .12 * bounce, child: child),
              Positioned(
                left: -9,
                top: -9,
                width: 50,
                height: 50,
                child: IgnorePointer(
                  child: CustomPaint(painter: HeartNeonPainter(strength)),
                ),
              ),
            ],
          ),
        );
      },
      child: heart,
    );
  }
}

class HeartNeonPainter extends CustomPainter {
  final double strength;
  const HeartNeonPainter(this.strength);

  @override
  void paint(Canvas canvas, Size size) {
    if (strength <= 0) return;
    final opacity = (strength * 3).clamp(0.0, 1.0);
    final pulse = math.sin((1 - strength) * math.pi * 5);
    final center = Offset(size.width / 2, size.height / 2);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    final scale = (1 + .045 * pulse) * 1.08;
    canvas.scale(scale);
    final heart = Path()
      ..moveTo(0, 16)
      ..cubicTo(-5, 12, -18, 3, -18, -6)
      ..cubicTo(-18, -17, -6, -20, 0, -10)
      ..cubicTo(6, -20, 18, -17, 18, -6)
      ..cubicTo(18, 3, 5, 12, 0, 16)
      ..close();
    const pink = Color(0xFFFF55B6);
    const lavender = Color(0xFFB878FF);
    for (final layer in [
      (lavender, 9.0, 5.0),
      (pink, 6.0, 2.0),
      (const Color(0xFFFFB7E5), 4.0, 0.0),
      (Colors.white, 1.8, 0.0),
    ]) {
      final paint = Paint()
        ..color = layer.$1.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = layer.$2;
      if (layer.$3 > 0) {
        paint.maskFilter = MaskFilter.blur(BlurStyle.normal, layer.$3);
      }
      canvas.drawPath(heart, paint);
    }
    canvas.restore();

    // 하트 주위에 작은 별빛이 나타났다 사라진다.
    for (int i = 0; i < 4; i++) {
      final angle = i * math.pi / 2 + math.pi / 4;
      final distance = 22 + (1 - strength) * 3;
      final point =
          center + Offset(math.cos(angle), math.sin(angle)) * distance;
      final radius = (2.5 + 1.2 * math.sin(strength * 12 + i)) * opacity;
      final sparkle = Path()
        ..moveTo(point.dx, point.dy - radius * 1.4)
        ..quadraticBezierTo(
          point.dx + radius * .25,
          point.dy - radius * .25,
          point.dx + radius,
          point.dy,
        )
        ..quadraticBezierTo(
          point.dx + radius * .25,
          point.dy + radius * .25,
          point.dx,
          point.dy + radius * 1.4,
        )
        ..quadraticBezierTo(
          point.dx - radius * .25,
          point.dy + radius * .25,
          point.dx - radius,
          point.dy,
        )
        ..quadraticBezierTo(
          point.dx - radius * .25,
          point.dy - radius * .25,
          point.dx,
          point.dy - radius * 1.4,
        )
        ..close();
      canvas.drawPath(
        sparkle,
        Paint()
          ..color = (i.isEven ? Colors.white : const Color(0xFFFFE58A))
              .withValues(alpha: opacity),
      );
    }
  }

  @override
  bool shouldRepaint(covariant HeartNeonPainter oldDelegate) =>
      strength != oldDelegate.strength;
}
