import 'package:multi_split_view/multi_split_view.dart';

import '../../../core/constants/layout_limits.dart';
import '../domain/shell_models.dart';

/// Builds the `multi_split_view` areas for the current persisted layout.
///
/// Extracted from the shell widget so the layout math is a pure, testable
/// function independent of widgets and controllers.
List<Area> buildShellAreas(PersistedLayout layout, double availableWidth) {
  final compactViewport = availableWidth < LayoutLimits.minWindowWidth;
  final leftMin = compactViewport ? 140.0 : LayoutLimits.leftMin;
  final rightMin = compactViewport ? 180.0 : LayoutLimits.rightMin;
  final centerMin = compactViewport ? 240.0 : LayoutLimits.centerMin;

  return [
    if (layout.leftOpen)
      Area(
        id: 'sidebar',
        size: layout.leftWidth.clamp(leftMin, LayoutLimits.leftMax),
        min: leftMin,
        max: LayoutLimits.leftMax,
      ),
    Area(id: 'canvas', flex: 1, min: centerMin),
    if (layout.rightOpen)
      Area(
        id: 'explorer',
        size: layout.rightWidth.clamp(rightMin, LayoutLimits.rightMax),
        min: rightMin,
        max: LayoutLimits.rightMax,
      ),
  ];
}
