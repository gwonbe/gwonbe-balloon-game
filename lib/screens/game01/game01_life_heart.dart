import 'package:flutter/material.dart';
import 'package:pangteojyo/utils/app_const.dart';

/// 회복된 하트만 한 번 빛나며, 애니메이션은 게임 프레임과 독립적으로 동작한다.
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
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOut,
      builder: (context, strength, child) => Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          child!,
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: HeartNeonPainter(strength)),
            ),
          ),
        ],
      ),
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
    final path = Path()
      ..moveTo(size.width * .5, size.height * .9)
      ..cubicTo(
        size.width * .38,
        size.height * .78,
        size.width * .04,
        size.height * .55,
        size.width * .04,
        size.height * .31,
      )
      ..cubicTo(
        size.width * .04,
        size.height * .04,
        size.width * .34,
        size.height * .01,
        size.width * .5,
        size.height * .23,
      )
      ..cubicTo(
        size.width * .66,
        size.height * .01,
        size.width * .96,
        size.height * .04,
        size.width * .96,
        size.height * .31,
      )
      ..cubicTo(
        size.width * .96,
        size.height * .55,
        size.width * .62,
        size.height * .78,
        size.width * .5,
        size.height * .9,
      )
      ..close();
    const neon = Color(0xFF38F8FF);
    canvas.drawPath(
      path,
      Paint()
        ..color = neon.withValues(alpha: strength)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withValues(alpha: strength)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  @override
  bool shouldRepaint(covariant HeartNeonPainter oldDelegate) =>
      strength != oldDelegate.strength;
}
