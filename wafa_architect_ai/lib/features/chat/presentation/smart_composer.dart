import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../engine/domain/agent_role.dart';
import '../../engine/domain/provider_grouping.dart';
import '../domain/composer_models.dart';
import 'composer_attach_menu.dart';

class QuickActionPrompt {
  const QuickActionPrompt({required this.label, required this.prompt});

  final String label;
  final String prompt;
}

const List<QuickActionPrompt> kQuickActionPrompts = [
  QuickActionPrompt(
    label: 'List Workspaces',
    prompt: 'List all active workspaces under ~/workspaces and summarize their stack health.',
  ),
  QuickActionPrompt(
    label: 'Scaffold Flutter App',
    prompt: 'Propose a 4-phase Blueprint for a new macOS Flutter Material 3 feature module with Riverpod.',
  ),
  QuickActionPrompt(
    label: 'Search Latest Docs',
    prompt: 'Search pub.dev for the latest multi_split_view and macos_window_utils desktop patterns.',
  ),
  QuickActionPrompt(
    label: 'Review My Code',
    prompt: 'Review lib/core/theme/wafa_theme.dart and lib/features/shell/presentation/wafa_shell_screen.dart for WCAG AA contrast and null-safety edge cases.',
  ),
];

/// Kilo-style floating composer: mode-from-slash, provider-rail model
/// picker trigger, approval badge, single-draft queue while streaming,
/// and a `Local · branch ↑↓$` footer strip. Engine/model wiring arrives
/// as optional props so this widget stays presentational + testable.
class SmartComposer extends StatefulWidget {
  const SmartComposer({
    super.key,
    required this.isStreaming,
    required this.engineConnected,
    required this.endpoint,
    required this.activeWorkspaceName,
    required this.attachableFilePaths,
    required this.onSendPrompt,
    required this.onStopGeneration,
    required this.onRetryEngine,
    this.fastMode = false,
    this.onToggleFastMode,
    // Kilo additions (all optional; feature absent when null/empty).
    this.commands = kBundledSlashCommands,
    this.routerModels = const [],
    this.activeModelId,
    this.favoriteModelIds = const {},
    this.onSelectModel,
    this.onToggleFavorite,
    this.supervisorEffort,
    this.onSelectEffort,
    this.pendingApprovalCount = 0,
    this.onPendingApprovalTap,
    this.footerBranch,
    this.sessionInputTokens = 0,
    this.sessionOutputTokens = 0,
    this.sessionCostUsd = 0,
  });

  final bool isStreaming;
  final bool engineConnected;
  final String endpoint;
  final String? activeWorkspaceName;
  final List<String> attachableFilePaths;
  final void Function(String prompt, List<String> mentions, bool fastMode)
  onSendPrompt;
  final VoidCallback onStopGeneration;
  final VoidCallback onRetryEngine;
  final bool fastMode;
  final VoidCallback? onToggleFastMode;

  final List<SlashCommandItem> commands;
  final List<RouterModel> routerModels;
  final String? activeModelId;
  final Set<String> favoriteModelIds;
  final ValueChanged<String?>? onSelectModel;
  final ValueChanged<String>? onToggleFavorite;
  final ReasoningEffort? supervisorEffort;
  final ValueChanged<ReasoningEffort>? onSelectEffort;
  final int pendingApprovalCount;
  final VoidCallback? onPendingApprovalTap;
  final String? footerBranch;
  final int sessionInputTokens;
  final int sessionOutputTokens;
  final double sessionCostUsd;

  @override
  State<SmartComposer> createState() => _SmartComposerState();
}

class _SmartComposerState extends State<SmartComposer> {
  final TextEditingController _inputController = TextEditingController();
  late final FocusNode _inputFocusNode;
  final OverlayPortalController _attachPortal = OverlayPortalController();
  final LayerLink _attachLink = LayerLink();
  final OverlayPortalController _modelPortal = OverlayPortalController();
  final LayerLink _modelLink = LayerLink();
  // Slash/@ palettes live in an overlay anchored to the whole composer
  // column. Rendering them as Positioned children of the input Stack
  // (Clip.none) let them PAINT above the timeline but sit OUTSIDE the
  // hit-test bounds: wheel events scrolled the page behind and clicks
  // hit the empty-state cards (which send prompts) instead of rows.
  final OverlayPortalController _palettePortal = OverlayPortalController();
  final LayerLink _composerLink = LayerLink();
  double _composerWidth = 0;
  bool _paletteShown = false;
  final GlobalKey _composerKey = GlobalKey();

  /// True while keyboard navigation drives the palette scroll
  /// programmatically — scroll listeners must not fight it.
  bool _paletteAutoScrolling = false;

  /// Shows/hides the palette overlay to match [_slashOpen]/[_mentionOpen].
  /// Called from post-frame callbacks so it is safe during build.
  void _syncPalettePortal() {
    final want = _slashOpen || _mentionOpen;
    if (want == _paletteShown) return;
    _paletteShown = want;
    if (want) {
      _palettePortal.show();
    } else {
      _palettePortal.hide();
    }
  }

  /// Measures the composer column so overlay palettes span its width.
  void _measureComposerWidth() {
    final ctx = _composerKey.currentContext;
    if (ctx == null) return;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final w = box.size.width;
    if (w > 0 && (w - _composerWidth).abs() > 0.5) {
      _composerWidth = w;
    }
  }

  final ScrollController _slashScroll = ScrollController();
  final ScrollController _mentionScroll = ScrollController();
  final List<String> _attachedContext = [];
  bool _focused = false;

  /// Single-draft queue slot (Kilo "Queue"): parked while streaming.
  QueuedComposerPrompt? _queued;

  /// True while the last stream end was user-stopped (Esc/Stop) — the
  /// parked draft must NOT auto-send in that case.
  bool _suppressNextDrain = false;

  ComposerMode _selectedMode = ComposerMode.code;

  /// Active slash command shown as an inline chip before the field
  /// (selected from the `/` palette). The field itself holds ONLY the
  /// typed prompt; the command is prepended at send/queue time so the
  /// sent payload stays plain text (`/cmd typed…`).
  SlashCommandItem? _activeCommand;

  // Slash palette state.
  bool _slashOpen = false;
  int _slashIndex = 0;

  // @ mention palette state (cursor-anchored token after '@').
  bool _mentionOpen = false;
  int _mentionIndex = 0;
  String _mentionQuery = '';
  int _mentionStart = 0;

