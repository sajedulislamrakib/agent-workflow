import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/wafa_button.dart';
import '../../../core/widgets/wafa_toast.dart';
import '../../shell/application/layout_controller.dart';
import '../application/freelance_controller.dart';
import '../domain/upwork_job_models.dart';

/// Browse-and-capture pane (Discovery V2): the user browses Upwork in an
/// embedded WKWebView with **their own session** — the app stores no
/// credentials and never automates clicks or submits. Tapping
/// "Send this job to pipeline" extracts the current job page's fields
/// (tolerant multi-selector JS) into an [UpworkJob] that joins the same
/// ranked list + drafting flow as discovered jobs.
class UpworkCapturePane extends ConsumerStatefulWidget {
  const UpworkCapturePane({super.key});

  @override
  ConsumerState<UpworkCapturePane> createState() => _UpworkCapturePaneState();
}

class _UpworkCapturePaneState extends ConsumerState<UpworkCapturePane> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _capturing = false;

  static const _searchUrl =
      'https://www.upwork.com/nx/search/jobs/?q=flutter&sort=recency';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() => _loading = true),
          onPageFinished: (_) => setState(() => _loading = false),
          onWebResourceError: (error) {
            if (mounted) {
              setState(() => _loading = false);
              ref.read(toastControllerProvider.notifier).push(
                'Page failed to load (${error.errorType}): ${error.description}',
                WafaToastTone.error,
              );
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(_searchUrl));
  }

  void _toast(String msg, WafaToastTone tone) =>
      ref.read(toastControllerProvider.notifier).push(msg, tone);

  /// JS extraction: multiple selector strategies, first non-empty wins.
  /// Returns a JSON string or null. Never throws into Dart.
  /// Uses character classes ([$]) instead of \$ escapes: Dart string
  /// interpolation makes \$ fragile inside triple-quoted literals.
  static const _extractJs = r'''
(() => {
  const pick = (sels) => {
    for (const sel of sels) {
      const el = document.querySelector(sel);
      const t = el && el.innerText ? el.innerText.trim() : '';
      if (t) return t;
    }
    return '';
  };
  const title = pick([
    'h1', '[data-test="job-title"]', '.job-title', '[class*="jobTitle"]',
    'h2'
  ]);
  const bodyText = document.body ? document.body.innerText : '';
  const budgetMatch = bodyText.match(/(?:Est\.\s*Budget|Budget|Hourly|Fixed)[^\n$]{0,24}[$]\s?([\d,]+(?:\.\d{1,2})?)/i)
    || bodyText.match(/[$]\s?([\d,]+(?:\.\d{1,2})?)/);
  const verified = /payment verified|payment method verified/i.test(bodyText);
  const descEl = document.querySelector(
    '[data-test="job-description"], .job-description, article, main'
  );
  return JSON.stringify({
    title: title,
    budgetRaw: budgetMatch ? budgetMatch[1] : '',
    verified: verified,
    description: descEl ? descEl.innerText.trim().slice(0, 1200) : '',
    url: location.href
  });
})()
''';

  Future<void> _capture() async {
    if (_capturing) return;
    setState(() => _capturing = true);
    try {
      final raw = await _controller.runJavaScriptReturningResult(_extractJs);
      final text = raw is String ? raw : jsonEncode(raw);
      final decoded = jsonDecode(text) as Map<String, dynamic>?;
      final title = (decoded?['title'] as String?)?.trim() ?? '';
      final url = (decoded?['url'] as String?)?.trim() ?? '';

      if (title.isEmpty || url.isEmpty || !url.contains('upwork.com')) {
        _toast(
          'Could not read a job on this page — open a specific job posting, then try again',
          WafaToastTone.error,
        );
        return;
      }

      final budgetRaw = (decoded?['budgetRaw'] as String?) ?? '';
      final budgetMax = budgetRaw.isEmpty
          ? null
          : double.tryParse(budgetRaw.replaceAll(',', ''));
      final description = (decoded?['description'] as String?) ?? title;

      final job = UpworkJob(
        id: 'capture-${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        description: description,
        budget: budgetMax == null
            ? 'Budget not on page — open to verify'
            : '\$${budgetMax.toStringAsFixed(0)}',
        postedAt: DateTime.now(),
        url: url,
        budgetMaxUsd: budgetMax,
        clientPaymentVerified: decoded?['verified'] == true,
        source: JobSource.capture,
      );

      ref.read(freelanceControllerProvider.notifier).addCapturedJob(job);
      _toast('Job added to your ranked shortlist', WafaToastTone.success);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      _toast(
        'Capture failed on this page — try opening the job posting first',
        WafaToastTone.error,
      );
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Scaffold(
      backgroundColor: colors.bgBase,
      appBar: AppBar(
        backgroundColor: colors.bgElevated,
        elevation: 0,
        title: Row(
          children: [
            Icon(LucideIcons.globe, size: 18, color: colors.textPrimary),
            SizedBox(width: metrics.sp8),
            Text(
              'Browse Upwork',
              style: typo.bodyMedium.copyWith(color: colors.textPrimary),
            ),
            SizedBox(width: metrics.sp8),
            Text(
              'You browse — the app only captures what you send',
              style: typo.small.copyWith(color: colors.textMuted),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refreshCw),
            tooltip: 'Reload',
            onPressed: () => _controller.reload(),
          ),
          IconButton(
            icon: const Icon(LucideIcons.arrowLeft),
            tooltip: 'Back',
            onPressed: () async {
              if (await _controller.canGoBack()) {
                await _controller.goBack();
              }
            },
          ),
          IconButton(
            icon: const Icon(LucideIcons.arrowRight),
            tooltip: 'Forward',
            onPressed: () async {
              if (await _controller.canGoForward()) {
                await _controller.goForward();
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (_loading) const LinearProgressIndicator(),
          Expanded(child: WebViewWidget(controller: _controller)),
          Container(
            padding: EdgeInsets.all(metrics.sp12),
            decoration: BoxDecoration(
              color: colors.bgElevated,
              border: Border(top: BorderSide(color: colors.borderSubtle)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Tip: open a job posting, then capture it. '
                    'Submitting still happens on Upwork — manually.',
                    style: typo.small.copyWith(color: colors.textMuted),
                  ),
                ),
                SizedBox(width: metrics.sp12),
                WafaButton(
                  label: _capturing ? 'Capturing…' : 'Send this job to pipeline',
                  icon: LucideIcons.sparkles,
                  onPressed: _capturing ? null : _capture,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
