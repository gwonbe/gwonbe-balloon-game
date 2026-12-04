import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Circular timer that keeps the displayed seconds centered and contained.
class StopwatchTimer extends StatelessWidget {
  final String value;
  final double size;
  final double? progress;
  final Color color;
  final Color? faceColor;

  const StopwatchTimer({
    super.key,
    required this.value,
    this.size = 56,
    this.progress,
    this.color = const Color(0xFF2279C2),
    this.faceColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasProgress = progress != null;
    final scale = MediaQuery.textScalerOf(context).scale(22) / 22;
    final effectiveSize = math.min(size * math.max(1, scale), 96.0).toDouble();
    return SizedBox.square(
      dimension: effectiveSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (hasProgress)
            SizedBox.square(
              dimension: effectiveSize,
              child: CustomPaint(
                painter: _CountdownRingPainter(
                  progress: progress!.clamp(0, 1).toDouble(),
                  color: color,
                ),
              ),
            )
          else if (faceColor != null)
            Container(
              decoration: BoxDecoration(color: faceColor, shape: BoxShape.circle),
            ),
          Padding(
            padding: const EdgeInsets.all(3),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: color,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  height: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CountdownRingPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _CountdownRingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 4.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final trackPaint = Paint()
      ..color = color.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    if (progress > 0) {
      final startAngle = -math.pi / 2 + math.pi * 2 * (1 - progress);
      canvas.drawArc(
        rect,
        startAngle,
        math.pi * 2 * progress,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CountdownRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
