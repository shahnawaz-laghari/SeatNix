import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../widgets/auth_style.dart';
import '../widgets/localized_text.dart';
import 'home_screen.dart';
import 'map_screen.dart';
import 'settings_screen.dart';

/// The signed-in app shell: Home, live route map and Settings.
class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.authService});

  final AuthService authService;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          HomeScreen(authService: widget.authService),
          MapScreen(
            authService: widget.authService,
            isActive: _selectedIndex == 1,
          ),
          SettingsScreen(authService: widget.authService),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        // Match the deep screen surface while keeping the theme's accent for
        // the selected destination.
        backgroundColor: screenBackground(context),
        surfaceTintColor: Colors.transparent,
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: tr('Home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.map_outlined),
            selectedIcon: const Icon(Icons.map_rounded),
            label: tr('Map'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings_rounded),
            label: tr('Settings'),
          ),
        ],
      ),
    );
  }
}
