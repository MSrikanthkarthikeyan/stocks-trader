import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/formatting/formatters.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/storage/local_db.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';

class JournalScreen extends ConsumerWidget {
  const JournalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trades = ref.watch(paperTradesProvider);
    final risk = ref.watch(riskSettingsProvider);
    final masked = ref.watch(appPrefsProvider.select((p) => p.privacyMasked));
    final tc = context.tc;

    final closed = trades.where((t) => t.status == 'CLOSED').toList();
    final wins = closed.where((t) => (t.pnl ?? 0) > 0).length;
    final realized = closed.fold<double>(0, (s, t) => s + (t.pnl ?? 0));
    final openRisk = trades.fold<double>(0, (s, t) => s + t.openRisk);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('Paper Journal'),
            const SizedBox(width: 8),
            const FreshnessPill(label: 'PAPER ONLY', isDemo: true),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Risk settings',
            onPressed: () => _editRisk(context, ref, risk),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _logTrade(context, ref, risk, openRisk),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Log paper trade'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
        children: [
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.75,
            children: [
              MetricTile(
                label: 'Closed trades',
                value: closed.length.toString(),
                footnote: '${trades.length - closed.length} open',
              ),
              MetricTile(
                label: 'Win rate',
                value: closed.isEmpty ? '—' : Fmt.pct(wins / closed.length * 100),
                footnote: 'Closed paper ledger',
              ),
              MetricTile(
                label: 'Realized P&L',
                value: Fmt.signedInr(realized, masked: masked),
                footnote: '0.1% est. cost included',
                valueColor: realized > 0 ? tc.gain : realized < 0 ? tc.loss : tc.muted,
              ),
              MetricTile(
                label: 'Open risk',
                value: Fmt.inr(openRisk, masked: masked),
                footnote: 'Cap ${Fmt.inr(risk.risk, masked: masked, whole: true)}',
                valueColor: openRisk > risk.risk * 0.8 ? tc.warning : tc.gain,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              title: Text(
                'Virtual capital ${Fmt.inr(risk.capital, masked: masked, whole: true)}',
                style: context.tt.titleSmall,
              ),
              subtitle: Text(
                'Max risk/trade ${Fmt.inr(risk.risk, masked: masked, whole: true)} · cash-only sizing, no leverage',
                style: context.tt.bodySmall,
              ),
              trailing: TextButton(
                onPressed: () => _editRisk(context, ref, risk),
                child: const Text('Edit'),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SectionHeader(title: 'Trades', subtitle: 'Separate from manual holdings'),
          const SizedBox(height: 8),
          if (trades.isEmpty)
            EmptyStatePanel(
              icon: Icons.edit_note_rounded,
              title: 'No paper trades logged',
              subtitle: 'Practice disciplined stop-loss position sizing with virtual capital only.',
              actionLabel: 'Log paper trade',
              onAction: () => _logTrade(context, ref, risk, openRisk),
            )
          else
            for (final t in trades)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(t.symbol, style: context.tt.titleSmall?.copyWith(fontSize: 15)),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: (t.direction == 'BUY' ? tc.gain : tc.loss)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                t.direction,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: t.direction == 'BUY' ? tc.gain : tc.loss,
                                ),
                              ),
                            ),
                            const Spacer(),
                            if (t.status == 'OPEN')
                              TextButton(
                                onPressed: () => _closeTrade(context, ref, t),
                                child: const Text('Close'),
                              )
                            else
                              Text(
                                Fmt.signedInr(t.pnl, masked: masked),
                                style: AppTheme.mono(
                                  context.tt.titleSmall!.copyWith(
                                    color: (t.pnl ?? 0) >= 0 ? tc.gain : tc.loss,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Qty ${t.quantity} · Entry ₹${Fmt.price(t.entry)} · Stop ₹${Fmt.price(t.stop)}'
                          '${t.target != null ? ' · Target ₹${Fmt.price(t.target)}' : ''}'
                          '${t.exit != null ? ' · Exit ₹${Fmt.price(t.exit)}' : ''}',
                          style: context.tt.bodySmall,
                        ),
                        if (t.notes.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(t.notes, style: context.tt.bodySmall),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  void _editRisk(BuildContext context, WidgetRef ref, RiskSettings current) {
    final capCtrl = TextEditingController(text: current.capital.toStringAsFixed(0));
    final riskCtrl = TextEditingController(text: current.risk.toStringAsFixed(0));
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Virtual risk settings'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: capCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Virtual capital (₹)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: riskCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Max risk / trade (₹)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final cap = double.tryParse(capCtrl.text.trim());
              final r = double.tryParse(riskCtrl.text.trim());
              if (cap == null || cap <= 0 || r == null || r <= 0) return;
              ref.read(riskSettingsProvider.notifier).save(RiskSettings(capital: cap, risk: r));
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _logTrade(BuildContext context, WidgetRef ref, RiskSettings risk, double openRisk) {
    final symCtrl = TextEditingController();
    final entryCtrl = TextEditingController();
    final stopCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String dir = 'BUY';
    String? error;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final entry = double.tryParse(entryCtrl.text.trim()) ?? 0;
          final stop = double.tryParse(stopCtrl.text.trim()) ?? 0;
          final validStop = (dir == 'BUY' && stop > 0 && stop < entry) ||
              (dir == 'SELL' && stop > entry && entry > 0);
          final previewQty = validStop
              ? LocalDb.computePaperQty(
                  capital: risk.capital,
                  risk: risk.risk,
                  openRisk: openRisk,
                  entry: entry,
                  stop: stop,
                )
              : 0;

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Log paper trade', style: context.tt.titleLarge),
                  const SizedBox(height: 4),
                  Text('Simulated only · no order submitted.', style: context.tt.bodySmall),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: symCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(labelText: 'Symbol'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'BUY', label: Text('BUY')),
                          ButtonSegment(value: 'SELL', label: Text('SELL')),
                        ],
                        selected: {dir},
                        onSelectionChanged: (s) => setModal(() => dir = s.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: entryCtrl,
                          onChanged: (_) => setModal(() {}),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Entry (₹)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: stopCtrl,
                          onChanged: (_) => setModal(() {}),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Stop-loss (₹)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: targetCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Target (₹, optional)'),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: context.tc.surfaceAlt,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      validStop
                          ? 'Sized quantity: $previewQty share(s) · Max risk: ${Fmt.inr(previewQty * (entry - stop).abs())}'
                          : 'Enter valid entry and stop (below entry for BUY, above for SELL).',
                      style: context.tt.bodySmall,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(labelText: 'Notes (optional)'),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 6),
                    Text(error!, style: TextStyle(color: context.tc.loss, fontSize: 12)),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        try {
                          ref.read(paperTradesProvider.notifier).create(
                                symbol: symCtrl.text,
                                direction: dir,
                                entry: double.parse(entryCtrl.text.trim()),
                                stop: double.parse(stopCtrl.text.trim()),
                                target: double.tryParse(targetCtrl.text.trim()),
                                notes: notesCtrl.text,
                              );
                          Navigator.pop(ctx);
                        } catch (e) {
                          setModal(() => error = e.toString());
                        }
                      },
                      child: const Text('Record paper trade'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _closeTrade(BuildContext context, WidgetRef ref, PaperTrade t) {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Close ${t.symbol}'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Simulated exit price (₹)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final exit = double.tryParse(ctrl.text.trim());
              if (exit == null || exit <= 0) return;
              ref.read(paperTradesProvider.notifier).close(t.id, exit);
              Navigator.pop(ctx);
            },
            child: const Text('Close trade'),
          ),
        ],
      ),
    );
  }
}
