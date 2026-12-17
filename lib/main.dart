// ─────────────────────────────────────────────────────────────────────────────
// main.dart
// Entry point of the FinTrack app
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/stats_screen.dart';
import 'store/app_store.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor:          Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Load all saved data before the first frame
  final store = AppStore();
  await store.init();

  runApp(FinTrackApp(store: store));
}

// ── FinTrackApp ───────────────────────────────────────────────────────────────
class FinTrackApp extends StatelessWidget {
  final AppStore store;
  const FinTrackApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FinTrack',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: MainShell(store: store),
    );
  }
}

// ── MainShell ─────────────────────────────────────────────────────────────────
// 3-tab shell: Overview · History · Stats.
// Adding a transaction opens a full-screen page from each tab's "Add" button.
//
// Tabs live in a PageView, so you can swipe between them:
//   Overview ←swipe→ History ←swipe→ Stats
// Swiping on a transaction row still deletes it (the row's gesture wins);
// swiping anywhere else changes the page.
class MainShell extends StatefulWidget {
  final AppStore store;
  const MainShell({super.key, required this.store});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _historyTab = 1;

  final _pageController = PageController();
  int _currentIndex = 0;

  // Each tab is kept alive so scroll position and search text survive swipes
  late final List<Widget> _screens = [
    _KeepAlive(child: HomeScreen(store: widget.store, onViewAll: () => _goTo(_historyTab))),
    _KeepAlive(child: HistoryScreen(store: widget.store)),
    _KeepAlive(child: StatsScreen(store: widget.store)),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // Nav bar tap / "View all" → slide to the page
  void _goTo(int index) {
    if (index == _currentIndex) return;
    final distance = (index - _currentIndex).abs();
    _pageController.animateToPage(
      index,
      duration: Duration(milliseconds: 220 + 80 * (distance - 1)),
      curve: Curves.easeOutCubic,
    );
  }

  // Fires for both swipes and nav taps
  void _onPageChanged(int index) {
    FocusManager.instance.primaryFocus?.unfocus(); // close keyboard
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        children: _screens,
      ),
      bottomNavigationBar: _NavBar(currentIndex: _currentIndex, onTap: _goTo),
    );
  }
}

// ── _KeepAlive ────────────────────────────────────────────────────────────────
// Stops PageView from disposing off-screen tabs
class _KeepAlive extends StatefulWidget {
  final Widget child;
  const _KeepAlive({required this.child});

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context); // required by the mixin
    return widget.child;
  }
}

// ── _NavBar ───────────────────────────────────────────────────────────────────
class _NavBar extends StatelessWidget {
  final int               currentIndex;
  final ValueChanged<int> onTap;

  const _NavBar({required this.currentIndex, required this.onTap});

  // (outlined icon, filled icon, label)
  static const _items = [
    (Icons.home_outlined,     Icons.home,     'Overview'),
    (Icons.list_alt_outlined, Icons.list_alt, 'History'),
    (Icons.bar_chart_outlined, Icons.bar_chart, 'Stats'),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border(top: BorderSide(color: AppTheme.borderSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutterMd),
            child: Row(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(
                    child: _NavItem(
                      icon:     currentIndex == i ? _items[i].$2 : _items[i].$1,
                      label:    _items[i].$3,
                      selected: currentIndex == i,
                      onTap:    () => onTap(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData     icon;
  final String       label;
  final bool         selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppTheme.primary : AppTheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        highlightShape: BoxShape.rectangle,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: AppTheme.gutterXs),
            Text(label, style: AppTheme.labelSm.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}