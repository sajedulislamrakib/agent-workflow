export interface DeliverableFile {
  id: string;
  section: string;
  title: string;
  path: string;
  language: string;
  summary: string;
  content: string;
}

export const FLUTTER_DESIGN_RATIONALE = `Wafa Architect AI is crafted for extended late-night architecture and code-review sessions on macOS.
Rather than pure black or neon accents, the palette layers five warm slate-charcoal elevations (#121418 through #28303D) paired with warm parchment ink (#E4E1D8) to keep eye fatigue minimal while preserving WCAG AA legibility (>11.4:1 on primary prose).
Spatial separation relies on crisp 1px structural borders and subtle tonal elevation shifts instead of heavy drop shadows, reserving soft elevation exclusively for floating overlays, popovers, and the 560px slide-over inspector.
The three-pane resizable macOS shell (280px sidebar, >=520px conversational canvas, 380px workspace explorer/inspector) keeps long-form reasoning, live SSE tool telemetry, and generated source code visible simultaneously without context-switching.
Every interactive control is keyboard-first with discoverable macOS shortcut hints, focus-visible sky rings (#7CB4E6), and reduced-motion-safe 140ms ease-out transitions.
All colors, typography, radii, and spacing live in strongly typed Flutter ThemeExtensions so widgets remain declarative, null-safe, and free of hardcoded visual literals.`;

export const FLUTTER_COMPONENT_HIERARCHY = `WafaArchitectApp (ProviderScope + MaterialApp.router)
└── WafaMacShellScreen (Shortcuts + Actions + FocusTraversalGroup)
    ├── WafaTitleBar (48px, DragToMoveArea + macOS traffic lights inset)
    │   ├── WafaIconButton (Sidebar Toggle · Cmd+B)
    │   ├── EditableSessionTitle (Click-to-rename inline TextField)
    │   ├── WafaStatusPill (Local Engine localhost:3333 + Retry ghost action)
    │   ├── WafaContextPillPopover (Model & Stack selector)
    │   ├── WafaButton.primary ("New Session" · Cmd+N)
    │   └── WafaIconButton (Explorer Toggle · Cmd+\\)
    ├── MultiSplitView (Horizontal 3-pane persisted layout)
    │   ├── [Left 280px] SessionSidebarPane
    │   │   ├── WafaSearchField ("Search discussions" · Cmd+F)
    │   │   ├── GroupedSessionList (Today / Yesterday / Previous 7 Days / Earlier)
    │   │   │   └── SessionListRow (2px sky accent bar + Stack Chip + hover Pin/Rename/Delete)
    │   │   └── SidebarFooter (Settings icon + State Debug Toggle + App Version)
    │   ├── [Center >=520px] ConversationalCanvasPane (ConstrainedBox maxWidth: 760)
    │   │   ├── MessageStreamList | NewSessionEmptyState | CanvasSkeletonLoader
    │   │   │   ├── UserMessageBubble (right-aligned, bg.elevated)
    │   │   │   └── AssistantMessageColumn (Wafa avatar + MarkdownBody)
    │   │   │       ├── LiveActivityTimeline (Collapsible ToolBadge group)
    │   │   │       ├── WafaCodeBlock (Fira Code + Copy + Open in Inspector)
    │   │   │       └── WafaBlueprintCard (4 collapsible phases + Approve/Revise/Copy)
    │   │   └── WafaSmartComposer (Floating radius-14 bar + Quick Action Chips + Context Attach)
    │   └── [Right 380px] WorkspaceInspectorPane (Tree | Split | Code)
    │       ├── WorkspaceExplorerTree (Workspace dropdown + Refresh + Open in Finder + ContextMenu)
    │       │   └── WafaTreeRow (Chevrons, file icons, amber/new indicators)
    │       └── CodeInspectorPanel (Closable FileTab bar + Sticky Breadcrumb + Toolbar + HighlightView)
    ├── InspectorSlideOverDrawer (560px overlay when right pane collapsed)
    ├── WafaCommandPaletteDialog (560px centered modal · Cmd+K)
    └── WafaToastOverlay (Non-blocking bottom-right feedback)`;

