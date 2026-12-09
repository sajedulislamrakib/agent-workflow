import 'package:flutter/material.dart';

import '../theme/wafa_theme.dart';

/// Soft pulsing skeleton placeholder line that respects OS reduce-motion.
class WafaSkeletonLine extends StatefulWidget {
  const WafaSkeletonLine({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<WafaSkeletonLine> createState() => _WafaSkeletonLineState();
}

class _WafaSkeletonLineState extends State<WafaSkeletonLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _opacity = Tween<double>(begin: 0.45, end: 0.85).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;

    return ExcludeSemantics(
      child: FadeTransition(
        opacity: _opacity,
        child: Container(
          width: widget.width ?? double.infinity,
          height: widget.height ?? metrics.sp12,
          decoration: BoxDecoration(
            color: colors.bgHover,
            borderRadius: BorderRadius.circular(metrics.radiusSmall),
          ),
        ),
      ),
    );
  }
}
