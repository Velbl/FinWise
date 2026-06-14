import 'dart:math' as math;
import 'package:flutter/material.dart';

/// A compact radial gauge — the core "instrument" of the control-room
/// dashboard. Draws a 270° track with a colored value arc, a bold center
/// label, and an optional caption underneath.
class StatusGauge extends StatelessWidget {
  /// Fill fraction 0..1.
  final double value;

  /// Status color for the value arc + center label.
  final Color color;

  /// Big text in the middle (e.g. "68%").
  final String centerLabel;

  /// Small text above the gauge (the instrument's name).
  final String title;

  /// Small text below the gauge.
  final String? caption;

  final double size;

  const StatusGauge({
    super.key,
    required this.value,
    required this.color,
    required this.centerLabel,
    required this.title,
    this.caption,
    this.size = 96,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF9CA3AF),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _GaugePainter(value.clamp(0, 1).toDouble(), color),
            child: Center(
              child: Text(
                centerLabel,
                style: TextStyle(
                  color: color,
                  fontSize: size * 0.24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: 8),
          Text(
            caption!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 11),
          ),
        ],
      ],
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double value;
  final Color color;

  _GaugePainter(this.value, this.color);

  static const double _start = math.pi * 0.75; // 135°
  static const double _sweep = math.pi * 1.5; // 270°

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 7;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..color = const Color(0xFF2A3142)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, _start, _sweep, false, track);
    canvas.drawArc(rect, _start, _sweep * value, false, arc);
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.value != value || old.color != color;
}
