import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 시즌에 따라 풍선 몸체의 모양을 교체한다.
abstract class RecoveryBalloonDesign {
  const RecoveryBalloonDesign();

  Path createBodyPath(Rect bounds);
}

class StarRecoveryBalloonDesign extends RecoveryBalloonDesign {
  const StarRecoveryBalloonDesign();

  @override
  Path createBodyPath(Rect bounds) {
    final points = <Offset>[];
    for (int i = 0; i < 10; i++) {
      final angle = -math.pi / 2 + i * math.pi / 5;
      final radius = i.isEven ? 1.0 : .55;
      points.add(
        bounds.center +
            Offset(
              math.cos(angle) * bounds.width / 2 * radius,
              math.sin(angle) * bounds.height / 2 * radius,
            ),
      );
    }
    // 모서리를 둥글게 처리해 공기가 들어간 풍선처럼 보이게 한다.
    final path = Path();
    for (int i = 0; i < points.length; i++) {
      final corner = points[i];
      final before = Offset.lerp(corner, points[(i + 9) % 10], .25)!;
      final after = Offset.lerp(corner, points[(i + 1) % 10], .25)!;
      if (i == 0) {
        path.moveTo(before.dx, before.dy);
      } else {
        path.lineTo(before.dx, before.dy);
      }
      path.quadraticBezierTo(corner.dx, corner.dy, after.dx, after.dy);
    }
    return path..close();
  }
}

class RecoveryBalloonPainter extends CustomPainter {
  final RecoveryBalloonDesign design;
  final Color color;
  final double phase;

  const RecoveryBalloonPainter({
    required this.design,
    required this.color,
    required this.phase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final body = Rect.fromLTWH(
      size.width * .10,
      size.height * .08,
      size.width * .80,
      size.height * .67,
    );
    final center = body.center;
    final light = Color.lerp(color, Colors.white, .68)!;
    final dark = Color.lerp(color, Colors.black, .28)!;
    final pulse = (math.sin(phase * 5) + 1) / 2;

    // 몸체 뒤에 넓은 원형 후광을 먼저 그린다.
    final halo = Rect.fromCircle(center: center, radius: size.width * .49);
    canvas.drawCircle(
      center,
      halo.width / 2,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: .85),
            light.withValues(alpha: .65 + .2 * pulse),
            color.withValues(alpha: .35),
            color.withValues(alpha: 0),
          ],
          stops: const [0, .38, .72, 1],
        ).createShader(halo),
    );
    for (int i = 0; i < 8; i++) {
      final angle = i * math.pi / 4 + phase * .35;
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + direction * size.width * .39,
        center + direction * size.width * (.44 + .035 * pulse),
        Paint()
          ..color = Colors.white.withValues(alpha: .5 + .45 * pulse)
          ..strokeWidth = size.width * .022
          ..strokeCap = StrokeCap.round,
      );
    }

    final path = design.createBodyPath(body);
    final knotTop = Offset(size.width / 2, body.bottom - size.height * .10);
    final knotBottom = Offset(size.width / 2, body.bottom + size.height * .045);
    final string = Path()
      ..moveTo(knotBottom.dx, knotBottom.dy)
      ..quadraticBezierTo(
        size.width * .39,
        size.height * .87,
        size.width * .54,
        size.height * .99,
      );
    canvas.drawPath(
      string,
      Paint()
        ..color = dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final knot = Path()
      ..moveTo(knotTop.dx, knotTop.dy)
      ..lineTo(knotBottom.dx - size.width * .065, knotBottom.dy)
      ..quadraticBezierTo(
        knotBottom.dx,
        knotBottom.dy + size.height * .02,
        knotBottom.dx + size.width * .065,
        knotBottom.dy,
      )
      ..close();
    canvas.drawPath(knot, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.4, -.55),
          radius: 1.05,
          colors: [Colors.white, light, color, dark],
          stops: const [0, .22, .62, 1],
        ).createShader(body),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = dark
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 1.3,
    );

    // 반사광과 작은 얼굴로 말랑한 풍선 느낌을 더한다.
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(-body.width * .11, -body.height * .19),
        width: body.width * .19,
        height: body.height * .075,
      ),
      Paint()..color = Colors.white.withValues(alpha: .8),
    );
    final faceY = center.dy + body.height * .04;
    final ink = Color.lerp(dark, const Color(0xFF392634), .65)!;
    for (final side in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx + side * body.width * .105, faceY),
          width: body.width * .06,
          height: body.height * .095,
        ),
        Paint()..color = ink,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(
            center.dx + side * body.width * .19,
            faceY + body.height * .08,
          ),
          width: body.width * .10,
          height: body.height * .045,
        ),
        Paint()..color = const Color(0xFFFF8A9F).withValues(alpha: .85),
      );
    }
    final smile = Path()
      ..moveTo(center.dx - body.width * .05, faceY + body.height * .09)
      ..quadraticBezierTo(
        center.dx,
        faceY + body.height * .18,
        center.dx + body.width * .05,
        faceY + body.height * .09,
      );
    canvas.drawPath(
      smile,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant RecoveryBalloonPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.design != design ||
      oldDelegate.color != color;
}
