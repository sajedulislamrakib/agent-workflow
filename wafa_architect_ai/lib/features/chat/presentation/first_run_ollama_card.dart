import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../engine/application/model_router_controller.dart';

/// First-run Ollama detection card for the empty-session welcome canvas.
/// Probes the local Ollama install through the engine
/// (`GET /api/models/ollama/local`) and shows either the detected local
/// models or the install hint — never a dead end.
class FirstRunOllamaCard extends ConsumerStatefulWidget {
  const FirstRunOllamaCard({super.key});

  @override
  ConsumerState<FirstRunOllamaCard> createState() => _FirstRunOllamaCardState();
}

class _FirstRunOllamaCardState extends ConsumerState<FirstRunOllamaCard> {
  bool _checked = false;
  bool _checking = false;

  Future<void> _check() async {
    setState(() => _checking = true);
    await ref
        .read(modelRouterControllerProvider.notifier)
        .discoverLocalOllamaModels();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _checked = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final models = ref.watch(
      modelRouterControllerProvider.select((s) => s.discoveredOllamaModels),
    );

    final (icon, iconColor, title, body) = switch ((
      _checked,
      models.isNotEmpty,
    )) {
      (_, true) => (
        LucideIcons.checkCircle2,
        colors.statusSuccess,
        'Ollama detected on this Mac',
        'Local zero-quota models found: '
            '${models.take(3).map((m) => m.modelName).join(', ')}'
            '${models.length > 3 ? '…' : ''}. '
            'Import them in Settings → Models, or just start chatting '
            'with the default local model.',
      ),
      (true, false) => (
        LucideIcons.alertTriangle,
        colors.accentAmber,
        'Ollama not detected',
        'Install Ollama, then pull a coder model:\n'
            'ollama pull qwen2.5-coder:7b',
      ),
      _ => (
        LucideIcons.cpu,
        colors.accentSky,
        'Runs locally, zero quota',
        'Wafa can run entirely on your Mac with Ollama — no API key, '
            'no rate limits. Check whether it is installed.',
      ),
    };

    return Container(
      padding: EdgeInsets.all(metrics.sp16),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(metrics.radiusMedium),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: metrics.iconMd, color: iconColor),
          SizedBox(width: metrics.sp12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: typo.bodyMedium.copyWith(color: colors.textPrimary),
                ),
                SizedBox(height: metrics.sp4),
                Text(body, style: typo.small),
                if (_checked && models.isEmpty) ...[
                  SizedBox(height: metrics.sp4),
                  SelectableText(
                    'https://ollama.com/download',
                    style: typo.codeSmall.copyWith(color: colors.accentSky),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: metrics.sp12),
          WafaButton(
            variant: WafaButtonVariant.secondary,
            compact: true,
            icon: LucideIcons.radar,
            label: _checking ? 'Checking…' : 'Check local Ollama',
            semanticLabel: 'Check for a local Ollama install',
            onPressed: _checking ? null : _check,
          ),
        ],
      ),
    );
  }
}
