import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../db/auth_db.dart';
import '../../../db/supabase_client.dart';
import '../domain/profile.dart';

final authDbProvider = Provider<AuthDb>((ref) => AuthDb());

/// Perfil del usuario logueado.
final profileProvider = FutureProvider<Profile?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  return ref.read(authDbProvider).getProfile(user.id);
});

/// Notifier para acciones de auth (login, logout).
class AuthNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> signIn(String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(authDbProvider).signIn(email, password),
    );
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(authDbProvider).signOut(),
    );
  }
}

final authNotifierProvider =
    AsyncNotifierProvider<AuthNotifier, void>(AuthNotifier.new);
