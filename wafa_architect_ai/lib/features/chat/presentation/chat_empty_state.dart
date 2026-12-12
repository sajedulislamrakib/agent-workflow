import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import 'first_run_ollama_card.dart';

class WelcomeSuggestionItem {
  const WelcomeSuggestionItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.prompt,
    required this.icon,
  });

  final String id;
  final String title;
  final String subtitle;
  final String prompt;
  final IconData icon;
}

const List<WelcomeSuggestionItem> kWelcomeSuggestionCards = [
  WelcomeSuggestionItem(
    id: 'sug-scaffold',
    title: 'Scaffold an app',
    subtitle: 'Generate a 4-phase Flutter + Supabase architecture blueprint',
    prompt: 'Propose a 4-phase Blueprint to scaffold an offline-first Flutter macOS dashboard with Supabase auth.',
    icon: LucideIcons.layers,
  ),
  WelcomeSuggestionItem(
    id: 'sug-inspect',
    title: 'Inspect a workspace',
    subtitle:
        'Audit files, dependencies, and state boundaries in wafa_architect_ai',
    prompt: 'Inspect the wafa_architect_ai workspace and summarize the ThemeExtension and shell architecture.',
    icon: LucideIcons.folderSearch,
  ),
  WelcomeSuggestionItem(
    id: 'sug-review',
    title: 'Review architecture',
    subtitle:
        'Stress-test your SSE AgentEvent contract and error recovery flow',
    prompt: 'Review lib/features/engine/domain/agent_event.dart for reconnect safety and cancellation edge cases.',
    icon: LucideIcons.code2,
  ),
  WelcomeSuggestionItem(
    id: 'sug-research',
    title: 'Research a package',
    subtitle: 'Compare pub.dev desktop packages for split views and code highlighting',
    prompt: 'Compare re_highlight vs flutter_highlight and multi_split_view for a 60fps macOS Flutter editor.',
    icon: LucideIcons.bookOpen,
  ),
];

/// Empty-session welcome canvas with Wafa mark and 4 interactive starter cards.
class ChatEmptyState extends StatelessWidget {
  const ChatEmptyState({super.key, required this.onSelectPrompt});

  final ValueChanged<String> onSelectPrompt;

  @override
  Widget build(BuildContext context) {
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: metrics.sp24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            WafaAvatarMark(size: metrics.sp32 + metrics.sp12),
            SizedBox(height: metrics.sp16),
            Text(
              'Good evening. What are we architecting today?',
              textAlign: TextAlign.center,
              style: typo.title,
            ),
            SizedBox(height: metrics.sp8),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: metrics.sp32 * 14),
              child: Text(
                'Brainstorm systems, inspect local workspaces, or generate multi-phase Flutter and backend blueprints.',
                textAlign: TextAlign.center,
                style: typo.small.copyWith(fontSize: typo.bodyMedium.fontSize),
              ),
            ),
            SizedBox(height: metrics.sp20),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: metrics.sp32 * 20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // One column on narrow canvases so cards keep their
                  // readable aspect instead of crushing subtitle text.
                  final singleColumn = constraints.maxWidth < 560;
                  return GridView.count(
                    crossAxisCount: singleColumn ? 1 : 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: metrics.sp12,
                    mainAxisSpacing: metrics.sp12,
                    childAspectRatio: singleColumn ? 4.2 : 2.5,
                    children: [
                      for (final card in kWelcomeSuggestionCards)
                        _SuggestionCard(
                          card: card,
                          onTap: () => onSelectPrompt(card.prompt),
                        ),
                    ],
                  );
                },
              ),
            ),
            SizedBox(height: metrics.sp16),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: metrics.sp32 * 20),
              child: const FirstRunOllamaCard(),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionCard extends StatefulWidget {
  const _SuggestionCard({required this.card, required this.onTap});

  final WelcomeSuggestionItem card;
  final VoidCallback onTap;

  @override
  State<_SuggestionCard> createState() => _SuggestionCardState();
}

class _SuggestionCardState extends State<_SuggestionCard> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowHoverHighlight: (v) => setState(() => _hovered = v),
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onTap();
            return null;
          },
        ),
      },
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: metrics.motionOrZero(context, metrics.motionStandard),
          padding: EdgeInsets.all(metrics.sp16),
          decoration: BoxDecoration(
            color: _hovered ? colors.bgElevated : colors.bgSurface,
            borderRadius: BorderRadius.circular(metrics.radiusMedium),
            border: Border.all(
              color: _focused
                  ? colors.accentSky
                  : _hovered
                  ? colors.borderStrong
                  : colors.borderSubtle,
              width: _focused ? metrics.accentBarWidth : metrics.borderWidth,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Icon(
                    widget.card.icon,
                    size: metrics.iconMd,
                    color: colors.accentSky,
                  ),
                  SizedBox(width: metrics.sp8),
                  Expanded(
                    child: Text(
                      widget.card.title,
                      style: typo.bodyMedium.copyWith(
                        color: _hovered ? colors.accentSky : colors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: metrics.sp4 + metrics.sp4 / 2),
              Text(
                widget.card.subtitle,
                style: typo.small,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