  @override
  void initState() {
    super.initState();
    _inputFocusNode = FocusNode(onKeyEvent: _handleComposerKey);
    _inputFocusNode.addListener(() {
      if (mounted) setState(() => _focused = _inputFocusNode.hasFocus);
    });
    _inputController.addListener(_onInputChanged);
    // Wheel-scroll sync: when the user scrolls a palette with the
    // wheel/trackpad, move the highlight to the row at the top of the
    // viewport so Enter selects what is actually visible.
    _slashScroll.addListener(() {
      if (!_slashScroll.hasClients || !_slashOpen || _paletteAutoScrolling) {
        return;
      }
      final matches = _slashMatches;
      final i = (_slashScroll.offset / _slashRowHeight).round().clamp(
        0,
        matches.isEmpty ? 0 : matches.length - 1,
      );
      if (i != _slashIndex) setState(() => _slashIndex = i);
    });
    _mentionScroll.addListener(() {
      if (!_mentionScroll.hasClients ||
          !_mentionOpen ||
          _paletteAutoScrolling) {
        return;
      }
      final matches = _mentionMatches;
      final i = (_mentionScroll.offset / _mentionRowHeight).round().clamp(
        0,
        matches.isEmpty ? 0 : matches.length - 1,
      );
      if (i != _mentionIndex) setState(() => _mentionIndex = i);
    });
  }

