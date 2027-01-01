import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/tab_preferences.dart';
import 'home/home_screen.dart';
import 'search/search_screen.dart';
import 'organizations/organization_list_screen.dart';
import 'experience/add_experience_screen.dart';
import 'profile/profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.tabPreferences});

  /// Tests can pass their own storage.
  final TabPreferences? tabPreferences;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late final TabPreferences _tabs = widget.tabPreferences ?? TabPreferences();
  int _index = 0;
  bool _tabChosen = false;

  final List<Widget> _pages = const [
    HomeScreen(),
    SearchScreen(),
    OrganizationListScreen(),
    AddExperienceScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    unawaited(_restoreTab());
  }

  Future<void> _restoreTab() async {
    final uid = context.read<AuthProvider>().uid;
    if (uid == null) return;

    final saved = await _tabs.load(uid, tabCount: _pages.length);
    // A tap during loading is newer than the saved tab.
    if (!mounted || saved == null || _tabChosen) return;
    setState(() => _index = saved);
  }

  void _selectTab(int index) {
    _tabChosen = true;
    setState(() => _index = index);

    final uid = context.read<AuthProvider>().uid;
    if (uid != null) unawaited(_tabs.save(uid, index));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: _selectTab,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
          BottomNavigationBarItem(icon: Icon(Icons.business_outlined), label: 'Organizations'),
          BottomNavigationBarItem(icon: Icon(Icons.add_circle_outline), label: 'Add'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}
