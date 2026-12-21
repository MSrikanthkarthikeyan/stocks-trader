import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/config/app_config.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../simulation/backtest_screen.dart';
import '../simulation/journal_screen.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPrefsProvider);
    final market = ref.watch(marketProvider);
    final tc = context.tc;

    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Text('TOOLS', style: context.tt.labelSmall),
          const SizedBox(height: 6),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.edit_note_rounded),
                  title: const Text('Paper Trade Journal'),
                  subtitle: const Text('Virtual sizing & simulated ledger'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const JournalScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.candlestick_chart_outlined),
                  title: const Text('Analysis & Backtest Lab'),
                  subtitle: const Text('Local OHLCV CSV indicators & EMA crossover'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const BacktestScreen()),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          Text('PREFERENCES', style: context.tt.labelSmall),
          const SizedBox(height: 6),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: const Text('Appearance'),
                  subtitle: Text(switch (prefs.themeMode) {
                    ThemeMode.light => 'Light (warm neutral)',
                    ThemeMode.dark => 'Dark (slate ink)',
                    ThemeMode.system => 'Match system',
                  }),
                  onTap: () => _pickTheme(context, ref, prefs.themeMode),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.visibility_off_outlined),
                  title: const Text('Mask rupee amounts'),
                  subtitle: const Text('Hide portfolio & paper P&L totals'),
                  value: prefs.privacyMasked,
                  onChanged: (_) => ref.read(appPrefsProvider.notifier).togglePrivacyMask(),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.science_outlined),
                  title: const Text('Demo market fixtures'),
                  subtitle: const Text('Static illustrative data (not live NSE)'),
                  value: market.isDemo,
                  onChanged: (v) {
                    if (v) {
                      ref.read(marketProvider.notifier).loadDemoFixtures();
                    } else {
                      ref.read(marketProvider.notifier).clearDemoFixtures();
                    }
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          Text('BACKEND & POLICY', style: context.tt.labelSmall),
          const SizedBox(height: 6),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.dns_outlined),
                  title: const Text('Backend endpoint'),
                  subtitle: Text(
                    prefs.apiBaseUrl.isEmpty ? 'Not configured (offline local mode)' : prefs.apiBaseUrl,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.edit_outlined, size: 18),
                  onTap: () => _editBackendUrl(context, ref, prefs.apiBaseUrl),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.gavel_outlined),
                  title: const Text('Distribution policy mode'),
                  subtitle: Text(prefs.policyMode.label),
                  onTap: () => _pickPolicy(context, ref, prefs.policyMode),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          Text('LOCAL DATA & BACKUP', style: context.tt.labelSmall),
          const SizedBox(height: 6),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.ios_share_rounded),
                  title: const Text('Export local backup (JSON)'),
                  subtitle: const Text('Holdings, watchlist, risk settings & paper trades'),
                  onTap: () => _exportBackup(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.download_rounded),
                  title: const Text('Import backup (JSON)'),
                  subtitle: const Text('Preview counts & skip duplicates safely'),
                  onTap: () => _importBackup(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.delete_forever_outlined, color: tc.loss),
                  title: Text('Clear all local data', style: TextStyle(color: tc.loss)),
                  subtitle: const Text('Permanently wipes this device sandbox only'),
                  onTap: () => _confirmWipe(context, ref),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          Text('ABOUT & DISCLOSURES', style: context.tt.labelSmall),
          const SizedBox(height: 6),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FutureBuilder<PackageInfo>(
                    future: PackageInfo.fromPlatform(),
                    builder: (_, snap) {
                      final info = snap.data;
                      return Text(
                        info != null
                            ? 'TradeCore v${info.version} (${info.buildNumber})'
                            : 'TradeCore',
                        style: context.tt.titleSmall,
                      );
                    },
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'No broker integration. No order placement. NSE CM data (when connected) is delayed 1–3 minutes. '
                    'This app is for research, learning, and paper trading only — not personalized investment advice.',
                    style: context.tt.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _pickTheme(BuildContext context, WidgetRef ref, ThemeMode current) {
    showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Appearance'),
        children: [
          RadioGroup<ThemeMode>(
            groupValue: current,
            onChanged: (v) {
              if (v != null) ref.read(appPrefsProvider.notifier).setThemeMode(v);
              Navigator.pop(ctx);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final mode in ThemeMode.values)
                  RadioListTile<ThemeMode>(
                    value: mode,
                    title: Text(switch (mode) {
                      ThemeMode.system => 'System default',
                      ThemeMode.light => 'Light',
                      ThemeMode.dark => 'Dark',
                    }),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _pickPolicy(BuildContext context, WidgetRef ref, DataPolicyMode current) {
    showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Data policy mode'),
        children: [
          RadioGroup<DataPolicyMode>(
            groupValue: current,
            onChanged: (v) {
              if (v != null) ref.read(appPrefsProvider.notifier).setPolicyMode(v);
              Navigator.pop(ctx);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final mode in DataPolicyMode.values)
                  RadioListTile<DataPolicyMode>(
                    value: mode,
                    title: Text(mode.label),
                    subtitle: Text(
                      mode == DataPolicyMode.publicEducational
                          ? 'Hides directional BUY/SELL/HOLD labels.'
                          : 'Private authorized research only.',
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _editBackendUrl(BuildContext context, WidgetRef ref, String current) {
    final ctrl = TextEditingController(text: current);
    String? error;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Backend endpoint'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppConfig.isRelease
                    ? 'HTTPS URL required in release builds. Leave blank for offline local mode.'
                    : 'HTTPS URL (or http://10.0.2.2:8000 for local emulator dev).',
                style: context.tt.bodySmall,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  hintText: 'https://your-backend.example.com',
                  errorText: error,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                final raw = ctrl.text.trim();
                if (raw.isEmpty) {
                  ref.read(appPrefsProvider.notifier).setApiBaseUrl('');
                  Navigator.pop(ctx);
                  return;
                }
                final valid = AppConfig.validateBaseUrl(
                  raw,
                  allowCleartextLocal: !AppConfig.isRelease,
                );
                if (valid == null) {
                  setState(() => error = 'Enter a valid HTTPS URL.');
                  return;
                }
                ref.read(appPrefsProvider.notifier).setApiBaseUrl(valid);
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportBackup(BuildContext context, WidgetRef ref) async {
    try {
      final json = ref.read(localDbProvider).exportBackupJson();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/tradecore_backup.json');
      await file.writeAsString(json);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'TradeCore local backup (JSON)',
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<void> _importBackup(BuildContext context, WidgetRef ref) async {
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (picked.isEmpty || picked.single.path == null) return;
      final raw = await File(picked.single.path!).readAsString();
      final db = ref.read(localDbProvider);
      final preview = db.previewImport(raw);
      if (!context.mounted) return;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Preview import'),
          content: Text(
            'New holdings: ${preview.newHoldings} (${preview.duplicateHoldings} existing skipped)\n'
            'New watchlist: ${preview.newWatchlist} (${preview.duplicateWatchlist} existing skipped)\n'
            'Paper trades scanned: ${preview.newTrades}\n\n'
            'Existing records are preserved unless overwritten.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Import')),
          ],
        ),
      );
      if (confirm == true) {
        db.applyImport(preview, overwriteDuplicates: false);
        ref.read(holdingsProvider.notifier).reload();
        ref.read(watchlistProvider.notifier).reload();
        ref.read(paperTradesProvider.notifier).reload();
        ref.read(riskSettingsProvider.notifier).reload();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Backup imported safely.')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e')),
        );
      }
    }
  }

  void _confirmWipe(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear all local data?'),
        content: const Text(
          'This permanently deletes all holdings, watchlist symbols, paper trades, and cached quotes stored in this app sandbox.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: context.tc.loss),
            onPressed: () {
              ref.read(localDbProvider).wipeAllLocalData();
              ref.read(holdingsProvider.notifier).reload();
              ref.read(watchlistProvider.notifier).reload();
              ref.read(paperTradesProvider.notifier).reload();
              ref.read(riskSettingsProvider.notifier).reload();
              ref.read(marketProvider.notifier).clearDemoFixtures();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Local sandbox cleared.')),
              );
            },
            child: const Text('Delete all'),
          ),
        ],
      ),
    );
  }
}
