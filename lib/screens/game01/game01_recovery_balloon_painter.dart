import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 시즌별로 몸체 모양과 색상을 교체할 때 구현하는 인터페이스.
abstract class RecoveryBalloonDesign {
  const RecoveryBalloonDesign();

  Color get lightColor;
  Color get color;
  Color get edgeColor;

  /// 0~1 좌표 안에 몸체 윤곽을 그린다.
  Path createBodyPath(Rect bounds);
}

class StarRecoveryBalloonDesign extends RecoveryBalloonDesign {
  const StarRecoveryBalloonDesign();

  @override
  Color get lightColor => const Color(0xFFFFF9C4);
  @override
  Color get color => const Color(0xFFFFD54F);
  @override
  Color get edgeColor => const Color(0xFFFF8F00);

  @override
  Path createBodyPath(Rect bounds) {
    final path = Path();
    for (int i = 0; i < 10; i++) {
      final angle = -math.pi / 2 + i * math.pi / 5;
      final radius = i.isEven ? 1.0 : 0.46;
      final x = bounds.center.dx + math.cos(angle) * bounds.width / 2 * radius;
      final y = bounds.center.dy + math.sin(angle) * bounds.height / 2 * radius;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }
}

class RecoveryBalloonPainter extends CustomPainter {
  final RecoveryBalloonDesign design;
  final double phase;

  const RecoveryBalloonPainter({required this.design, required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final body = Rect.fromLTWH(
      size.width * .12,
      size.height * .09,
      size.width * .76,
      size.height * .66,
    );
    final path = design.createBodyPath(body);
    final pulse = (math.sin(phase * 5) + 1) / 2;
    canvas.drawPath(
      path,
      Paint()
        ..color = design.color.withValues(alpha: .40 + pulse * .3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.45),
          colors: [
            Colors.white,
            design.lightColor,
            design.color,
            design.edgeColor,
          ],
          stops: const [0, .22, .68, 1],
        ).createShader(body),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = design.edgeColor
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 1.8,
    );
    final bottom = Offset(size.width / 2, size.height * .73);
    canvas.drawLine(
      bottom,
      Offset(size.width / 2, size.height),
      Paint()
        ..color = design.edgeColor
        ..strokeWidth = 1.5,
    );
    for (int i = 0; i < 4; i++) {
      final angle = phase * 1.8 + i * math.pi / 2;
      final center =
          body.center +
          Offset(
            math.cos(angle) * size.width * .43,
            math.sin(angle) * size.height * .37,
          );
      final r = size.width * (.025 + .035 * (1 + math.sin(phase * 7 + i)) / 2);
      final glint = Path()
        ..moveTo(center.dx, center.dy - r * 1.6)
        ..lineTo(center.dx + r * .45, center.dy - r * .45)
        ..lineTo(center.dx + r, center.dy)
        ..lineTo(center.dx + r * .45, center.dy + r * .45)
        ..lineTo(center.dx, center.dy + r * 1.6)
        ..lineTo(center.dx - r * .45, center.dy + r * .45)
        ..lineTo(center.dx - r, center.dy)
        ..lineTo(center.dx - r * .45, center.dy - r * .45)
        ..close();
      canvas.drawPath(glint, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant RecoveryBalloonPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.design != design;
}
