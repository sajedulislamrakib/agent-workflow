import 'package:flutter/material.dart';

import '../theme/wafa_theme.dart';

/// Signature Wafa 'W' geometric mark inside a sky-tinted rounded box.
class WafaAvatarMark extends StatelessWidget {
  const WafaAvatarMark({
    super.key,
    this.size,
  });

  final double? size;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final resolvedSize = size ?? metrics.sp24;

    return ExcludeSemantics(
      child: Container(
        width: resolvedSize,
        height: resolvedSize,
        decoration: BoxDecoration(
          color: colors.tintFill(colors.accentSky),
          borderRadius: BorderRadius.circular(metrics.radiusSmall),
          border: Border.all(
            color: colors.tintBorder(colors.accentSky),
            width: metrics.borderWidth,
          ),
        ),
        child: CustomPaint(
          painter: _WafaLogoPainter(color: colors.accentSky),
        ),
      ),
    );
  }
}

class _WafaLogoPainter extends CustomPainter {
  const _WafaLogoPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final sx = size.width / 16.0;
    final sy = size.height / 16.0;

    final path = Path()
      ..moveTo(3.4 * sx, 4.4 * sy)
      ..lineTo(5.8 * sx, 11.8 * sy)
      ..lineTo(8.0 * sx, 6.2 * sy)
      ..lineTo(10.2 * sx, 11.8 * sy)
      ..lineTo(12.6 * sx, 4.4 * sy);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WafaLogoPainter oldDelegate) =>
      oldDelegate.color != color;
}
