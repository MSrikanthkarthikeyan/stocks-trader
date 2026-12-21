import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../formatting/formatters.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class FreshnessPill extends StatelessWidget {
  const FreshnessPill({
    super.key,
    required this.label,
    this.isWarning = false,
    this.isLive = false,
    this.isDemo = false,
  });

  final String label;
  final bool isWarning;
  final bool isLive;
  final bool isDemo;

  @override
  Widget build(BuildContext context) {
    final tc = context.tc;
    final color = isDemo
        ? tc.info
        : isWarning
            ? tc.warning
            : isLive
                ? tc.gain
                : tc.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class BannerNotice extends StatelessWidget {
  const BannerNotice({
    super.key,
    required this.title,
    required this.body,
    this.icon = Icons.info_outline_rounded,
    this.isWarning = false,
    this.trailing,
  });

  final String title;
  final String body;
  final IconData icon;
  final bool isWarning;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tc = context.tc;
    final color = isWarning ? tc.warning : tc.info;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.tt.titleSmall?.copyWith(color: color)),
                const SizedBox(height: 2),
                Text(body, style: context.tt.bodySmall),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    this.footnote,
    this.valueColor,
    this.trailing,
  });

  final String label;
  final String value;
  final String? footnote;
  final Color? valueColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label.toUpperCase(),
                    style: context.tt.labelSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: AppTheme.mono(
                  context.tt.titleLarge!.copyWith(
                    color: valueColor ?? context.cs.onSurface,
                  ),
                ),
              ),
            ),
            if (footnote != null) ...[
              const SizedBox(height: 4),
              Text(
                footnote!,
                style: context.tt.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.tt.titleMedium),
              if (subtitle != null) Text(subtitle!, style: context.tt.bodySmall),
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 40),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

