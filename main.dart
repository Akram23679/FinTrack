// ─────────────────────────────────────────────────────────────────────────────
// main.dart
// Entry point of the FinTrack app
// First file Flutter runs when app opens
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'theme/app_theme.dart';
import 'store/app_store.dart';
import 'screens/home_screen.dart';
import 'screens/history_screen.dart';
import 'screens/add_screen.dart';
import 'screens/stats_screen.dart';

// ── main() ───────────────────────────────────────────────────────────────────
// First function Flutter calls when app opens
// async because we need to wait for Hive to load data
void main() async {

  // Required before any async work in main()
  WidgetsFlutterBinding.ensureInitialized();

  // Make status bar transparent — looks cleaner
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor:           Colors.transparent,
      statusBarIconBrightness:  Brightness.dark,
    ),
  );

  // Lock app to portrait mode only
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Create the single AppStore instance
  // This is shared across ALL screens
  final store = AppStore();

  // Load all saved transactions from phone storage
  // This MUST finish before app launches
  await store.init();

  // Launch the app and pass store to it
  runApp(FinTrackApp(store: store));
}

// ── FinTrackApp ───────────────────────────────────────────────────────────────
// Root widget — sets up MaterialApp with our theme
// store is passed down to all screens from here
class FinTrackApp extends StatelessWidget {
  final AppStore store;

  const FinTrackApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // App name shown in recent apps / task switcher
      title: 'FinTrack',

      // Remove debug banner in top right corner
      debugShowCheckedModeBanner: false,

      // Apply our custom theme from app_theme.dart
      theme: AppTheme.theme,

      // Start with MainShell (bottom navigation)
      home: MainShell(store: store),
    );
  }
}

// ── MainShell ─────────────────────────────────────────────────────────────────
// Controls which screen is shown based on bottom nav selection
// Uses IndexedStack so screens are NOT destroyed when switching tabs
// — this means History scroll position is remembered, etc.
class MainShell extends StatefulWidget {
  final AppStore store;

  const MainShell({super.key, required this.store});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {

  // Currently selected tab index
  // 0 = Home, 1 = History, 2 = Add, 3 = Stats
  int _currentIndex = 0;

  // Navigate to a tab by index
  void _goTo(int index) => setState(() => _currentIndex = index);

  @override
  Widget build(BuildContext context) {

    // All 4 screens — created once and kept alive
    // IndexedStack shows only the active one
    final screens = [
      HomeScreen(
        store:    widget.store,
        onAddTap: () => _goTo(2), // FAB navigates to Add tab
      ),
      HistoryScreen(store: widget.store),
      AddScreen(
        store:   widget.store,
        onSaved: () => _goTo(0), // after save → go to Home
      ),
      StatsScreen(store: widget.store),
    ];

    return Scaffold(
      // IndexedStack keeps all screens alive in memory
      // Much better than PageView which destroys screens
      body: IndexedStack(
        index:    _currentIndex,
        children: screens,
      ),

      // Floating + button — shows on all tabs except Add
      floatingActionButton: _currentIndex != 2
          ? FloatingActionButton(
              onPressed:       () => _goTo(2),
              backgroundColor: AppTheme.primary,
              elevation:       4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.add,
                color: Colors.white,
                size:  28,
              ),
            )
          : null,

      // Bottom navigation bar
      bottomNavigationBar: _NavBar(
        currentIndex: _currentIndex,
        onTap:        _goTo,
      ),
    );
  }
}

// ── _NavBar ───────────────────────────────────────────────────────────────────
// Custom bottom navigation bar
// 4 tabs: Home, History, Add, Stats
class _NavBar extends StatelessWidget {
  final int                currentIndex;
  final ValueChanged<int>  onTap;

  const _NavBar({
    required this.currentIndex,
    required this.onTap,
  });

  // Nav items: (unselected icon, selected icon, label)
  static const _items = [
    (Icons.grid_view_outlined,     Icons.grid_view_rounded,    'Home'),
    (Icons.receipt_long_outlined,  Icons.receipt_long_rounded, 'History'),
    (Icons.add_circle_outline,     Icons.add_circle_rounded,   'Add'),
    (Icons.bar_chart_outlined,     Icons.bar_chart_rounded,    'Stats'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color:  Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _items.asMap().entries.map((entry) {
              final index    = entry.key;
              final item     = entry.value;
              final selected = currentIndex == index;

              return GestureDetector(
                onTap:     () => onTap(index),
                behavior:  HitTestBehavior.opaque,
                child: SizedBox(
                  width: 70,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Animated highlight behind icon
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical:   5,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppTheme.primary.withValues(alpha: 0.1)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          selected ? item.$2 : item.$1,
                          size:  22,
                          color: selected
                              ? AppTheme.primary
                              : AppTheme.textLight,
                        ),
                      ),
                      const SizedBox(height: 3),
                      // Tab label
                      Text(
                        item.$3,
                        style: GoogleFonts.dmSans(
                          fontSize:   10,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: selected
                              ? AppTheme.primary
                              : AppTheme.textLight,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}