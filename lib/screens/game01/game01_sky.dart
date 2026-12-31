import 'dart:math';

import 'package:flutter/material.dart';

enum Game01SkyPeriod { day, sunset, night, dawn }

class Game01Sky extends StatelessWidget {
  final Game01SkyPeriod period;
  final Widget child;

  const Game01Sky({super.key, required this.period, required this.child});

  List<Color> get _colors => switch (period) {
    Game01SkyPeriod.day => [Color(0xFFA7DFE1), Color(0xFFCCFFFE), Color(0xFFEBFCFF)],
    Game01SkyPeriod.sunset => const [Color(0xFF71529A), Color(0xFFF59A75), Color(0xFFFFD79A),],
    Game01SkyPeriod.night => const [Color(0xFF10131C), Color(0xFF202633), Color(0xFF303A48),],
    Game01SkyPeriod.dawn => const [Color(0xFF777DB5), Color(0xFFF5B8C7), Color(0xFFFFE3BC),],
  };

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedContainer(
          duration: const Duration(seconds: 2),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: _colors,
            ),
          ),
        ),
        IgnorePointer(
          child: AnimatedSwitcher(
            duration: const Duration(seconds: 2),
            child: CustomPaint(
              key: ValueKey(period),
              painter: _SkyDetailsPainter(period),
              size: Size.infinite,
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _SkyDetailsPainter extends CustomPainter {
  final Game01SkyPeriod period;

  const _SkyDetailsPainter(this.period);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || period != Game01SkyPeriod.night) return;
    // 화면 전체에 고르게 퍼지도록 영역마다 별 위치를 무작위로 정한다.
    // 고정 시드를 사용해 다시 그릴 때 별이 움직이지 않게 한다.
    final random = Random(42);
    const int columns = 6;
    const int rows = 9;
    for (int row = 0; row < rows; row++) {
      for (int column = 0; column < columns; column++) {
        final double x = (column + 0.15 + random.nextDouble() * 0.7) / columns * size.width;
        final double y = (row + 0.15 + random.nextDouble() * 0.7) / rows * size.height;
        final double radius = 0.7 + random.nextDouble() * 1.2;
        final double opacity = 0.45 + random.nextDouble() * 0.5;
        canvas.drawCircle(
          Offset(x, y),
          radius,
          Paint()..color = Colors.white.withValues(alpha: opacity),
        );
      }
    }
    final double radius = size.shortestSide * 0.075;
    final Offset center = Offset(
      size.width * 0.78,
      size.height * 0.22,
    );
    const Color glow = Color(0xFFDBE7FF);
    canvas.drawCircle(
      center,
      radius * 2.4,
      Paint()..shader = RadialGradient(
        colors: [glow.withValues(alpha: 0.55), glow.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 2.4)),
    );
    canvas.drawCircle(center, radius, Paint()..color = glow);
  }

  @override
  bool shouldRepaint(covariant _SkyDetailsPainter oldDelegate) =>
      oldDelegate.period != period;
}
