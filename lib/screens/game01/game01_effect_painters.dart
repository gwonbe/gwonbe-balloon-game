import 'dart:math';

import 'package:flutter/material.dart';

// ───────── 폭탄 그리기 ─────────

class BombPainter extends CustomPainter {
  const BombPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // 폭탄 몸체의 중심 좌표와 반지름 설정
    final Offset center = Offset(size.width * 0.48, size.height * 0.59);
    final double radius = size.width * 0.32;

    // 폭탄 그림자 : 폭탄 아래쪽에 반투명한 원을 그려 입체감 표현
    canvas.drawCircle(
      center + const Offset(1.5, 2.5),
      radius,
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );

    // 폭탄 몸체 : 어두운 회색에서 검은색으로 이어지는 그라데이션 적용
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4A4A4A), Color(0xFF171717)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    // 폭탄 왼쪽 위에 타원형 반사광을 그려 광택 표현
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(-radius * 0.32, -radius * 0.35),
        width: radius * 0.48,
        height: radius * 0.28,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );

    // 폭탄 심지 : 폭탄 몸체에서 시작해 오른쪽 위로 이어지는 심지 경로 생성
    final Path fuse = Path()
      ..moveTo(center.dx + radius * 0.55, center.dy - radius * 0.62)
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height * 0.24,
        size.width * 0.72,
        size.height * 0.12,
      );

    // 생성한 경로에 갈색 선을 적용해 심지 그리기
    canvas.drawPath(
      fuse,
      Paint()
        ..color = const Color(0xFF795548)
        ..style = PaintingStyle
            .stroke // PaintingStyle.stroke: 내부를 채우지 않고 테두리 선만 그림
        ..strokeWidth = size.width * 0.09
        ..strokeCap = StrokeCap.round, // StrokeCap.round: 선의 끝부분을 둥글게 처리
    );

    // 불꽃의 중심 좌표 설정
    final Offset spark = Offset(size.width * 0.74, size.height * 0.12);

    // 불꽃을 그릴 때 사용할 노란색 페인트 설정
    final Paint sparkPaint = Paint()
      ..color = const Color(0xFFFFB300)
      ..strokeWidth = size.width * 0.055
      ..strokeCap = StrokeCap.round;

    // 불꽃 중심을 기준으로 4개의 방향 좌표를 순회
    for (final Offset ray in const [
      Offset(-0.10, -0.04),
      Offset(0.08, -0.09),
      Offset(0.13, 0.05),
      Offset(-0.02, 0.11),
    ]) {
      // 각 방향 좌표를 이용해 불꽃 중심에서 바깥쪽으로 선을 그린다. 선의 시작점과 끝점을 계산해 불꽃이 퍼지는 모양을 표현한다.
      canvas.drawLine(
        spark + Offset(ray.dx * size.width * 0.55, ray.dy * size.height * 0.55),
        spark + Offset(ray.dx * size.width, ray.dy * size.height),
        sparkPaint,
      );
    }
  }

  @override
  // 폭탄은 고정된 그림이므로 다시 그릴 필요가 없음을 반환
  bool shouldRepaint(covariant BombPainter oldDelegate) => false;
}

class ExplosionPainter extends CustomPainter {
  final double progress;

  const ExplosionPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double fade = (1 - progress).clamp(0.0, 1.0);
    final double radius = size.width * (0.19 + progress * 0.48);

    canvas.drawCircle(
      center,
      radius * 0.78,
      Paint()
        ..color = const Color(0xFFFF5722).withValues(alpha: fade * 0.52)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    // 불이 폭발 주위로 퍼지며 폭탄과 함께 사라진다.
    for (int i = 0; i < 14; i++) {
      final double angle = (i * 2 * pi / 14) + progress * 0.22;
      final double innerRadius = radius * (0.4 + (i.isEven ? 0.12 : 0));
      final double outerRadius = radius * (1.0 + (i % 3) * 0.14);
      final double halfWidth = radius * (i.isEven ? 0.18 : 0.14);
      final Offset direction = Offset(cos(angle), sin(angle));
      final Offset tangent = Offset(-direction.dy, direction.dx);
      final Offset base = center + direction * innerRadius;
      final Offset tip = center + direction * outerRadius;
      final double curveRadius = (innerRadius + outerRadius) * 0.42;
      final Path flame = Path()
        ..moveTo(
          base.dx - tangent.dx * halfWidth,
          base.dy - tangent.dy * halfWidth,
        )
        ..quadraticBezierTo(
          center.dx +
              direction.dx * curveRadius -
              tangent.dx * halfWidth * 0.45,
          center.dy +
              direction.dy * curveRadius -
              tangent.dy * halfWidth * 0.45,
          tip.dx,
          tip.dy,
        )
        ..quadraticBezierTo(
          center.dx +
              direction.dx * curveRadius +
              tangent.dx * halfWidth * 0.45,
          center.dy +
              direction.dy * curveRadius +
              tangent.dy * halfWidth * 0.45,
          base.dx + tangent.dx * halfWidth,
          base.dy + tangent.dy * halfWidth,
        )
        ..close();
      canvas.drawPath(
        flame,
        Paint()
          ..color =
              (i.isEven ? const Color(0xFFFF5722) : const Color(0xFFFF9800))
                  .withValues(alpha: fade),
      );
    }

    canvas.drawCircle(
      center,
      radius * 0.72,
      Paint()
        ..color = const Color(0xFFFFC107).withValues(alpha: fade * 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5 * fade,
    );
    canvas.drawCircle(
      center,
      radius * 0.34,
      Paint()
        ..color = const Color(0xFFFFF176).withValues(alpha: fade * 0.95)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
  }

  @override
  bool shouldRepaint(covariant ExplosionPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class ConfettiPainter extends CustomPainter {
  final double progress;
  final List<Color> colors;

  const ConfettiPainter(this.progress, this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final double travel = Curves.easeOutCubic.transform(progress);
    final double fade = (1 - progress).clamp(0.0, 1.0);
    final Offset origin = Offset(size.width / 2, size.height * 0.56);
    final Paint paint = Paint();

    for (int i = 0; i < 32; i++) {
      final int spreadTier = i % 4;
      final int colorIndex = colors.length <= 4
          ? min(colors.length - 1, 3 - spreadTier)
          : i % colors.length;
      paint.color = colors[colorIndex].withValues(alpha: fade);
      final double angle = -pi / 2 + (2 * pi * i / 32);
      final double distance = size.shortestSide * (0.28 + spreadTier * 0.045);
      final double x = cos(angle) * distance * travel;
      final double y =
          sin(angle) * distance * travel +
          size.height * 0.035 * progress * progress;
      final Offset center = origin + Offset(x, y);
      final double particleSize = 7 + spreadTier * 2.2;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate((i.isEven ? 1 : -1) * progress * (2 + i % 3));
      if (i % 3 == 0) {
        canvas.drawCircle(Offset.zero, particleSize * 0.55, paint);
      } else {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: particleSize,
            height: particleSize * 0.62,
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
