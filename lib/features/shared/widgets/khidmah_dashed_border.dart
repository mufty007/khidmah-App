import 'package:flutter/material.dart';

/// Rounded rectangle with a dashed stroke — used for progress / discovery cards.
class KhidmahDashedBorder extends StatelessWidget {
  const KhidmahDashedBorder({
    super.key,
    required this.child,
    this.color,
    this.strokeWidth = 1.5,
    this.radius = 20,
    this.dashWidth = 6,
    this.dashGap = 4,
  });

  final Widget child;
  final Color? color;
  final double strokeWidth;
  final double radius;
  final double dashWidth;
  final double dashGap;

  @override
  Widget build(BuildContext context) {
    final borderColor = color ?? Colors.grey.withValues(alpha: 0.4);

    return CustomPaint(
      painter: _DashedBorderPainter(
        color: borderColor,
        strokeWidth: strokeWidth,
        radius: radius,
        dashWidth: dashWidth,
        dashGap: dashGap,
      ),
      child: child,
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
    required this.dashWidth,
    required this.dashGap,
  });

  final Color color;
  final double strokeWidth;
  final double radius;
  final double dashWidth;
  final double dashGap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final path = Path()..addRRect(rrect);

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + dashWidth).clamp(0.0, metric.length);
        if (end > distance) {
          canvas.drawPath(metric.extractPath(distance, end), paint);
        }
        distance += dashWidth + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.radius != radius;
  }
}
