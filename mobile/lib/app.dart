import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'core/state/app_providers.dart';
import 'core/theme/app_theme.dart';
import 'features/market/home_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/portfolio/portfolio_screen.dart';
import 'features/research/research_screen.dart';
import 'features/screener/screener_screen.dart';
import 'features/settings/more_screen.dart';

class TradeCoreApp extends ConsumerWidget {
  const TradeCoreApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPrefsProvider);
    return MaterialApp(
      title: 'TradeCore',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: prefs.themeMode,
      home: prefs.onboardingDone ? const MainShell() : const OnboardingScreen(),
    );
  }
}

class MainShell extends ConsumerWidget {
  const MainShell({super.key});

  static const _screens = <Widget>[
    HomeScreen(),
    ScreenerScreen(),
    PortfolioScreen(),
    ResearchScreen(),
    MoreScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(navTabProvider);

    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && tab != 0) {
          ref.read(navTabProvider.notifier).go(0);
        }
      },
      child: Scaffold(
        body: IndexedStack(index: tab, children: _screens),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: context.tc.border, width: 1)),
          ),
          child: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) {
              HapticFeedback.selectionClick();
              ref.read(navTabProvider.notifier).go(i);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.search_rounded),
                selectedIcon: Icon(Icons.saved_search_rounded),
                label: 'Discover',
              ),
              NavigationDestination(
                icon: Icon(Icons.account_balance_wallet_outlined),
                selectedIcon: Icon(Icons.account_balance_wallet_rounded),
                label: 'Portfolio',
              ),
              NavigationDestination(
                icon: Icon(Icons.auto_awesome_outlined),
                selectedIcon: Icon(Icons.auto_awesome_rounded),
                label: 'Research',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(Icons.grid_view_rounded),
                label: 'More',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
