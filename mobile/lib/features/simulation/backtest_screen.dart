import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/analysis/quant_engine.dart';
import '../../core/formatting/formatters.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';

class BacktestScreen extends ConsumerStatefulWidget {
  const BacktestScreen({super.key});

  @override
  ConsumerState<BacktestScreen> createState() => _BacktestScreenState();
}

class _BacktestScreenState extends ConsumerState<BacktestScreen> {
  String? _sourceName;
  bool _isDemo = false;
  String? _error;
  AnalysisResult? _analysis;
  BacktestResult? _backtest;

  Future<void> _pickCsv() async {
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['csv'],
      );
      if (picked.isEmpty) return;
      final path = picked.single.path;
      if (path == null) return;
      final raw = await File(path).readAsString();
      final candles = QuantEngine.parseOhlcvCsv(raw);
      _run(candles, picked.single.name, isDemo: false);
    } catch (e) {
      setState(() => _error = 'CSV error: $e');
    }
  }

  void _loadDemo() {
    final candles = QuantEngine.generateDemoOhlcv();
    _run(candles, 'Synthetic Demo OHLCV (65 bars)', isDemo: true);
  }

  void _run(List<Candle> candles, String name, {required bool isDemo}) {
    final risk = ref.read(riskSettingsProvider);
    final analysis = QuantEngine.analyze(candles);
    final bt = QuantEngine.backtest(
      candles,
      capital: risk.capital,
      riskLimit: risk.risk,
    );
    setState(() {
      _sourceName = name;
      _isDemo = isDemo;
      _error = null;
      _analysis = analysis;
      _backtest = bt;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tc = context.tc;

    return Scaffold(
      appBar: AppBar(title: const Text('Analysis & Backtest')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const BannerNotice(
            title: 'Local CSV engine · illustrative only',
            body:
                'CSV columns: timestamp, open, high, low, close, volume. Runs offline on-device. Long-only EMA 9/20 crossover, 1% stop, 0.10% round-trip cost.',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _pickCsv,
                  icon: const Icon(Icons.upload_file_rounded),
                  label: const Text('Upload CSV'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _loadDemo,
                  icon: const Icon(Icons.science_outlined),
                  label: const Text('Try Demo CSV'),
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            BannerNotice(title: 'Validation error', body: _error!, isWarning: true),
          ],
          if (_analysis == null || _backtest == null) ...[
            const SizedBox(height: 20),
            const EmptyStatePanel(
              icon: Icons.candlestick_chart_outlined,
              title: 'No historical data loaded',
              subtitle: 'Pick an OHLCV CSV from your device or run the clearly labeled synthetic demo dataset.',
            ),
          ] else ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _sourceName ?? 'CSV',
                    style: context.tt.titleSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (_isDemo) const FreshnessPill(label: 'DEMO DATA', isDemo: true),
              ],
            ),
            const SizedBox(height: 8),

            // Candlestick chart
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('Price action (${_analysis!.count} bars)', style: context.tt.titleSmall),
                        const Spacer(),
                        Text(_analysis!.trend, style: context.tt.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    CandleChart(candles: _analysis!.candles),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text('RSI (14)', style: context.tt.labelSmall),
                        const Spacer(),
                        Text(
                          _analysis!.rsi14 != null ? _analysis!.rsi14!.toStringAsFixed(1) : '—',
                          style: AppTheme.mono(context.tt.bodySmall!.copyWith(fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    RsiChart(values: _analysis!.rsiSeries),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Indicator & quantitative risk grid
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.9,
              children: [
                MetricTile(label: 'Total return', value: Fmt.signedPct(_analysis!.totalReturnPct)),
                MetricTile(label: 'ATR (14)', value: _analysis!.atr14.toStringAsFixed(2)),
                MetricTile(label: 'EMA 9 / 20', value: '${_analysis!.ema9?.toStringAsFixed(0) ?? '—'} / ${_analysis!.ema20?.toStringAsFixed(0) ?? '—'}'),
                MetricTile(label: 'VWAP', value: _analysis!.vwap?.toStringAsFixed(2) ?? '—'),
                MetricTile(
                  label: 'Ann. volatility',
                  value: _analysis!.annualizedVolPct != null
                      ? '${_analysis!.annualizedVolPct!.toStringAsFixed(1)}%'
                      : '—',
                ),
                MetricTile(
                  label: 'Sharpe (rf=0)',
                  value: _analysis!.sharpeApprox != null
                      ? _analysis!.sharpeApprox!.toStringAsFixed(2)
                      : '—',
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Backtest equity curve & summary
            SectionHeader(title: 'Backtest summary', subtitle: _backtest!.method),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LineSeriesChart(
                      values: _backtest!.equityCurve,
                      semanticLabel: 'Hypothetical equity curve with ${_backtest!.tradeCount} trades',
                      color: _backtest!.netPnl >= 0 ? tc.gain : tc.loss,
                      height: 140,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _MiniStat('Net P&L', Fmt.signedInr(_backtest!.netPnl),
                            color: _backtest!.netPnl >= 0 ? tc.gain : tc.loss),
                        _MiniStat('Trades', _backtest!.tradeCount.toString()),
                        _MiniStat('Win rate', Fmt.pct((_backtest!.winRate ?? 0) * 100)),
                        _MiniStat('Max DD', Fmt.pct(_backtest!.maxDrawdown * 100)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (_backtest!.trades.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < _backtest!.trades.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      ListTile(
                        dense: true,
                        title: Text(
                          '${_backtest!.trades[i].entryTime} → ${_backtest!.trades[i].exitTime}',
                          style: context.tt.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${_backtest!.trades[i].qty} sh · ${_backtest!.trades[i].reason}',
                          style: context.tt.bodySmall,
                        ),
                        trailing: Text(
                          Fmt.signedInr(_backtest!.trades[i].pnl),
                          style: AppTheme.mono(
                            context.tt.titleSmall!.copyWith(
                              color: _backtest!.trades[i].pnl >= 0 ? tc.gain : tc.loss,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.label, this.value, {this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.tt.bodySmall?.copyWith(fontSize: 10.5)),
        Text(
          value,
          style: AppTheme.mono(context.tt.titleSmall!.copyWith(color: color)),
        ),
      ],
    );
  }
}
