import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:couple_mt/core/models/app_user.dart';
import 'package:couple_mt/features/admin/presentation/admin_control_screen.dart';
import 'package:couple_mt/features/chat/presentation/chat_screen.dart';
import 'package:couple_mt/features/home/presentation/home_screen.dart';
import 'package:couple_mt/features/location/presentation/location_screen.dart';
import 'package:couple_mt/features/media_vault/presentation/media_vault_screen.dart';
import 'package:couple_mt/features/notes/presentation/notes_screen.dart';
import 'package:couple_mt/features/settings/presentation/settings_screen.dart';

class MainNavigationShell extends ConsumerStatefulWidget {
  const MainNavigationShell({super.key, required this.currentUser});

  final AppUser currentUser;

  @override
  ConsumerState<MainNavigationShell> createState() =>
      _MainNavigationShellState();
}

class _MainNavigationShellState extends ConsumerState<MainNavigationShell> {
  int _selectedIndex = 0;

  static const _titles = <String>[
    'Couple MT',
    'Private Chat',
    'Notes & Memories',
    'Live Map',
    'Media Vault',
  ];

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(currentUser: widget.currentUser),
      ),
    );
  }

  void _openAdminCenter() {
    if (!widget.currentUser.isAdmin) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminControlScreen(currentUser: widget.currentUser),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeScreen(currentUser: widget.currentUser),
      const ChatScreen(),
      const NotesScreen(),
      const LocationScreen(),
      const MediaVaultScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _titles[_selectedIndex],
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (widget.currentUser.isAdmin)
            IconButton(
              tooltip: 'Admin Control Center',
              onPressed: _openAdminCenter,
              icon: const Icon(Icons.admin_panel_settings_rounded),
            ),
          IconButton(
            tooltip: 'Settings',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: pages,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.favorite_outline_rounded),
            selectedIcon: Icon(Icons.favorite_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: Icon(Icons.chat_bubble_rounded),
            label: 'Chat',
          ),
          NavigationDestination(
            icon: Icon(Icons.sticky_note_2_outlined),
            selectedIcon: Icon(Icons.sticky_note_2_rounded),
            label: 'Notes',
          ),
          NavigationDestination(
            icon: Icon(Icons.location_on_outlined),
            selectedIcon: Icon(Icons.location_on_rounded),
            label: 'Location',
          ),
          NavigationDestination(
            icon: Icon(Icons.photo_library_outlined),
            selectedIcon: Icon(Icons.photo_library_rounded),
            label: 'Vault',
          ),
        ],
      ),
    );
  }
}
