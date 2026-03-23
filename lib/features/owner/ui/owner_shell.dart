import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/theme/chapa_theme.dart';
import '../../auth/providers/auth_providers.dart';
import '../../clients/ui/clients_page.dart';
import '../../jobs/ui/jobs_page.dart';
import '../../technicians/ui/technicians_page.dart';
import 'dashboard_page.dart';

class OwnerShell extends ConsumerStatefulWidget {
  const OwnerShell({super.key});
  @override
  ConsumerState<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends ConsumerState<OwnerShell> {
  int _currentIndex = 0;

  static const _titles = ['Inicio', 'Trabajos', 'Técnicos', 'Clientes', 'Pagos'];
  static const _icons  = [
    Icons.home_rounded,
    Icons.work_rounded,
    Icons.engineering_rounded,
    Icons.people_rounded,
    Icons.payments_rounded,
  ];

  static const _pages = [
    DashboardPage(),
    JobsPage(),
    TechniciansPage(),
    ClientsPage(),
    _PagosPlaceholder(),
  ];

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

class _PagosPlaceholder extends StatelessWidget {
  const _PagosPlaceholder();
  @override
  Widget build(BuildContext context) => const Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.payments_outlined, size: 64, color: ChapaColors.textMuted),
      SizedBox(height: 12),
      Text('Pagos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: ChapaColors.textPrimary)),
      SizedBox(height: 4),
      Text('Próximamente', style: TextStyle(fontSize: 14, color: ChapaColors.textSecondary)),
    ]),
  );
}