  @override
  void didUpdateWidget(covariant SmartComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Stream finished and a draft is parked → drain it exactly once,
    // unless the user stopped generation (Esc/Stop suppresses drain).
    if (oldWidget.isStreaming && !widget.isStreaming && _queued != null) {
      final queued = _queued!;
      final suppress = _suppressNextDrain;
      _queued = null;
      _suppressNextDrain = false;
      if (!suppress) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          widget.onSendPrompt(
            queued.prompt,
            queued.mentions,
            _effectiveFastMode,
          );
        });
      }
    }
  }

  @override
  void dispose() {
    _inputController.removeListener(_onInputChanged);
    _inputController.dispose();
    _inputFocusNode.dispose();
    _slashScroll.dispose();
    _mentionScroll.dispose();
    super.dispose();
  }

  bool get _effectiveFastMode => widget.fastMode || _selectedMode.isFast;

  String get _currentText => _inputController.text;

  void _onInputChanged() {
    // Slash palette opens when the text is exactly "/" or "/<token>"
    // at the start (single-line composer: whole-field match).
    final text = _currentText;
    final open =
        text.startsWith('/') && !text.contains('\n') && !text.contains(' ');
    if (open != _slashOpen) {
      setState(() {
        _slashOpen = open;
        _slashIndex = 0;
      });
    } else if (open) {
      setState(() => _slashIndex = 0);
    }
    // @ mention palette: token immediately before the cursor.
    _updateMentionState();
    // Mode reflection: unknown prefixes fall back to Code.
    final derived = _modeFromText(text);
    if (derived != _selectedMode) {
      setState(() => _selectedMode = derived);
    }
  }

  /// Detects an open `@query` token ending at the cursor (query has no
  /// spaces). Updates [_mentionOpen]/[_mentionQuery]/[_mentionStart].
  void _updateMentionState() {
    final text = _inputController.text;
    final cursor = _inputController.selection.extentOffset;
    var start = cursor;
    while (start > 0) {
      final ch = text[start - 1];
      if (ch == '@') {
        final query = text.substring(start, cursor);
        if (!query.contains(' ') && !query.contains('\n')) {
          if (!_mentionOpen ||
              _mentionQuery != query ||
              _mentionStart != start - 1) {
            setState(() {
              _mentionOpen = true;
              _mentionQuery = query;
              _mentionStart = start - 1;
              _mentionIndex = 0;
              _slashOpen = false;
            });
          }
          return;
        }
        break;
      }
      if (ch == ' ' || ch == '\n') break;
      start--;
    }
    if (_mentionOpen) {
      setState(() => _mentionOpen = false);
    }
  }

  List<String> get _mentionMatches {
    final q = _mentionQuery.toLowerCase().trim();
    if (q.isEmpty) return widget.attachableFilePaths;
    return [
      for (final p in widget.attachableFilePaths)
        if (p.toLowerCase().contains(q)) p,
    ];
  }

  /// Attaches [path] as a context chip, strips the typed `@query` token,
  /// and keeps the cursor in the field for further typing/mentions.
  void _applyMention(String path) {
    final text = _inputController.text;
    final cursor = _inputController.selection.extentOffset;
    final stripped =
        '${text.substring(0, _mentionStart)}${text.substring(cursor)}';
    _paletteShown = false;
    _palettePortal.hide();
    setState(() {
      if (!_attachedContext.contains(path)) _attachedContext.add(path);
      _mentionOpen = false;
      _mentionQuery = '';
    });
    _inputController.value = TextEditingValue(
      text: stripped,
      selection: TextSelection.collapsed(offset: _mentionStart),
    );
    _inputFocusNode.requestFocus();
  }

  void _scrollMentionToIndex(int index) {
    if (!_mentionScroll.hasClients) return;
    final offset = index * _mentionRowHeight;
    final viewport = _mentionScroll.position.viewportDimension;
    final current = _mentionScroll.offset;
    _paletteAutoScrolling = true;
    if (offset < current) {
      _mentionScroll.jumpTo(offset);
    } else if (offset + _mentionRowHeight > current + viewport) {
      _mentionScroll.jumpTo(offset + _mentionRowHeight - viewport);
    }
    _paletteAutoScrolling = false;
  }

  static const double _mentionRowHeight = 40;

  ComposerMode _modeFromText(String text) {
    final lower = text.toLowerCase().trimLeft();
    if (lower.startsWith('/fast') || lower.startsWith('/ask')) {
      return ComposerMode.ask;
    }
    if (lower.startsWith('/plan')) return ComposerMode.plan;
    if (lower.startsWith('/debug')) return ComposerMode.debug;
    return ComposerMode.code;
  }

  List<SlashCommandItem> get _slashMatches {
    final query = _currentText.trim().toLowerCase();
    if (query.isEmpty || query == '/') return widget.commands;
    return [
      for (final c in widget.commands)
        if (c.command.toLowerCase().contains(query) ||
            c.label.toLowerCase().contains(query.substring(1)) ||
            c.role.toLowerCase().contains(query.substring(1)))
          c,
    ];
  }

  void _applySlashCommand(SlashCommandItem item) {
    // Select = activate the command chip and keep typing. NEVER send:
    // the user reviews/edits, mentions files, then presses Enter again.
    // The field keeps only the typed prompt (command-only, no label).
    final typed = _inputController.text.trimLeft();
    final rest = typed.startsWith('/') ? '' : typed;
    _paletteShown = false;
    _palettePortal.hide();
    setState(() {
      _activeCommand = item;
      _selectedMode = item.mode;
      _slashOpen = false;
      _inputController.text = rest;
      _inputController.selection = TextSelection.collapsed(offset: rest.length);
    });
    _inputFocusNode.requestFocus();
  }

  void _setMode(ComposerMode mode) {
    setState(() => _selectedMode = mode);
    // Rewrite any existing slash prefix so the sent payload agrees
    // with the reflected mode (single source of truth).
    final text = _currentText;
    final stripped = text.replaceFirst(
      RegExp(
        r'^/(fast|ask|plan|debug|analysis|architect|implement|qa|docs|devops|sdlc|queue)\b\s*',
        caseSensitive: false,
      ),
      '',
    );
    // An active command chip owns the prefix now — the field must stay
    // command-free, otherwise the chip + text would double the command.
    if (_activeCommand != null) {
      _inputController.text = stripped;
    } else {
      _inputController.text = '${mode.commandPrefix}$stripped';
    }
    _inputController.selection = TextSelection.collapsed(
      offset: _inputController.text.length,
    );
    _inputFocusNode.requestFocus();
  }

  KeyEventResult _handleComposerKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent) {
      // While ANY palette is open, Enter (incl. Cmd+Enter) must SELECT
      // the highlighted suggestion — never send, never approve. The
      // composer keeps focus; a second Enter (palettes closed) sends.
      final isEnter =
          event.logicalKey == LogicalKeyboardKey.enter ||
          event.logicalKey == LogicalKeyboardKey.numpadEnter;
      if (isEnter && (_mentionOpen || _slashOpen)) {
        if (_mentionOpen) {
          final matches = _mentionMatches;
          if (matches.isNotEmpty) {
            _applyMention(matches[_mentionIndex.clamp(0, matches.length - 1)]);
          } else {
            setState(() => _mentionOpen = false);
          }
        } else {
          final matches = _slashMatches;
          if (matches.isNotEmpty) {
            _applySlashCommand(
              matches[_slashIndex.clamp(0, matches.length - 1)],
            );
          } else {
            setState(() => _slashOpen = false);
          }
        }
        return KeyEventResult.handled;
      }
      // @ mention palette navigation takes precedence while open.
      if (_mentionOpen) {
        final matches = _mentionMatches;
        if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
          if (matches.isNotEmpty) {
            setState(
              () => _mentionIndex = (_mentionIndex + 1) % matches.length,
            );
            _scrollMentionToIndex(_mentionIndex);
          }
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
          if (matches.isNotEmpty) {
            setState(
              () => _mentionIndex =
                  (_mentionIndex - 1 + matches.length) % matches.length,
            );
            _scrollMentionToIndex(_mentionIndex);
          }
          return KeyEventResult.handled;
        }
        // (Enter handled above — it selects, never sends.)
        if (event.logicalKey == LogicalKeyboardKey.escape) {
          setState(() => _mentionOpen = false);
          return KeyEventResult.handled;
        }
      }
      // Slash palette navigation takes precedence while open.
      if (_slashOpen) {
        final matches = _slashMatches;
        if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
          if (matches.isNotEmpty) {
            setState(() => _slashIndex = (_slashIndex + 1) % matches.length);
            _scrollSlashToIndex(_slashIndex);
          }
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
          if (matches.isNotEmpty) {
            setState(
              () => _slashIndex =
                  (_slashIndex - 1 + matches.length) % matches.length,
            );
            _scrollSlashToIndex(_slashIndex);
          }
          return KeyEventResult.handled;
        }
        // (Enter handled above — it selects, never sends.)
        if (event.logicalKey == LogicalKeyboardKey.escape) {
          setState(() => _slashOpen = false);
          return KeyEventResult.handled;
        }
      }
      if (event.logicalKey == LogicalKeyboardKey.enter ||
          event.logicalKey == LogicalKeyboardKey.numpadEnter) {
        final isShift = HardwareKeyboard.instance.isShiftPressed;
        // Cmd+Enter is the global "Approve blueprint" shortcut: let it
        // bubble to the shell Shortcuts instead of sending the prompt.
        final isMeta = HardwareKeyboard.instance.isMetaPressed;
        if (!isShift && !isMeta) {
          _sendOrQueue();
          return KeyEventResult.handled;
        }
      }
    }
    return KeyEventResult.ignored;
  }

  /// Sends now, or parks into the single-draft queue while streaming.
  void _sendOrQueue() {
    var cleaned = _inputController.text.trim();
    // An active command chip prepends its command (command-only,
    // no label) so the wire payload stays plain text.
    final chipCommand = _activeCommand?.command;
    // Typed text wins: if the user already typed the command as text,
    // don't double it ("chip + typed /debug …" → single prefix).
    final typedAlreadyPrefixed =
        chipCommand != null &&
        cleaned.toLowerCase().startsWith(chipCommand.toLowerCase());
    final hasChipText = chipCommand != null && cleaned.isNotEmpty;
    if (hasChipText && !typedAlreadyPrefixed) {
      cleaned = '$chipCommand $cleaned';
    }
    if (cleaned.isEmpty || !widget.engineConnected) return;

    // `/fast` or `/ask` prefix enables the instant direct streaming path.
    final lower = cleaned.toLowerCase();
    final isFastPrefix = lower.startsWith('/fast') || lower.startsWith('/ask');
    if (isFastPrefix) {
      final spaceIdx = cleaned.indexOf(' ');
      if (spaceIdx == -1) {
        if (!widget.fastMode) widget.onToggleFastMode?.call();
        _inputController.clear();
        setState(() {
          _attachedContext.clear();
          _activeCommand = null;
        });
        return;
      }
      cleaned = cleaned.substring(spaceIdx + 1).trim();
      if (cleaned.isEmpty) {
        if (!widget.fastMode) widget.onToggleFastMode?.call();
        _inputController.clear();
        setState(() => _activeCommand = null);
        return;
      }
    }

    final mentions = List<String>.unmodifiable(_attachedContext);
    if (widget.isStreaming) {
      setState(() {
        _queued = QueuedComposerPrompt(prompt: cleaned, mentions: mentions);
        _activeCommand = null;
      });
      _inputController.clear();
      setState(_attachedContext.clear);
      return;
    }

    widget.onSendPrompt(cleaned, mentions, _effectiveFastMode || isFastPrefix);
    _inputController.clear();
    setState(() {
      _attachedContext.clear();
      _activeCommand = null;
    });
  }

  void _toggleAttachment(String item) {
    setState(() {
      if (_attachedContext.contains(item)) {
        _attachedContext.remove(item);
      } else {
        _attachedContext.add(item);
      }
    });
  }

  /// Removes the active command chip (the typed prompt is kept).
  void _removeCommandChip() {
    setState(() {
      _activeCommand = null;
      _selectedMode = ComposerMode.code;
    });
    _inputFocusNode.requestFocus();
  }

  /// Per-command accent for the inline command chip + palette rows.
  Color _commandAccent(BuildContext context, String command) {
    final colors = context.wafaColors;
    return switch (command.toLowerCase()) {
      '/plan' => colors.accentAmber,
      '/debug' => colors.statusError,
      '/fast' || '/ask' || '/docs' => colors.accentSky,
      '/qa' || '/sdlc' => colors.statusSuccess,
      _ => colors.textSecondary,
    };
  }

  /// The editable prompt field. Holds ONLY the typed text (the active
  /// command is an inline chip before it) so slash parsing, `@`
  /// mentions, and mode reflection stay single-source.
  Widget _buildTextField(BuildContext context) {
    final colors = context.wafaColors;
    final typo = context.wafaType;
    return TextField(
      key: const Key('smart-composer-field'),
      controller: _inputController,
      focusNode: _inputFocusNode,
      enabled: widget.engineConnected,
      minLines: 1,
      maxLines: 8,
      keyboardType: TextInputType.multiline,
      style: typo.body,
      decoration: InputDecoration(
        isDense: true,
        border: InputBorder.none,
        contentPadding: EdgeInsets.zero,
        hintText: widget.engineConnected
            ? 'Ask Wafa to design, inspect, or edit your workspace...'
            : 'Reconnect to ${widget.endpoint} to resume...',
        hintStyle: typo.body.copyWith(color: colors.textMuted),
      ),
    );
  }

  void _stop() {
    _suppressNextDrain = true;
    setState(() => _queued = null);
    widget.onStopGeneration();
  }

  String _formatTokens(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }

  String get _modelTriggerLabel {
    final id = widget.activeModelId;
    if (id == null || id.isEmpty) return 'Auto';
    for (final m in widget.routerModels) {
      if (m.id == id) {
        final effort = widget.supervisorEffort;
        final effortSuffix = effort == null ? '' : ' ${effort.label}';
        // "Provider: Label" short form like Kilo ("OP Meta: Muse Ember 1.1 High").
        final provider = providerNameFor(m);
        return '$provider: ${m.displayLabel}$effortSuffix';
      }
    }
    return id;
  }

  @override
  Widget build(BuildContext context) {
    final metrics = context.wafaMetrics;

    // Sync overlay visibility + measure width after this frame's
    // layout (never mutate portals during build).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureComposerWidth();
      _syncPalettePortal();
    });

    return CompositedTransformTarget(
      link: _composerLink,
      child: OverlayPortal(
        controller: _palettePortal,
        overlayChildBuilder: (_) => Stack(
          children: [
            if (_slashOpen || _mentionOpen)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    _paletteShown = false;
                    _palettePortal.hide();
                    setState(() {
                      _slashOpen = false;
                      _mentionOpen = false;
                    });
                  },
                ),
              ),
            CompositedTransformFollower(
              link: _composerLink,
              targetAnchor: Alignment.topLeft,
              followerAnchor: Alignment.bottomLeft,
              offset: Offset(0, -metrics.sp8),
              child: Material(
                color: Colors.transparent,
                child: SizedBox(
                  width: _composerWidth > 0 ? _composerWidth : null,
                  child: _slashOpen
                      ? _buildSlashPalette(context)
                      : _mentionOpen
                      ? _buildMentionPalette(context)
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ),
        child: _buildComposerColumn(context),
      ),
    );
  }

  Widget _buildComposerColumn(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    // Record the real column width so the overlay palettes (rendered
    // full-screen) span exactly the composer, not the whole window.
    // (Measured post-frame via _composerKey — LayoutBuilder is unsafe
    // here because palette rows are measured intrinsically in overlays.)
    return Column(
      key: _composerKey,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.engineConnected) ...[
          Container(
            margin: EdgeInsets.only(bottom: metrics.sp8),
            padding: EdgeInsets.symmetric(
              horizontal: metrics.sp12 + metrics.sp4 / 2,
              vertical: metrics.sp8,
            ),
            decoration: BoxDecoration(
              color: colors.tintFill(colors.statusError),
              borderRadius: BorderRadius.circular(metrics.radiusMedium),
              border: Border.all(color: colors.tintBorder(colors.statusError)),
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.wifiOff,
                  size: metrics.iconMd,
                  color: colors.statusError,
                ),
                SizedBox(width: metrics.sp8),
                Expanded(
                  child: Text(
                    'Local LangGraph engine at ${widget.endpoint} is unreachable. Reconnect to send workspace commands.',
                    style: typo.small.copyWith(color: colors.statusError),
                  ),
                ),
                SizedBox(width: metrics.sp12),
                WafaButton(
                  variant: WafaButtonVariant.secondary,
                  compact: true,
                  label: 'Retry',
                  onPressed: widget.onRetryEngine,
                ),
              ],
            ),
          ),
        ],
        Wrap(
          spacing: metrics.sp4 + metrics.sp4 / 2,
          runSpacing: metrics.sp4 + metrics.sp4 / 2,
          children: [
            for (final qa in kQuickActionPrompts)
              WafaChip(
                label: qa.label,
                onTap: () {
                  _inputController.text = qa.prompt;
                  _inputController.selection = TextSelection.collapsed(
                    offset: _inputController.text.length,
                  );
                  _inputFocusNode.requestFocus();
                },
              ),
          ],
        ),
        SizedBox(height: metrics.sp8),
        AnimatedContainer(
          duration: metrics.motionOrZero(context, metrics.motionFast),
          decoration: BoxDecoration(
            color: colors.bgElevated,
            borderRadius: BorderRadius.circular(metrics.radiusLarge),
            border: Border.all(
              color: _focused ? colors.borderStrong : colors.borderSubtle,
              width: metrics.borderWidth,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_attachedContext.isNotEmpty)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: metrics.sp12 + metrics.sp4 / 2,
                    vertical: metrics.sp8,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: colors.borderSubtle),
                    ),
                  ),
                  child: Wrap(
                    spacing: metrics.sp4 + metrics.sp4 / 2,
                    runSpacing: metrics.sp4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Context:', style: typo.micro),
                      for (final item in _attachedContext)
                        WafaChip(
                          label: item,
                          tone: WafaChipTone.sky,
                          onRemove: () => _toggleAttachment(item),
                        ),
                    ],
                  ),
                ),
              if (_queued != null)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: metrics.sp12 + metrics.sp4 / 2,
                    vertical: metrics.sp8,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: colors.borderSubtle),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.clock,
                        size: metrics.iconSm,
                        color: colors.textMuted,
                      ),
                      SizedBox(width: metrics.sp8),
                      Expanded(
                        child: Text(
                          'Queued: ${_queued!.prompt}',
                          style: typo.micro,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      WafaChip(
                        label: 'Clear',
                        onRemove: () => setState(() => _queued = null),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  metrics.sp12 + metrics.sp4 / 2,
                  metrics.sp12,
                  metrics.sp12 + metrics.sp4 / 2,
                  metrics.sp8,
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Palettes render in the top-level overlay portal
                    // now — NOT as in-Stack children (see fields).
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_activeCommand != null) ...[
                          // Chip is vertically centered on the field's
                          // first line (the Row is CrossAxisAlignment.start
                          // so the multi-line field keeps its top). Inline
                          // in the Row — NOT a fixed top padding, which
                          // drifts off the text baseline (see _CommandChip).
                          _CommandChip(
                            item: _activeCommand!,
                            accent: _commandAccent(
                              context,
                              _activeCommand!.command,
                            ),
                            onRemove: _removeCommandChip,
                          ),
                          SizedBox(width: metrics.sp8),
                        ],
                        Expanded(child: _buildTextField(context)),
                      ],
                    ),
                    // (slash/@ palettes live in _palettePortal overlay)
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  metrics.sp8 + metrics.sp4 / 2,
                  metrics.sp4,
                  metrics.sp8 + metrics.sp4 / 2,
                  metrics.sp8 + metrics.sp4 / 2,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final showHint = constraints.maxWidth >= 620;
                    return Row(
                      children: [
                        CompositedTransformTarget(
                          link: _attachLink,
                          child: OverlayPortal(
                            controller: _attachPortal,
                            overlayChildBuilder: (_) => Stack(
                              children: [
                                Positioned.fill(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.translucent,
                                    onTap: _attachPortal.hide,
                                  ),
                                ),
                                CompositedTransformFollower(
                                  link: _attachLink,
                                  targetAnchor: Alignment.topLeft,
                                  followerAnchor: Alignment.bottomLeft,
                                  offset: Offset(0, -metrics.sp8),
                                  child: ComposerAttachMenu(
                                    activeWorkspaceName:
                                        widget.activeWorkspaceName,
                                    filePaths: widget.attachableFilePaths,
                                    attached: _attachedContext,
                                    onToggle: _toggleAttachment,
                                  ),
                                ),
                              ],
                            ),
                            child: WafaButton(
                              variant: WafaButtonVariant.icon,
                              compact: true,
                              icon: LucideIcons.plus,
                              tooltip: 'Attach workspace or file context',
                              semanticLabel: 'Attach context',
                              onPressed: _attachPortal.toggle,
                            ),
                          ),
                        ),
                        SizedBox(width: metrics.sp8),
                        _ModeMenuButton(
                          mode: _selectedMode,
                          onSelect: _setMode,
                        ),
                        SizedBox(width: metrics.sp8),
                        if (widget.onSelectModel != null)
                          CompositedTransformTarget(
                            link: _modelLink,
                            child: OverlayPortal(
                              controller: _modelPortal,
                              overlayChildBuilder: (_) => Stack(
                                children: [
                                  Positioned.fill(
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.translucent,
                                      onTap: _modelPortal.hide,
                                    ),
                                  ),
                                  CompositedTransformFollower(
                                    link: _modelLink,
                                    targetAnchor: Alignment.topLeft,
                                    followerAnchor: Alignment.bottomLeft,
                                    offset: Offset(0, -metrics.sp8),
                                    child: ModelSelectorMenu(
                                      models: widget.routerModels,
                                      activeModelId: widget.activeModelId,
                                      favoriteModelIds: widget.favoriteModelIds,
                                      onToggleFavorite:
                                          widget.onToggleFavorite ?? (_) {},
                                      onSelectModel: (id) {
                                        widget.onSelectModel!(id);
                                        _modelPortal.hide();
                                      },
                                      showProviderRail: true,
                                      effortLabel:
                                          widget.supervisorEffort?.label,
                                      effortOptions: const [
                                        'Auto',
                                        'Low',
                                        'Med',
                                        'High',
                                      ],
                                      onSelectEffort:
                                          widget.onSelectEffort != null
                                          ? (label) => widget.onSelectEffort!(
                                              reasoningEffortFromLabel(label),
                                            )
                                          : null,
                                      width: 640,
                                    ),
                                  ),
                                ],
                              ),
                              child: Semantics(
                                button: true,
                                label: 'Model: $_modelTriggerLabel',
                                child: Tooltip(
                                  message: 'Select model and effort',
                                  child: InkWell(
                                    onTap: _modelPortal.toggle,
                                    borderRadius: BorderRadius.circular(
                                      metrics.radiusSmall,
                                    ),
                                    child: Container(
                                      constraints: BoxConstraints(
                                        maxWidth: showHint
                                            ? metrics.sp32 * 9
                                            : metrics.sp32 * 5,
                                      ),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: metrics.sp8,
                                        vertical: metrics.sp4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.bgSurface,
                                        borderRadius: BorderRadius.circular(
                                          metrics.radiusSmall,
                                        ),
                                        border: Border.all(
                                          color: colors.borderSubtle,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              _modelTriggerLabel,
                                              style: typo.small.copyWith(
                                                color: colors.textPrimary,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          SizedBox(width: metrics.sp4),
                                          Icon(
                                            LucideIcons.chevronDown,
                                            size: metrics.iconSm,
                                            color: colors.textMuted,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        const Spacer(),
                        if (widget.pendingApprovalCount > 0) ...[
                          WafaChip(
                            label: 'Manual',
                            tone: WafaChipTone.amber,
                            onTap: widget.onPendingApprovalTap,
                          ),
                          SizedBox(width: metrics.sp8),
                        ],
                        if (widget.onToggleFastMode != null && showHint) ...[
                          WafaButton(
                            variant: WafaButtonVariant.ghost,
                            compact: true,
                            active: widget.fastMode,
                            icon: LucideIcons.zap,
                            label: showHint ? 'Fast Mode' : 'Fast',
                            tooltip: widget.fastMode
                                ? 'Fast Mode on — instant direct routing (/fast)'
                                : 'Enable Fast Mode for instant direct routing',
                            semanticLabel: widget.fastMode
                                ? 'Disable Fast Mode'
                                : 'Enable Fast Mode',
                            foregroundOverride: widget.fastMode
                                ? colors.accentSky
                                : null,
                            onPressed: widget.onToggleFastMode,
                          ),
                          SizedBox(width: metrics.sp8),
                        ],
                        if (showHint)
                          Flexible(
                            child: Text(
                              'Enter to send • Shift+Enter newline • ⌘Enter approve',
                              style: typo.micro,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        SizedBox(width: metrics.sp12),
                        if (widget.isStreaming) ...[
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _inputController,
                            builder: (context, value, _) {
                              final canQueue =
                                  value.text.trim().isNotEmpty &&
                                  widget.engineConnected;
                              return WafaButton(
                                variant: WafaButtonVariant.primary,
                                compact: true,
                                label: 'Queue',
                                tooltip: 'Queue prompt for next turn',
                                semanticLabel: 'Queue prompt',
                                onPressed: canQueue ? _sendOrQueue : null,
                              );
                            },
                          ),
                          SizedBox(width: metrics.sp8),
                          WafaButton(
                            variant: WafaButtonVariant.secondary,
                            compact: true,
                            icon: LucideIcons.square,
                            label: 'Stop',
                            tooltip: 'Stop generation',
                            shortcut: 'Esc',
                            foregroundOverride: colors.statusError,
                            borderColorOverride: colors.tintBorder(
                              colors.statusError,
                            ),
                            onPressed: _stop,
                          ),
                        ] else
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _inputController,
                            builder: (context, value, _) {
                              final canSend =
                                  value.text.trim().isNotEmpty &&
                                  widget.engineConnected &&
                                  !widget.isStreaming;
                              return WafaButton(
                                variant: WafaButtonVariant.primary,
                                compact: true,
                                icon: LucideIcons.arrowUp,
                                label: 'Send',
                                tooltip: 'Send message',
                                shortcut: 'Enter',
                                onPressed: canSend ? _sendOrQueue : null,
                              );
                            },
                          ),
                      ],
                    );
                  },
                ),
              ),
              // Footer strip: Local · branch | ↑in ↓out $cost
              Padding(
                padding: EdgeInsets.fromLTRB(
                  metrics.sp12 + metrics.sp4 / 2,
                  0,
                  metrics.sp12 + metrics.sp4 / 2,
                  metrics.sp8,
                ),
                child: Row(
                  children: [
                    // Left group flexes (ellipsizes) so long workspace /
                    // branch names never push the token readout off-screen
                    // at narrow canvas widths.
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.folderOpen,
                            size: metrics.iconSm,
                            color: colors.textMuted,
                          ),
                          SizedBox(width: metrics.sp4),
                          Flexible(
                            child: Text(
                              widget.activeWorkspaceName ?? 'Local',
                              style: typo.micro,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (widget.footerBranch != null &&
                              widget.footerBranch!.isNotEmpty) ...[
                            SizedBox(width: metrics.sp12),
                            Icon(
                              LucideIcons.gitBranch,
                              size: metrics.iconSm,
                              color: colors.textMuted,
                            ),
                            SizedBox(width: metrics.sp4),
                            Flexible(
                              child: Text(
                                widget.footerBranch!,
                                style: typo.micro,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    SizedBox(width: metrics.sp12),
                    const Spacer(),
                    Text(
                      '↑ ${_formatTokens(widget.sessionInputTokens)} '
                      '↓ ${_formatTokens(widget.sessionOutputTokens)} '
                      '\$${widget.sessionCostUsd.toStringAsFixed(2)}',
                      style: typo.micro.copyWith(color: colors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMentionPalette(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final matches = _mentionMatches;
    final visibleCount = matches.length < 8 ? matches.length : 8;
    // Header (~28) + list padding (sp4*2) + rows. Must exactly cover
    // header + rows or the last row clips (slash bug screenshot).
    final paletteHeight =
        visibleCount * _mentionRowHeight +
        metrics.sp4 * 2 +
        metrics.sp32 -
        metrics.sp4;

    return Material(
      color: Colors.transparent,
      child: Container(
        height: paletteHeight,
        decoration: BoxDecoration(
          color: colors.bgElevated,
          borderRadius: BorderRadius.circular(metrics.radiusMedium),
          border: Border.all(color: colors.borderStrong),
          boxShadow: metrics.overlayShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                metrics.sp12,
                metrics.sp8,
                metrics.sp12,
                metrics.sp4,
              ),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.atSign,
                    size: metrics.iconSm,
                    color: colors.accentSky,
                  ),
                  SizedBox(width: metrics.sp4),
                  Text('MENTION FILE', style: typo.sectionLabel),
                  const Spacer(),
                  Text(
                    matches.isEmpty
                        ? '0 files'
                        : '${_mentionIndex + 1} of ${matches.length} • ↑↓ Enter',
                    style: typo.micro.copyWith(color: colors.textMuted),
                  ),
                ],
              ),
            ),
            Expanded(
              child: matches.isEmpty
                  ? Padding(
                      padding: EdgeInsets.all(metrics.sp12),
                      child: Text(
                        _mentionQuery.isEmpty
                            ? 'No files in this workspace yet.'
                            : 'No files match "@$_mentionQuery".',
                        style: typo.micro,
                      ),
                    )
                  : Scrollbar(
                      controller: _mentionScroll,
                      thumbVisibility: true,
                      child: ListView.builder(
                        controller: _mentionScroll,
                        padding: EdgeInsets.symmetric(
                          horizontal: metrics.sp4,
                          vertical: metrics.sp4,
                        ),
                        itemCount: matches.length,
                        itemExtent: _mentionRowHeight,
                        itemBuilder: (context, i) {
                          final path = matches[i];
                          final selected = i == _mentionIndex;
                          final attached = _attachedContext.contains(path);
                          final name = path.split('/').last;
                          return MouseRegion(
                            onEnter: (_) {
                              if (_mentionIndex != i) {
                                setState(() => _mentionIndex = i);
                              }
                            },
                            child: InkWell(
                              onTap: () => _applyMention(path),
                              borderRadius: BorderRadius.circular(
                                metrics.radiusSmall,
                              ),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: metrics.sp8,
                                ),
                                decoration: BoxDecoration(
                                  color: selected ? colors.bgSelected : null,
                                  borderRadius: BorderRadius.circular(
                                    metrics.radiusSmall,
                                  ),
                                  border: Border(
                                    left: BorderSide(
                                      color: selected
                                          ? colors.accentSky
                                          : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _iconForPath(path),
                                      size: metrics.iconSm,
                                      color: selected
                                          ? colors.accentSky
                                          : colors.textMuted,
                                    ),
                                    SizedBox(width: metrics.sp8),
                                    Text(
                                      name,
                                      style: typo.small.copyWith(
                                        color: selected
                                            ? colors.textPrimary
                                            : colors.textSecondary,
                                        fontWeight: selected
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    SizedBox(width: metrics.sp8),
                                    Expanded(
                                      child: Text(
                                        path,
                                        style: typo.micro,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (attached)
                                      Icon(
                                        LucideIcons.check,
                                        size: metrics.iconSm,
                                        color: colors.accentSky,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconForPath(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.md')) return LucideIcons.bookOpenText;
    if (lower.endsWith('.ts') || lower.endsWith('.js')) {
      return LucideIcons.fileJson;
    }
    if (lower.endsWith('.dart')) return LucideIcons.fileCode;
    if (lower.endsWith('.yaml') || lower.endsWith('.yml')) {
      return LucideIcons.settings2;
    }
    if (lower.endsWith('.json')) return LucideIcons.braces;
    if (lower.endsWith('.lock') || lower.contains('.git')) {
      return LucideIcons.fileCode;
    }
    return LucideIcons.file;
  }

  /// Keeps `[index]` visible after keyboard navigation (row height is
  /// fixed via [_slashRowHeight], so offsets are deterministic).
  void _scrollSlashToIndex(int index) {
    if (!_slashScroll.hasClients) return;
    final offset = index * _slashRowHeight;
    final viewport = _slashScroll.position.viewportDimension;
    final current = _slashScroll.offset;
    _paletteAutoScrolling = true;
    if (offset < current) {
      _slashScroll.jumpTo(offset);
    } else if (offset + _slashRowHeight > current + viewport) {
      _slashScroll.jumpTo(offset + _slashRowHeight - viewport);
    }
    _paletteAutoScrolling = false;
  }

  static const double _slashRowHeight = 52;

  Widget _buildSlashPalette(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final matches = _slashMatches;
    // Fixed row height + capped viewport: 6 rows visible at a time,
    // remaining rows reachable by wheel/trackpad/keyboard (with
    // auto-scroll below) and a visible scrollbar affordance.
    // Height = header (~28) + list padding (sp4*2) + 6 rows — the old
    // formula omitted the header, clipping the 6th row (screenshot).
    final visibleCount = matches.length < 6 ? matches.length : 6;
    final paletteHeight =
        visibleCount * _slashRowHeight +
        metrics.sp4 * 2 +
        metrics.sp32 -
        metrics.sp4;

    return Material(
      color: Colors.transparent,
      child: Container(
        height: paletteHeight,
        decoration: BoxDecoration(
          color: colors.bgElevated,
          borderRadius: BorderRadius.circular(metrics.radiusMedium),
          border: Border.all(color: colors.borderStrong),
          boxShadow: metrics.overlayShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                metrics.sp12,
                metrics.sp8,
                metrics.sp12,
                metrics.sp4,
              ),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.terminal,
                    size: metrics.iconSm,
                    color: colors.accentSky,
                  ),
                  SizedBox(width: metrics.sp4),
                  Text('SLASH COMMANDS', style: typo.sectionLabel),
                  const Spacer(),
                  Text(
                    '${_slashIndex + 1} of ${matches.length} • ↑↓ Enter',
                    style: typo.micro.copyWith(color: colors.textMuted),
                  ),
                ],
              ),
            ),
            Expanded(
              child: matches.isEmpty
                  ? Padding(
                      padding: EdgeInsets.all(metrics.sp12),
                      child: Text('No commands match', style: typo.micro),
                    )
                  : Scrollbar(
                      controller: _slashScroll,
                      thumbVisibility: true,
                      child: ListView.builder(
                        controller: _slashScroll,
                        padding: EdgeInsets.symmetric(
                          horizontal: metrics.sp4,
                          vertical: metrics.sp4,
                        ),
                        itemCount: matches.length,
                        itemExtent: _slashRowHeight,
                        itemBuilder: (context, i) {
                          final item = matches[i];
                          final selected = i == _slashIndex;
                          return MouseRegion(
                            onEnter: (_) {
                              if (_slashIndex != i) {
                                setState(() => _slashIndex = i);
                              }
                            },
                            child: InkWell(
                              onTap: () => _applySlashCommand(item),
                              borderRadius: BorderRadius.circular(
                                metrics.radiusSmall,
                              ),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: metrics.sp8,
                                ),
                                decoration: BoxDecoration(
                                  color: selected ? colors.bgSelected : null,
                                  borderRadius: BorderRadius.circular(
                                    metrics.radiusSmall,
                                  ),
                                  border: Border(
                                    left: BorderSide(
                                      color: selected
                                          ? colors.accentSky
                                          : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: metrics.sp32 * 3 + metrics.sp12,
                                      child: Text(
                                        item.command,
                                        style: typo.small.copyWith(
                                          color: colors.accentSky,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.label,
                                            style: typo.small.copyWith(
                                              color: selected
                                                  ? colors.textPrimary
                                                  : colors.textSecondary,
                                              fontWeight: selected
                                                  ? FontWeight.w600
                                                  : FontWeight.w400,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            item.description,
                                            style: typo.micro,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(width: metrics.sp8),
                                    WafaChip(label: item.preferredTier),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Inline removable chip for the active slash command, rendered at the
/// start of the input row. Shows ONLY the command (e.g. `/debug`), in a
/// per-command accent with a terminal icon + remove affordance; the
/// field to its right holds the typed prompt.
class _CommandChip extends StatelessWidget {
  const _CommandChip({
    required this.item,
    required this.accent,
    required this.onRemove,
  });

  final SlashCommandItem item;
  final Color accent;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    // Fixed height = field's first line (body 14 @ 1.6 = 22.4) rounded
    // up to a whole px, so the chip centers on the text line instead of
    // hanging below it (the old padding-based chip was 29.4px and sat
    // ~7px low). Icons/text are centered within this height.
    const chipHeight = 23.0;

    return Tooltip(
      message: '${item.command}  ${item.label} — ${item.description}',
      child: Semantics(
        button: true,
        label: 'Command ${item.command}, ${item.label}. Remove command',
        child: Container(
          height: chipHeight,
          padding: EdgeInsets.symmetric(horizontal: metrics.sp8),
          decoration: BoxDecoration(
            color: colors.tintFill(accent),
            borderRadius: BorderRadius.circular(metrics.radiusSmall),
            border: Border.all(color: colors.tintBorder(accent)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(LucideIcons.terminal, size: metrics.iconSm, color: accent),
              SizedBox(width: metrics.sp4),
              Text(
                item.command,
                style: typo.small.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'FiraCode',
                ),
                maxLines: 1,
              ),
              SizedBox(width: metrics.sp4),
              InkWell(
                key: const Key('remove-command-chip'),
                onTap: onRemove,
                borderRadius: BorderRadius.circular(metrics.radiusSmall),
                child: Padding(
                  padding: EdgeInsets.all(metrics.sp4 / 2),
                  child: Icon(
                    LucideIcons.x,
                    size: metrics.iconSm,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Maps the effort footer chip label back to the enum (inverse of
/// [ReasoningEffortX.label] defined in agent_role).
ReasoningEffort reasoningEffortFromLabel(String label) {
  return switch (label) {
    'Low' => ReasoningEffort.low,
    'Med' => ReasoningEffort.medium,
    'High' => ReasoningEffort.high,
    _ => ReasoningEffort.auto,
  };
}

/// Mode selector button + popup (Code/Plan/Ask/Debug), reflecting the
/// mode derived from the current prompt prefix.
class _ModeMenuButton extends StatefulWidget {
  const _ModeMenuButton({required this.mode, required this.onSelect});

  final ComposerMode mode;
  final ValueChanged<ComposerMode> onSelect;

  @override
  State<_ModeMenuButton> createState() => _ModeMenuButtonState();
}

class _ModeMenuButtonState extends State<_ModeMenuButton> {
  final OverlayPortalController _portal = OverlayPortalController();
  final LayerLink _link = LayerLink();

  IconData _iconFor(ComposerMode mode) => switch (mode) {
    ComposerMode.code => LucideIcons.code2,
    ComposerMode.plan => LucideIcons.listTodo,
    ComposerMode.ask => LucideIcons.messageCircleQuestion,
    ComposerMode.debug => LucideIcons.bug,
  };

  Color _colorFor(BuildContext context, ComposerMode mode) {
    final colors = context.wafaColors;
    return switch (mode) {
      ComposerMode.code => colors.textPrimary,
      ComposerMode.plan => colors.accentAmber,
      ComposerMode.ask => colors.accentSky,
      ComposerMode.debug => colors.statusError,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _portal,
        overlayChildBuilder: (_) => Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _portal.hide,
              ),
            ),
            CompositedTransformFollower(
              link: _link,
              targetAnchor: Alignment.topLeft,
              followerAnchor: Alignment.bottomLeft,
              offset: Offset(0, -metrics.sp8),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: metrics.sp32 * 6,
                  padding: EdgeInsets.all(metrics.sp4),
                  decoration: BoxDecoration(
                    color: colors.bgElevated,
                    borderRadius: BorderRadius.circular(metrics.radiusMedium),
                    border: Border.all(color: colors.borderStrong),
                    boxShadow: metrics.overlayShadow,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final mode in ComposerMode.values)
                        InkWell(
                          onTap: () {
                            widget.onSelect(mode);
                            _portal.hide();
                          },
                          borderRadius: BorderRadius.circular(
                            metrics.radiusSmall,
                          ),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: metrics.sp8,
                              vertical: metrics.sp8,
                            ),
                            decoration: BoxDecoration(
                              color: mode == widget.mode
                                  ? colors.bgSelected
                                  : null,
                              borderRadius: BorderRadius.circular(
                                metrics.radiusSmall,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _iconFor(mode),
                                  size: metrics.iconSm,
                                  color: _colorFor(context, mode),
                                ),
                                SizedBox(width: metrics.sp8),
                                Expanded(
                                  child: Text(
                                    mode.label,
                                    style: typo.small.copyWith(
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                ),
                                if (mode == widget.mode)
                                  Icon(
                                    LucideIcons.check,
                                    size: metrics.iconSm,
                                    color: colors.accentSky,
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        child: Semantics(
          button: true,
          label: 'Mode: ${widget.mode.label}',
          child: Tooltip(
            message: 'Composer mode',
            child: InkWell(
              onTap: _portal.toggle,
              borderRadius: BorderRadius.circular(metrics.radiusSmall),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: metrics.sp8,
                  vertical: metrics.sp4,
                ),
                decoration: BoxDecoration(
                  color: colors.bgSurface,
                  borderRadius: BorderRadius.circular(metrics.radiusSmall),
                  border: Border.all(color: colors.borderSubtle),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _iconFor(widget.mode),
                      size: metrics.iconSm,
                      color: _colorFor(context, widget.mode),
                    ),
                    SizedBox(width: metrics.sp4),
                    Text(
                      widget.mode.label,
                      style: typo.small.copyWith(color: colors.textPrimary),
                    ),
                    SizedBox(width: metrics.sp4),
                    Icon(
                      LucideIcons.chevronDown,
                      size: metrics.iconSm,
                      color: colors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