export const FLUTTER_DELIVERABLE_FILES: DeliverableFile[] = [
  {
    id: 'pubspec',
    section: '7. Packages',
    title: 'pubspec.yaml',
    path: 'pubspec.yaml',
    language: 'yaml',
    summary: 'Flutter 3.24+ desktop dependencies including Riverpod, MultiSplitView, Lucide, and ReHighlight.',
    content: `name: wafa_architect_ai
description: Personal AI Lead Software Engineer & macOS Desktop Workspace by Wafa Tech Lab.
publish_to: 'none'
version: 1.4.2+42

environment:
  sdk: '>=3.5.0 <4.0.0'
  flutter: '>=3.24.0'

dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod: ^2.6.1
  google_fonts: ^6.2.1
  flutter_markdown: ^0.7.4
  re_highlight: ^0.0.3
  flutter_animate: ^4.5.0
  lucide_icons: ^0.257.0
  multi_split_view: ^3.2.2
  window_manager: ^0.4.2
  macos_window_utils: ^1.5.0
  shared_preferences: ^2.3.2
  intl: ^0.19.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0

flutter:
  uses-material-design: true
`,
  },
  {
    id: 'theme-colors',
    section: '2. Design System',
    title: 'WafaColors ThemeExtension',
    path: 'lib/core/theme/wafa_colors.dart',
    language: 'dart',
    summary: 'Exact warm dark color tokens with accent tint helpers (14% fill, 30% border).',
    content: `import 'package:flutter/material.dart';

@immutable
class WafaColors extends ThemeExtension<WafaColors> {
  const WafaColors({
    required this.bgBase,
    required this.bgSurface,
    required this.bgElevated,
    required this.bgHover,
    required this.bgSelected,
    required this.borderSubtle,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accentSky,
    required this.accentAmber,
    required this.statusSuccess,
    required this.statusError,
  });

  final Color bgBase;
  final Color bgSurface;
  final Color bgElevated;
  final Color bgHover;
  final Color bgSelected;
  final Color borderSubtle;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accentSky;
  final Color accentAmber;
  final Color statusSuccess;
  final Color statusError;

  static const WafaColors dark = WafaColors(
    bgBase: Color(0xFF121418),
    bgSurface: Color(0xFF181B20),
    bgElevated: Color(0xFF1E222A),
    bgHover: Color(0xFF232833),
    bgSelected: Color(0xFF28303D),
    borderSubtle: Color(0xFF252A34),
    borderStrong: Color(0xFF343B48),
    textPrimary: Color(0xFFE4E1D8),
    textSecondary: Color(0xFFA8A59B),
    textMuted: Color(0xFF6F7480),
    accentSky: Color(0xFF7CB4E6),
    accentAmber: Color(0xFFE3B766),
    statusSuccess: Color(0xFF8DBE9B),
    statusError: Color(0xFFD98B80),
  );

  // Accent tint helpers: 14% background, 30% border
  Color tintFill(Color accent) => accent.withValues(alpha: 0.14);
  Color tintBorder(Color accent) => accent.withValues(alpha: 0.30);

  @override
  WafaColors copyWith({
    Color? bgBase,
    Color? bgSurface,
    Color? bgElevated,
    Color? bgHover,
    Color? bgSelected,
    Color? borderSubtle,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accentSky,
    Color? accentAmber,
    Color? statusSuccess,
    Color? statusError,
  }) {
    return WafaColors(
      bgBase: bgBase ?? this.bgBase,
      bgSurface: bgSurface ?? this.bgSurface,
      bgElevated: bgElevated ?? this.bgElevated,
      bgHover: bgHover ?? this.bgHover,
      bgSelected: bgSelected ?? this.bgSelected,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accentSky: accentSky ?? this.accentSky,
      accentAmber: accentAmber ?? this.accentAmber,
      statusSuccess: statusSuccess ?? this.statusSuccess,
      statusError: statusError ?? this.statusError,
    );
  }

  @override
  WafaColors lerp(covariant ThemeExtension<WafaColors>? other, double t) {
    if (other is! WafaColors) return this;
    return WafaColors(
      bgBase: Color.lerp(bgBase, other.bgBase, t)!,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t)!,
      bgElevated: Color.lerp(bgElevated, other.bgElevated, t)!,
      bgHover: Color.lerp(bgHover, other.bgHover, t)!,
      bgSelected: Color.lerp(bgSelected, other.bgSelected, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accentSky: Color.lerp(accentSky, other.accentSky, t)!,
      accentAmber: Color.lerp(accentAmber, other.accentAmber, t)!,
      statusSuccess: Color.lerp(statusSuccess, other.statusSuccess, t)!,
      statusError: Color.lerp(statusError, other.statusError, t)!,
    );
  }
}
`,
  },
  {
    id: 'theme-tokens',
    section: '2. Design System',
    title: 'WafaTheme, Typography & Metrics',
    path: 'lib/core/theme/wafa_theme.dart',
    language: 'dart',
    summary: 'Complete Material 3 ThemeData, Inter + Fira Code styles, 4pt spacing, and radii extensions.',
    content: `import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'wafa_colors.dart';

@immutable
class WafaMetrics extends ThemeExtension<WafaMetrics> {
  const WafaMetrics({
    this.sp4 = 4,
    this.sp8 = 8,
    this.sp12 = 12,
    this.sp16 = 16,
    this.sp20 = 20,
    this.sp24 = 24,
    this.sp32 = 32,
    this.radiusChip = 6,
    this.radiusCard = 10,
    this.radiusComposer = 14,
    this.overlayShadow = const [
      BoxShadow(
        color: Color(0x59000000),
        blurRadius: 24,
        offset: Offset(0, 8),
      ),
    ],
  });

  final double sp4;
  final double sp8;
  final double sp12;
  final double sp16;
  final double sp20;
  final double sp24;
  final double sp32;
  final double radiusChip;
  final double radiusCard;
  final double radiusComposer;
  final List<BoxShadow> overlayShadow;

  @override
  WafaMetrics copyWith({
    double? radiusChip,
    double? radiusCard,
    double? radiusComposer,
  }) {
    return WafaMetrics(
      radiusChip: radiusChip ?? this.radiusChip,
      radiusCard: radiusCard ?? this.radiusCard,
      radiusComposer: radiusComposer ?? this.radiusComposer,
    );
  }

  @override
  WafaMetrics lerp(covariant ThemeExtension<WafaMetrics>? other, double t) {
    if (other is! WafaMetrics) return this;
    return WafaMetrics(
      radiusChip: lerpDouble(radiusChip, other.radiusChip, t)!,
      radiusCard: lerpDouble(radiusCard, other.radiusCard, t)!,
      radiusComposer: lerpDouble(radiusComposer, other.radiusComposer, t)!,
    );
  }
}

@immutable
class WafaTypography extends ThemeExtension<WafaTypography> {
  const WafaTypography({
    required this.title,
    required this.sectionLabel,
    required this.body,
    required this.small,
    required this.micro,
    required this.code,
  });

  final TextStyle title;
  final TextStyle sectionLabel;
  final TextStyle body;
  final TextStyle small;
  final TextStyle micro;
  final TextStyle code;

  factory WafaTypography.fromColors(WafaColors colors) {
    final baseInter = GoogleFonts.inter(color: colors.textPrimary);
    return WafaTypography(
      title: baseInter.copyWith(fontSize: 18, fontWeight: FontWeight.w600, height: 1.3),
      sectionLabel: baseInter.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.66, // 0.06em at 11px
        color: colors.textMuted,
      ),
      body: baseInter.copyWith(fontSize: 14, fontWeight: FontWeight.w400, height: 1.6),
      small: baseInter.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: colors.textSecondary,
      ),
      micro: baseInter.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        height: 1.3,
        color: colors.textMuted,
      ),
      code: GoogleFonts.firaCode(
        fontSize: 13,
        height: 1.6,
        color: colors.textPrimary,
        fontFeatures: const [
          FontFeature.enable('liga'),
          FontFeature.enable('calt'),
        ],
      ),
    );
  }

  @override
  WafaTypography copyWith({
    TextStyle? title,
    TextStyle? sectionLabel,
    TextStyle? body,
    TextStyle? small,
    TextStyle? micro,
    TextStyle? code,
  }) {
    return WafaTypography(
      title: title ?? this.title,
      sectionLabel: sectionLabel ?? this.sectionLabel,
      body: body ?? this.body,
      small: small ?? this.small,
      micro: micro ?? this.micro,
      code: code ?? this.code,
    );
  }

  @override
  WafaTypography lerp(covariant ThemeExtension<WafaTypography>? other, double t) {
    if (other is! WafaTypography) return this;
    return WafaTypography(
      title: TextStyle.lerp(title, other.title, t)!,
      sectionLabel: TextStyle.lerp(sectionLabel, other.sectionLabel, t)!,
      body: TextStyle.lerp(body, other.body, t)!,
      small: TextStyle.lerp(small, other.small, t)!,
      micro: TextStyle.lerp(micro, other.micro, t)!,
      code: TextStyle.lerp(code, other.code, t)!,
    );
  }
}

extension WafaThemeContext on BuildContext {
  WafaColors get wafaColors => Theme.of(this).extension<WafaColors>()!;
  WafaMetrics get wafaMetrics => Theme.of(this).extension<WafaMetrics>()!;
  WafaTypography get wafaType => Theme.of(this).extension<WafaTypography>()!;
}

ThemeData buildWafaTheme() {
  const colors = WafaColors.dark;
  const metrics = WafaMetrics();
  final typography = WafaTypography.fromColors(colors);

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: colors.bgBase,
    canvasColor: colors.bgSurface,
    dividerColor: colors.borderSubtle,
    colorScheme: ColorScheme.dark(
      primary: colors.accentSky,
      onPrimary: colors.bgBase,
      secondary: colors.accentAmber,
      onSecondary: colors.bgBase,
      surface: colors.bgSurface,
      onSurface: colors.textPrimary,
      error: colors.statusError,
      onError: colors.bgBase,
      outline: colors.borderSubtle,
      outlineVariant: colors.borderStrong,
    ),
    focusColor: colors.accentSky.withValues(alpha: 0.28),
    hoverColor: colors.bgHover,
    splashFactory: NoSplash.splashFactory,
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 350),
      decoration: BoxDecoration(
        color: colors.bgElevated,
        borderRadius: BorderRadius.circular(metrics.radiusChip),
        border: Border.all(color: colors.borderStrong),
        boxShadow: metrics.overlayShadow,
      ),
      textStyle: typography.small.copyWith(color: colors.textPrimary),
    ),
    extensions: [colors, metrics, typography],
  );
}
`,
  },
  {
    id: 'agent-events',
    section: '5. SSE Contract',
    title: 'AgentEvent Stream Interface',
    path: 'lib/features/agent/domain/agent_event.dart',
    language: 'dart',
    summary: 'Null-safe Dart 3 sealed class contract ready to plug into localhost:3333 SSE stream.',
    content: `import 'package:flutter/foundation.dart';

enum ToolRunState { queued, running, done, failed }

enum BlueprintLifecycle { draft, awaitingApproval, building, done }

enum PhaseProgress { pending, running, done }

@immutable
sealed class AgentEvent {
  const AgentEvent({required this.timestamp});
  final DateTime timestamp;
}

final class AgentThinkingEvent extends AgentEvent {
  const AgentThinkingEvent({required this.message, required super.timestamp});
  final String message;
}

final class AgentToolStartEvent extends AgentEvent {
  const AgentToolStartEvent({
    required this.toolId,
    required this.label,
    required this.kind,
    this.filePath,
    required super.timestamp,
  });

  final String toolId;
  final String label;
  final String kind;
  final String? filePath;
}

final class AgentToolEndEvent extends AgentEvent {
  const AgentToolEndEvent({
    required this.toolId,
    required this.state,
    required this.duration,
    this.errorDetails,
    required super.timestamp,
  });

  final String toolId;
  final ToolRunState state;
  final Duration duration;
  final String? errorDetails;
}

final class AgentTokenEvent extends AgentEvent {
  const AgentTokenEvent({required this.delta, required super.timestamp});
  final String delta;
}

final class AgentBlueprintEvent extends AgentEvent {
  const AgentBlueprintEvent({
    required this.blueprintId,
    required this.projectName,
    required this.lifecycle,
    required super.timestamp,
  });

  final String blueprintId;
  final String projectName;
  final BlueprintLifecycle lifecycle;
}

final class AgentFileWrittenEvent extends AgentEvent {
  const AgentFileWrittenEvent({
    required this.workspaceId,
    required this.relativePath,
    required this.contents,
    required super.timestamp,
  });

  final String workspaceId;
  final String relativePath;
  final String contents;
}

final class AgentErrorEvent extends AgentEvent {
  const AgentErrorEvent({
    required this.code,
    required this.message,
    required this.recoverable,
    required super.timestamp,
  });

  final String code;
  final String message;
  final bool recoverable;
}

/// Abstract gateway implemented by MockAgentRepository today and
/// SseLangGraphRepository (http://localhost:3333/api/agent/stream) in production.
abstract interface class AgentStreamGateway {
  Stream<AgentEvent> sendPrompt({
    required String sessionId,
    required String prompt,
    required List<String> contextPaths,
  });

  Future<void> cancelActiveRun(String sessionId);

  Stream<bool> watchEngineHealth();
}
`,
  },
  {
    id: 'kit-buttons',
    section: '4. Reusable Kit',
    title: 'Buttons, Chips & Status Pills',
    path: 'lib/shared/widgets/wafa_controls.dart',
    language: 'dart',
    summary: 'Theme-driven WafaButton, WafaChip, WafaStatusPill, and animated WafaToolBadge.',
    content: `import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../core/theme/wafa_theme.dart';
import '../../features/agent/domain/agent_event.dart';

enum WafaButtonVariant { primary, secondary, ghost }

class WafaButton extends StatelessWidget {
  const WafaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = WafaButtonVariant.primary,
    this.tooltip,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final WafaButtonVariant variant;
  final String? tooltip;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.wafaColors;
    final m = context.wafaMetrics;
    final t = context.wafaType;

    final Color bg;
    final Color fg;
    final Color border;

    switch (variant) {
      case WafaButtonVariant.primary:
        bg = c.accentSky;
        fg = c.bgBase;
        border = c.accentSky;
      case WafaButtonVariant.secondary:
        bg = c.bgElevated;
        fg = c.textPrimary;
        border = c.borderStrong;
      case WafaButtonVariant.ghost:
        bg = Colors.transparent;
        fg = c.textSecondary;
        border = Colors.transparent;
    }

    final child = OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        side: BorderSide(color: border, width: 1),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? m.sp12 : m.sp16,
          vertical: compact ? m.sp8 : m.sp12,
        ),
        minimumSize: Size(0, compact ? 30 : 34),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(m.radiusChip),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15),
            SizedBox(width: m.sp8),
          ],
          Text(
            label,
            style: t.small.copyWith(
              color: fg,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );

    return tooltip == null ? child : Tooltip(message: tooltip!, child: child);
  }
}

class WafaToolBadge extends StatelessWidget {
  const WafaToolBadge({
    super.key,
    required this.label,
    required this.state,
    this.durationLabel,
    this.isFileLink = false,
    this.onTap,
    this.onShowDetails,
  });

  final String label;
  final ToolRunState state;
  final String? durationLabel;
  final bool isFileLink;
  final VoidCallback? onTap;
  final VoidCallback? onShowDetails;

  @override
  Widget build(BuildContext context) {
    final c = context.wafaColors;
    final m = context.wafaMetrics;
    final t = context.wafaType;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    final (Color accent, IconData icon) = switch (state) {
      ToolRunState.queued => (c.textMuted, LucideIcons.clock),
      ToolRunState.running => (c.accentSky, LucideIcons.loader2),
      ToolRunState.done => (c.statusSuccess, LucideIcons.checkCircle2),
      ToolRunState.failed => (c.statusError, LucideIcons.alertCircle),
    };

    Widget badge = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(m.radiusChip),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        padding: EdgeInsets.symmetric(horizontal: m.sp8, vertical: m.sp4),
        decoration: BoxDecoration(
          color: c.tintFill(accent),
          borderRadius: BorderRadius.circular(m.radiusChip),
          border: Border.all(color: c.tintBorder(accent)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: accent),
            SizedBox(width: m.sp8),
            Text(
              label,
              style: t.micro.copyWith(
                color: isFileLink ? c.textPrimary : accent,
                decoration: isFileLink ? TextDecoration.underline : null,
              ),
            ),
            if (durationLabel != null) ...[
              SizedBox(width: m.sp8),
              Text(durationLabel!, style: t.micro.copyWith(color: c.textMuted)),
            ],
            if (state == ToolRunState.failed && onShowDetails != null) ...[
              SizedBox(width: m.sp8),
              GestureDetector(
                onTap: onShowDetails,
                child: Text(
                  'Details',
                  style: t.micro.copyWith(
                    color: c.statusError,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (state == ToolRunState.running && !reduceMotion) {
      badge = badge
          .animate(onPlay: (controller) => controller.repeat(reverse: true))
          .fade(begin: 1.0, end: 0.6, duration: 1200.ms);
    }

    return badge;
  }
}
`,
  },
  {
    id: 'kit-blueprint',
    section: '4. Reusable Kit',
    title: 'Blueprint Card & Smart Composer',
    path: 'lib/shared/widgets/wafa_blueprint_card.dart',
    language: 'dart',
    summary: '4-phase collapsible Blueprint Card with Approve & Build, inline Revision feedback, and Copy Plan.',
    content: `import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../core/theme/wafa_theme.dart';
import '../../features/agent/domain/agent_event.dart';
import 'wafa_controls.dart';

@immutable
class BlueprintPhaseModel {
  const BlueprintPhaseModel({
    required this.number,
    required this.title,
    required this.fileCount,
    required this.progress,
    required this.items,
  });

  final int number;
  final String title;
  final int fileCount;
  final PhaseProgress progress;
  final List<String> items;
}

class WafaBlueprintCard extends StatefulWidget {
  const WafaBlueprintCard({
    super.key,
    required this.projectName,
    required this.stackTags,
    required this.lifecycle,
    required this.phases,
    required this.onApprove,
    required this.onRequestRevision,
    required this.onCopyPlan,
  });

  final String projectName;
  final List<String> stackTags;
  final BlueprintLifecycle lifecycle;
  final List<BlueprintPhaseModel> phases;
  final VoidCallback onApprove;
  final ValueChanged<String> onRequestRevision;
  final VoidCallback onCopyPlan;

  @override
  State<WafaBlueprintCard> createState() => _WafaBlueprintCardState();
}

class _WafaBlueprintCardState extends State<WafaBlueprintCard> {
  final Set<int> _expandedPhases = {1, 2};
  final TextEditingController _revisionCtrl = TextEditingController();
  bool _showRevisionInput = false;

  @override
  void dispose() {
    _revisionCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.wafaColors;
    final m = context.wafaMetrics;
    final t = context.wafaType;

    final (String statusText, Color statusColor) = switch (widget.lifecycle) {
      BlueprintLifecycle.draft => ('Draft', c.textMuted),
      BlueprintLifecycle.awaitingApproval => ('Awaiting approval', c.accentAmber),
      BlueprintLifecycle.building => ('Building', c.accentSky),
      BlueprintLifecycle.done => ('Done', c.statusSuccess),
    };

    return Container(
      decoration: BoxDecoration(
        color: c.bgElevated,
        borderRadius: BorderRadius.circular(m.radiusComposer),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.all(m.sp16),
            child: Row(
              children: [
                Icon(LucideIcons.layers, size: 16, color: c.accentSky),
                SizedBox(width: m.sp8),
                Expanded(
                  child: Text(widget.projectName, style: t.title.copyWith(fontSize: 15)),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: m.sp8, vertical: m.sp4),
                  decoration: BoxDecoration(
                    color: c.tintFill(statusColor),
                    borderRadius: BorderRadius.circular(m.radiusChip),
                    border: Border.all(color: c.tintBorder(statusColor)),
                  ),
                  child: Text(statusText, style: t.micro.copyWith(color: statusColor)),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: c.borderSubtle),
          for (final phase in widget.phases) _buildPhaseRow(context, phase),
          if (_showRevisionInput)
            Padding(
              padding: EdgeInsets.fromLTRB(m.sp16, m.sp8, m.sp16, m.sp12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _revisionCtrl,
                      style: t.body,
                      decoration: InputDecoration(
                        hintText: 'Describe the architecture revision you want...',
                        hintStyle: t.small.copyWith(color: c.textMuted),
                        filled: true,
                        fillColor: c.bgSurface,
                        contentPadding: EdgeInsets.all(m.sp12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(m.radiusCard),
                          borderSide: BorderSide(color: c.borderStrong),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: m.sp8),
                  WafaButton(
                    label: 'Send Revision',
                    compact: true,
                    onPressed: () {
                      final note = _revisionCtrl.text.trim();
                      if (note.isNotEmpty) {
                        widget.onRequestRevision(note);
                        _revisionCtrl.clear();
                        setState(() => _showRevisionInput = false);
                      }
                    },
                  ),
                ],
              ),
            ),
          Divider(height: 1, color: c.borderSubtle),
          Padding(
            padding: EdgeInsets.all(m.sp12),
            child: Row(
              children: [
                WafaButton(
                  label: 'Approve & Build',
                  icon: LucideIcons.play,
                  tooltip: 'Approve Blueprint (Cmd+Enter)',
                  onPressed: widget.lifecycle == BlueprintLifecycle.awaitingApproval
                      ? widget.onApprove
                      : null,
                ),
                SizedBox(width: m.sp8),
                WafaButton(
                  label: 'Request Revision',
                  variant: WafaButtonVariant.secondary,
                  onPressed: () => setState(() => _showRevisionInput = !_showRevisionInput),
                ),
                const Spacer(),
                WafaButton(
                  label: 'Copy Plan',
                  icon: LucideIcons.copy,
                  variant: WafaButtonVariant.ghost,
                  onPressed: widget.onCopyPlan,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhaseRow(BuildContext context, BlueprintPhaseModel phase) {
    final c = context.wafaColors;
    final m = context.wafaMetrics;
    final t = context.wafaType;
    final expanded = _expandedPhases.contains(phase.number);

    final IconData statusIcon = switch (phase.progress) {
      PhaseProgress.pending => LucideIcons.circle,
      PhaseProgress.running => LucideIcons.loader2,
      PhaseProgress.done => LucideIcons.checkCircle2,
    };
    final Color statusColor = switch (phase.progress) {
      PhaseProgress.pending => c.textMuted,
      PhaseProgress.running => c.accentSky,
      PhaseProgress.done => c.statusSuccess,
    };

    return Column(
      children: [
        InkWell(
          onTap: () => setState(() {
            if (expanded) {
              _expandedPhases.remove(phase.number);
            } else {
              _expandedPhases.add(phase.number);
            }
          }),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: m.sp16, vertical: m.sp12),
            child: Row(
              children: [
                Icon(
                  expanded ? LucideIcons.chevronDown : LucideIcons.chevronRight,
                  size: 14,
                  color: c.textMuted,
                ),
                SizedBox(width: m.sp8),
                Icon(statusIcon, size: 15, color: statusColor),
                SizedBox(width: m.sp8),
                Expanded(
                  child: Text(
                    'Phase \${phase.number} · \${phase.title}',
                    style: t.body.copyWith(fontWeight: FontWeight.w500),
                  ),
                ),
                Text('\${phase.fileCount} files', style: t.micro),
              ],
            ),
          ),
        ),
        if (expanded)
          Padding(
            padding: EdgeInsets.fromLTRB(44, 0, m.sp16, m.sp12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final item in phase.items)
                  Padding(
                    padding: EdgeInsets.only(bottom: m.sp4),
                    child: Text('• \$item', style: t.small),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
`,
  },
  {
    id: 'macos-shell',
    section: '5. Main macOS Shell',
    title: 'WafaMacShellScreen (3-Pane + Shortcuts)',
    path: 'lib/features/shell/presentation/wafa_shell_screen.dart',
    language: 'dart',
    summary: 'Three resizable panes (280px / flex>=520px / 380px), keyboard shortcuts, and 560px slide-over inspector.',
    content: `import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:multi_split_view/multi_split_view.dart';
import 'package:window_manager/window_manager.dart';
import '../../../core/theme/wafa_theme.dart';
import '../../debug/state_preset_controller.dart';

class NewSessionIntent extends Intent { const NewSessionIntent(); }
class OpenCommandPaletteIntent extends Intent { const OpenCommandPaletteIntent(); }
class ToggleSidebarIntent extends Intent { const ToggleSidebarIntent(); }
class ToggleExplorerIntent extends Intent { const ToggleExplorerIntent(); }
class ApproveBlueprintIntent extends Intent { const ApproveBlueprintIntent(); }
class StopGenerationIntent extends Intent { const StopGenerationIntent(); }
class CopyActiveFileIntent extends Intent { const CopyActiveFileIntent(); }

class WafaMacShellScreen extends ConsumerStatefulWidget {
  const WafaMacShellScreen({super.key});

  @override
  ConsumerState<WafaMacShellScreen> createState() => _WafaMacShellScreenState();
}

class _WafaMacShellScreenState extends ConsumerState<WafaMacShellScreen> {
  late final MultiSplitViewController _splitController;
  bool _sidebarOpen = true;
  bool _explorerOpen = true;
  bool _slideOverInspectorOpen = false;

  @override
  void initState() {
    super.initState();
    _splitController = MultiSplitViewController(
      areas: [
        Area(id: 'sidebar', size: 280, min: 220, max: 360),
        Area(id: 'canvas', flex: 1, min: 520),
        Area(id: 'explorer', size: 380, min: 320, max: 560),
      ],
    );
  }

  @override
  void dispose() {
    _splitController.dispose();
    super.dispose();
  }

  void _rebuildAreas() {
    _splitController.areas = [
      if (_sidebarOpen) Area(id: 'sidebar', size: 280, min: 220, max: 360),
      Area(id: 'canvas', flex: 1, min: 520),
      if (_explorerOpen) Area(id: 'explorer', size: 380, min: 320, max: 560),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final c = context.wafaColors;
    final preset = ref.watch(statePresetProvider);

    return Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.keyN, meta: true): NewSessionIntent(),
        SingleActivator(LogicalKeyboardKey.keyK, meta: true): OpenCommandPaletteIntent(),
        SingleActivator(LogicalKeyboardKey.keyB, meta: true): ToggleSidebarIntent(),
        SingleActivator(LogicalKeyboardKey.backslash, meta: true): ToggleExplorerIntent(),
        SingleActivator(LogicalKeyboardKey.enter, meta: true): ApproveBlueprintIntent(),
        SingleActivator(LogicalKeyboardKey.escape): StopGenerationIntent(),
        SingleActivator(LogicalKeyboardKey.keyC, meta: true, shift: true): CopyActiveFileIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          ToggleSidebarIntent: CallbackAction<ToggleSidebarIntent>(
            onInvoke: (_) => setState(() {
              _sidebarOpen = !_sidebarOpen;
              _rebuildAreas();
            }),
          ),
          ToggleExplorerIntent: CallbackAction<ToggleExplorerIntent>(
            onInvoke: (_) => setState(() {
              _explorerOpen = !_explorerOpen;
              _rebuildAreas();
            }),
          ),
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: c.bgBase,
            body: Stack(
              children: [
                Column(
                  children: [
                    _buildTitleBar(context, preset),
                    Divider(height: 1, color: c.borderSubtle),
                    Expanded(
                      child: MultiSplitViewTheme(
                        data: MultiSplitViewThemeData(
                          dividerThickness: 1,
                          dividerPainter: DividerPainters.background(
                            color: c.borderSubtle,
                            highlightedColor: c.accentSky,
                          ),
                        ),
                        child: MultiSplitView(
                          controller: _splitController,
                          builder: (context, area) {
                            return switch (area.id) {
                              'sidebar' => Container(color: c.bgSurface),
                              'explorer' => Container(color: c.bgSurface),
                              _ => Container(color: c.bgBase),
                            };
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                if (_slideOverInspectorOpen)
                  Positioned(
                    top: 48,
                    right: 0,
                    bottom: 0,
                    width: 560,
                    child: Container(
                      decoration: BoxDecoration(
                        color: c.bgSurface,
                        border: Border(left: BorderSide(color: c.borderStrong)),
                        boxShadow: context.wafaMetrics.overlayShadow,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTitleBar(BuildContext context, WafaDebugPreset preset) {
    final c = context.wafaColors;
    final t = context.wafaType;
    final offline = preset == WafaDebugPreset.engineOffline;

    return DragToMoveArea(
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        color: c.bgBase,
        child: Row(
          children: [
            // Reserve 70px for native macOS traffic lights when titleBarStyle == hidden
            const SizedBox(width: 68),
            IconButton(
              tooltip: 'Toggle Sidebar (Cmd+B)',
              icon: Icon(LucideIcons.panelLeft, size: 16, color: c.textSecondary),
              onPressed: () => setState(() {
                _sidebarOpen = !_sidebarOpen;
                _rebuildAreas();
              }),
            ),
            const SizedBox(width: 8),
            Text('Wafa Architect AI', style: t.title.copyWith(fontSize: 14)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: c.tintFill(offline ? c.statusError : c.statusSuccess),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: c.tintBorder(offline ? c.statusError : c.statusSuccess),
                ),
              ),
              child: Text(
                offline ? 'Engine offline' : 'Connected to Local Engine • localhost:3333',
                style: t.micro.copyWith(
                  color: offline ? c.statusError : c.statusSuccess,
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Toggle Explorer (Cmd+\\\\)',
              icon: Icon(LucideIcons.panelRight, size: 16, color: c.textSecondary),
              onPressed: () => setState(() {
                _explorerOpen = !_explorerOpen;
                _rebuildAreas();
              }),
            ),
          ],
        ),
      ),
    );
  }
}
`,
  },
  {
    id: 'debug-states',
    section: '6. State Switcher',
    title: 'StatePresetController (All 11 States)',
    path: 'lib/features/debug/state_preset_controller.dart',
    language: 'dart',
    summary: 'Riverpod state controller switching all 11 visual & edge states cleanly.',
    content: `import 'package:flutter_riverpod/flutter_riverpod.dart';

enum WafaDebugPreset {
  idle('Idle · Active Workspace'),
  streaming('Streaming Response'),
  toolRunning('Tool Running (RAG + Write)'),
  blueprintApproval('Blueprint Awaiting Approval'),
  building('Build In Progress'),
  toolError('Tool Error + Retry'),
  engineOffline('Engine Offline'),
  emptySessions('Empty Session List'),
  noWorkspaces('No Workspaces Yet'),
  longCode('Long Code File Inspector'),
  loadingSkeletons('Loading Skeletons');

  const WafaDebugPreset(this.label);
  final String label;
}

class StatePresetNotifier extends Notifier<WafaDebugPreset> {
  @override
  WafaDebugPreset build() => WafaDebugPreset.idle;

  void select(WafaDebugPreset preset) {
    state = preset;
  }
}

final statePresetProvider =
    NotifierProvider<StatePresetNotifier, WafaDebugPreset>(
  StatePresetNotifier.new,
);
`,
  },
  {
    id: 'main-dart',
    section: '5. Main macOS Shell',
    title: 'main.dart (macOS Window Setup)',
    path: 'lib/main.dart',
    language: 'dart',
    summary: 'Initializes window_manager with 1200x800 minimum size and hidden native title bar.',
    content: `import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:macos_window_utils/macos_window_utils.dart';
import 'package:window_manager/window_manager.dart';
import 'core/theme/wafa_theme.dart';
import 'features/shell/presentation/wafa_shell_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();
  await WindowManipulator.initialize();

  const windowOptions = WindowOptions(
    size: Size(1440, 900),
    minimumSize: Size(1200, 800),
    center: true,
    backgroundColor: Color(0xFF121418),
    titleBarStyle: TitleBarStyle.hidden,
    windowButtonVisibility: true,
  );

  await windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
  });

  runApp(const ProviderScope(child: WafaArchitectApp()));
}

class WafaArchitectApp extends StatelessWidget {
  const WafaArchitectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wafa Architect AI',
      debugShowCheckedModeBanner: false,
      theme: buildWafaTheme(),
      home: const WafaMacShellScreen(),
    );
  }
}
`,
  },
];
