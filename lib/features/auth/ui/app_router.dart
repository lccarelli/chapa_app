import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../db/supabase_client.dart';
import '../providers/auth_providers.dart';
import 'login_page.dart';
import '../../owner/ui/owner_shell.dart';
import '../../technician/ui/technician_shell.dart';

/// Router raíz: decide qué mostrar según el estado de auth y el rol.
class AppRouter extends ConsumerWidget {
  const AppRouter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    if (user == null) return const LoginPage();

    final profile = ref.watch(profileProvider);
    return profile.when(
      loading: () => const Scaffold(
        backgroundColor: Color(0xFFF8FAFC),
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) {
        debugPrint('[AppRouter] profileProvider error: $e');
        return const LoginPage();
      },
      data: (p) {
        if (p == null) return const LoginPage();
        if (p.isOwner) return const OwnerShell();
        return const TechnicianShell();
      },
    );
  }
}
