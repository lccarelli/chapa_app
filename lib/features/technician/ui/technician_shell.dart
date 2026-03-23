import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/theme/chapa_theme.dart';
import '../../auth/providers/auth_providers.dart';
import 'my_jobs_page.dart';
import 'my_profile_page.dart';

class TechnicianShell extends ConsumerStatefulWidget {
  const TechnicianShell({super.key});
  @override
  ConsumerState<TechnicianShell> createState() => _TechnicianShellState();
}

class _TechnicianShellState extends ConsumerState<TechnicianShell> {
  int _currentIndex = 0;

  static const _titles = ['Mis trabajos', 'Mi perfil'];
  static const _icons  = [Icons.work_rounded, Icons.person_rounded];
  static const _pages  = [MyJobsPage(), MyProfilePage()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ChapaColors.background,
      appBar: AppBar(
        backgroundColor: ChapaColors.surface,
        elevation: 0,
        title: Text(_titles[_currentIndex],
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: ChapaColors.textPrimary)),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: ChapaColors.textSecondary),
            onPressed: () => ref.read(authNotifierProvider.notifier).signOut(),
          ),
        ],
      ),
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        backgroundColor: ChapaColors.surface,
        indicatorColor: ChapaColors.defaultTheme.primaryLight,
        destinations: List.generate(_titles.length, (i) => NavigationDestination(
          icon: Icon(_icons[i], color: ChapaColors.textMuted),
          selectedIcon: Icon(_icons[i], color: ChapaColors.defaultTheme.primary),
          label: _titles[i],
        )),
      ),
    );
  }
}
