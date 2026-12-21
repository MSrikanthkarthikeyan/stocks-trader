import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/analysis/portfolio_intelligence.dart';
import '../../core/config/app_config.dart';
import '../../core/formatting/formatters.dart';
import '../../core/formatting/text_cleaner.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';

class ResearchScreen extends ConsumerStatefulWidget {
  const ResearchScreen({super.key});

  @override
  ConsumerState<ResearchScreen> createState() => _ResearchScreenState();
}

class _ResearchScreenState extends ConsumerState<ResearchScreen> {
  final _qCtrl = TextEditingController();
  bool _includePortfolio = true;

  @override
  void dispose() {
    _qCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final research = ref.watch(researchProvider);
    final policy = ref.watch(appPrefsProvider.select((p) => p.policyMode));
    final isPrivateResearch = policy == DataPolicyMode.privateResearch;
    final tc = context.tc;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Research'),
            Text(
              '${policy.label} · advisory only',
              style: context.tt.bodySmall?.copyWith(fontSize: 11),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Load cached signals',
            onPressed: research.loading
                ? null
                : () => ref.read(researchProvider.notifier).loadSignals(),
            icon: research.loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          BannerNotice(
            title: isPrivateResearch
                ? 'Private research mode enabled'
                : 'Public educational mode (default)',
            body: isPrivateResearch
                ? 'Directional signal cards are displayed only from your configured backend. Outputs are informational, not personalized financial advice.'
                : 'Directional BUY/SELL/HOLD labels are gated off in Educational Mode. Switch mode in Settings only for private authorized research.',
            icon: isPrivateResearch ? Icons.analytics_outlined : Icons.school_outlined,
            isWarning: isPrivateResearch,
          ),
          const SizedBox(height: 14),

          if (research.error != null) ...[
            BannerNotice(
              title: 'Research status',
              body: research.error!,
              isWarning: true,
            ),
            const SizedBox(height: 14),
          ],

          // AI Assistant Q&A
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.auto_awesome_outlined, size: 18, color: context.cs.primary),
                      const SizedBox(width: 8),
                      Text('Ask NSE + Gemini', style: context.tt.titleSmall),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Questions are forwarded only to your configured server. Gemini keys never live in the app.',
                    style: context.tt.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final prompt in const [
                        'Analyze my portfolio',
                        'Which holdings drag my returns?',
                        'Summarize NIFTY 50 today',
                        'How diversified is my portfolio?',
                      ])
                        ActionChip(
                          label: Text(prompt, style: const TextStyle(fontSize: 12)),
                          onPressed: () => setState(() => _qCtrl.text = prompt),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text('Include local portfolio context', style: context.tt.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
                    subtitle: Text('Sent read-only with this query only (never stored on server).', style: context.tt.bodySmall?.copyWith(fontSize: 11)),
                    value: _includePortfolio,
                    onChanged: (v) => setState(() => _includePortfolio = v),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _qCtrl,
                    maxLines: 3,
                    minLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'Ask a factual or educational market question…',
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: research.asking
                          ? null
                          : () {
                              final summary = ref.read(portfolioSummaryProvider);
                              final ctx = (_includePortfolio && summary.rows.isNotEmpty)
                                  ? PortfolioIntelligence.toAiContext(summary)
                                  : null;
                              ref.read(researchProvider.notifier).ask(
                                    _qCtrl.text,
                                    portfolioContext: ctx,
                                  );
                            },
                      icon: research.asking
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.send_rounded, size: 18),
                      label: Text(research.asking ? 'Querying backend…' : 'Ask research assistant'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (research.lastAnswer != null) ...[
            const SizedBox(height: 12),
            _StructuredAnswerCard(
              brief: ParsedResearchBrief.fromText(research.lastAnswer!),
              model: research.lastModel,
              toolsUsed: research.lastTools,
              tc: tc,
            ),
          ],

          const SizedBox(height: 18),
          SectionHeader(
            title: isPrivateResearch ? 'Signal cards' : 'Source-linked briefs',
            subtitle: research.asOf != null
                ? Fmt.istDateTime(research.asOf)
                : 'Cached server summaries · tap refresh',
          ),
          const SizedBox(height: 8),
          if (research.signals.isEmpty)
            EmptyStatePanel(
              icon: Icons.article_outlined,
              title: 'No cached briefs loaded',
              subtitle:
                  'Tap refresh to pull cached research from your configured backend. Local portfolio & CSV backtesting work offline.',
              actionLabel: 'Fetch cached briefs',
              onAction: () => ref.read(researchProvider.notifier).loadSignals(),
            )
          else
            for (final sig in research.signals)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SignalCardView(
                  signal: sig,
                  showDirectionalBadge: isPrivateResearch,
                  tc: tc,
                ),
              ),

          if (research.history.isNotEmpty) ...[
            const SizedBox(height: 18),
            SectionHeader(
              title: 'Recent research history',
              subtitle: 'Saved locally in SQLite v2',
              actionLabel: 'Clear',
              onAction: () => ref.read(researchProvider.notifier).clearHistory(),
            ),
            const SizedBox(height: 8),
            for (final item in research.history.take(5))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ExpansionTile(
                    title: Text(item.question, style: context.tt.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: Text(Fmt.istDateTime(item.createdAt), style: context.tt.bodySmall),
                    childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: SelectableText(cleanResearchText(item.answer), style: context.tt.bodySmall),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _StructuredAnswerCard extends StatelessWidget {
  const _StructuredAnswerCard({
    required this.brief,
    required this.toolsUsed,
    required this.tc,
    this.model,
  });

  final ParsedResearchBrief brief;
  final List<String> toolsUsed;
  final TradeSemanticColors tc;
  final String? model;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Executive summary', style: context.tt.titleSmall),
                const Spacer(),
                if (model != null) Text(model!, style: context.tt.bodySmall),
              ],
            ),
            const SizedBox(height: 6),
            SelectableText(brief.summary, style: context.tt.bodyMedium),
            if (brief.findings.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text('KEY FINDINGS', style: context.tt.labelSmall),
              const SizedBox(height: 6),
              for (final f in brief.findings)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.only(top: 6, right: 8),
                        decoration: BoxDecoration(color: context.cs.primary, shape: BoxShape.circle),
                      ),
                      Expanded(child: SelectableText(f, style: context.tt.bodySmall?.copyWith(fontSize: 13))),
                    ],
                  ),
                ),
            ],
            if (brief.risks.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: tc.warning.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: tc.warning.withValues(alpha: 0.28)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('RISKS & LIMITATIONS', style: context.tt.labelSmall?.copyWith(color: tc.warning)),
                    const SizedBox(height: 4),
                    for (final r in brief.risks)
                      Text('• $r', style: context.tt.bodySmall),
                  ],
                ),
              ),
            ],
            if (toolsUsed.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('EVIDENCE SOURCES', style: context.tt.labelSmall),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final t in toolsUsed.toSet())
                    Chip(
                      label: Text(t, style: const TextStyle(fontSize: 10.5)),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SignalCardView extends StatelessWidget {
  const _SignalCardView({
    required this.signal,
    required this.showDirectionalBadge,
    required this.tc,
  });

  final SignalCard signal;
  final bool showDirectionalBadge;
  final TradeSemanticColors tc;

  @override
  Widget build(BuildContext context) {
    final badgeColor = signal.action == 'BUY'
        ? tc.gain
        : signal.action == 'SELL'
            ? tc.loss
            : tc.warning;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(signal.symbol, style: context.tt.titleMedium),
                const SizedBox(width: 8),
                if (showDirectionalBadge)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      signal.action,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: badgeColor,
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: tc.info.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'BRIEF',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: tc.info),
                    ),
                  ),
                const Spacer(),
                Text(Fmt.istDateTime(signal.dataAsOf), style: context.tt.bodySmall),
              ],
            ),
            const SizedBox(height: 8),
            Text(signal.reasoning, style: context.tt.bodyMedium),
            if (signal.headlines.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('SOURCES', style: context.tt.labelSmall),
              const SizedBox(height: 4),
              for (final h in signal.headlines.take(3))
                InkWell(
                  onTap: () async {
                    final uri = Uri.tryParse(h.url);
                    if (uri != null && uri.scheme == 'https') {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(Icons.open_in_new_rounded, size: 14, color: context.cs.primary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            h.title,
                            style: context.tt.bodySmall?.copyWith(
                              color: context.cs.primary,
                              decoration: TextDecoration.underline,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 6),
            Text(
              signal.disclaimers,
              style: context.tt.bodySmall?.copyWith(fontSize: 10.5),
            ),
          ],
        ),
      ),
    );
  }
}