class EmptyStatePanel extends StatelessWidget {
  const EmptyStatePanel({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: Column(
          children: [
            Icon(icon, size: 32, color: context.tc.muted),
            const SizedBox(height: 10),
            Text(title, style: context.tt.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text(subtitle, style: context.tt.bodySmall, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 14),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class QuoteRow extends StatelessWidget {
  const QuoteRow({
    super.key,
    required this.quote,
    this.isWatched = false,
    this.onTap,
    this.onToggleWatch,
  });

  final MarketQuote quote;
  final bool isWatched;
  final VoidCallback? onTap;
  final VoidCallback? onToggleWatch;

  @override
  Widget build(BuildContext context) {
    final tc = context.tc;
    final pct = quote.changePct;
    final isUp = (pct ?? 0) > 0;
    final isDown = (pct ?? 0) < 0;
    final deltaColor = isUp ? tc.gain : isDown ? tc.loss : tc.muted;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          quote.symbol,
                          style: context.tt.titleSmall?.copyWith(fontSize: 14.5),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (quote.isDemo) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: tc.info.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'DEMO',
                            style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: tc.info),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    quote.volume != null ? 'Vol ${Fmt.volume(quote.volume)}' : 'No volume cached',
                    style: context.tt.bodySmall,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  quote.ltp != null ? '₹${Fmt.price(quote.ltp)}' : '—',
                  style: AppTheme.mono(context.tt.titleSmall!.copyWith(fontSize: 14.5)),
                ),
                const SizedBox(height: 2),
                Text(
                  pct != null ? '${isUp ? '▲ ' : isDown ? '▼ ' : ''}${Fmt.signedPct(pct)}' : '—',
                  style: AppTheme.mono(
                    context.tt.bodySmall!.copyWith(
                      color: deltaColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (onToggleWatch != null)
              IconButton(
                tooltip: isWatched ? 'Remove from watchlist' : 'Add to watchlist',
                onPressed: onToggleWatch,
                icon: Icon(
                  isWatched ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  color: isWatched ? context.cs.primary : tc.muted,
                  size: 20,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Accessible simple line chart for snapshot series or equity curve.
class LineSeriesChart extends StatelessWidget {
  const LineSeriesChart({
    super.key,
    required this.values,
    required this.semanticLabel,
    this.color,
    this.height = 160,
  });

  final List<double> values;
  final String semanticLabel;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.cs.primary;
    return Semantics(
      label: semanticLabel,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: values.length < 2
            ? Center(
                child: Text(
                  'Need at least 2 observations to plot.',
                  style: context.tt.bodySmall,
                ),
              )
            : CustomPaint(
                painter: _LinePainter(
                  values: values,
                  lineColor: c,
                  gridColor: context.tc.border,
                ),
              ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({required this.values, required this.lineColor, required this.gridColor});
  final List<double> values;
  final Color lineColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final minV = values.reduce(math.min);
    final maxV = values.reduce(math.max);
    final span = (maxV - minV) == 0 ? 1.0 : (maxV - minV);
    final padY = 12.0;
    final h = size.height - padY * 2;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = padY + (h * i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final path = Path();
    final fill = Path();
    for (var i = 0; i < values.length; i++) {
      final x = (i / (values.length - 1)) * size.width;
      final y = padY + h - ((values[i] - minV) / span) * h;
      if (i == 0) {
        path.moveTo(x, y);
        fill.moveTo(x, size.height);
        fill.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fill.lineTo(x, y);
      }
    }
    fill.lineTo(size.width, size.height);
    fill.close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [lineColor.withValues(alpha: 0.22), lineColor.withValues(alpha: 0.0)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) =>
      old.values != values || old.lineColor != lineColor;
}

/// Accessible OHLC candlestick painter for user-uploaded historical CSVs.
class CandleChart extends StatelessWidget {
  const CandleChart({
    super.key,
    required this.candles,
    this.height = 190,
  });

  final List<Candle> candles;
  final double height;

  @override
  Widget build(BuildContext context) {
    final slice = candles.length > 60 ? candles.sublist(candles.length - 60) : candles;
    return Semantics(
      label: 'Candlestick chart showing ${slice.length} bars, latest close ${slice.last.close.toStringAsFixed(2)}',
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _CandlePainter(
            candles: slice,
            gain: context.tc.gain,
            loss: context.tc.loss,
            grid: context.tc.border,
          ),
        ),
      ),
    );
  }
}

class _CandlePainter extends CustomPainter {
  _CandlePainter({required this.candles, required this.gain, required this.loss, required this.grid});
  final List<Candle> candles;
  final Color gain;
  final Color loss;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    if (candles.isEmpty) return;
    final minV = candles.map((c) => c.low).reduce(math.min);
    final maxV = candles.map((c) => c.high).reduce(math.max);
    final span = (maxV - minV) == 0 ? 1.0 : (maxV - minV);
    const padY = 10.0;
    final h = size.height - padY * 2;
    double yOf(double v) => padY + h - ((v - minV) / span) * h;

    final gridPaint = Paint()..color = grid..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = padY + h * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final step = size.width / candles.length;
    final bodyW = math.max(2.0, step * 0.62);
    for (var i = 0; i < candles.length; i++) {
      final c = candles[i];
      final up = c.close >= c.open;
      final paint = Paint()..color = up ? gain : loss..strokeWidth = 1.3;
      final cx = step * i + step / 2;
      canvas.drawLine(Offset(cx, yOf(c.high)), Offset(cx, yOf(c.low)), paint);
      final top = yOf(math.max(c.open, c.close));
      final bot = yOf(math.min(c.open, c.close));
      canvas.drawRect(
        Rect.fromLTRB(cx - bodyW / 2, top, cx + bodyW / 2, math.max(top + 1.5, bot)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CandlePainter old) => old.candles != candles;
}

class AllocationBar extends StatelessWidget {
  const AllocationBar({super.key, required this.rows});
  final List<HoldingValuation> rows;

  @override
  Widget build(BuildContext context) {
    final palette = [
      context.cs.primary,
      const Color(0xFF2563EB),
      const Color(0xFFD97706),
      const Color(0xFF7C3AED),
      const Color(0xFF0891B2),
      const Color(0xFF64748B),
    ];
    final priced = rows.where((r) => (r.weightPct ?? 0) > 0).toList();
    if (priced.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 12,
            child: Row(
              children: [
                for (var i = 0; i < priced.length; i++)
                  Expanded(
                    flex: math.max(1, (priced[i].weightPct! * 10).round()),
                    child: Container(
                      color: palette[i % palette.length],
                      margin: const EdgeInsets.only(right: 1),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            for (var i = 0; i < priced.length && i < 6; i++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: palette[i % palette.length],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${priced[i].holding.symbol} ${Fmt.pct(priced[i].weightPct)}',
                    style: context.tt.bodySmall,
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
