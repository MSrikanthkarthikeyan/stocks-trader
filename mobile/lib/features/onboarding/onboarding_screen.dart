import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.cs;
    final tc = context.tc;

    Widget row(IconData icon, String title, String body) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: cs.primary, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.tt.titleSmall?.copyWith(fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(body, style: context.tt.bodySmall?.copyWith(fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        );

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: (constraints.maxHeight - 40).clamp(0, double.infinity)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: cs.primary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.show_chart_rounded, color: Colors.white, size: 30),
                      ),
                      const SizedBox(height: 20),
                      Text('TradeCore', style: context.tt.headlineMedium?.copyWith(fontSize: 32)),
                      const SizedBox(height: 6),
                      Text(
                        'Indian equity research, manual portfolio tracking & paper trading companion.',
                        style: context.tt.bodyMedium?.copyWith(color: tc.muted),
                      ),
                      const SizedBox(height: 24),
                      row(
                        Icons.schedule_rounded,
                        'Delayed & honest market data',
                        'Quotes from the optional backend are delayed 1\u20133\u00A0minutes. Stale, offline, and demo states are always labeled.',
                      ),
                      row(
                        Icons.shield_outlined,
                        'Private & local by default',
                        'Holdings, watchlists, paper trades, and CSV backtests stay inside this device sandbox. No account required.',
                      ),
                      row(
                        Icons.school_outlined,
                        'Research & paper-only',
                        'No broker connection and no real-money orders. Outputs are informational, never personalized investment advice.',
                      ),
                      row(
                        Icons.auto_awesome_outlined,
                        'Optional AI gateway',
                        'Gemini keys remain server-side only. All core tracking and backtesting work offline without AI.',
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => ref.read(appPrefsProvider.notifier).completeOnboarding(),
                          child: const Text('Get started'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () {
                            ref.read(marketProvider.notifier).loadDemoFixtures();
                            ref.read(appPrefsProvider.notifier).completeOnboarding();
                          },
                          child: const Text('Explore with Demo fixtures'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
