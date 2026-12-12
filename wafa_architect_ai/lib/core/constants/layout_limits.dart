/// Layout dimension constraints and bounds across the three-pane macOS shell.
abstract final class LayoutLimits {
  static const double minWindowWidth = 1200;
  static const double minWindowHeight = 800;

  static const double macTrafficLightInset = 72;

  static const double leftMin = 220;
  static const double leftMax = 360;
  static const double leftDefault = 280;

  static const double rightMin = 320;
  static const double rightMax = 560;
  static const double rightDefault = 380;

  static const double centerMin = 520;

  static const double splitMin = 0.22;
  static const double splitMax = 0.78;
  static const double splitDefault = 0.44;

  static const double settingsSidebarWidth = 260;
  static const double chatMaxWidth = 760;
  static const double commandPaletteWidth = 560;
  static const double slideOverInspectorWidth = 560;

  static const double dividerThickness = 3;
  static const double dividerHandleBuffer = 2;
}
