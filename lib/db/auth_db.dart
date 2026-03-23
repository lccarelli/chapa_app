import 'package:logger/logger.dart';
import '../features/auth/domain/profile.dart';
import 'supabase_client.dart';

final _log = Logger();

class AuthDb {
  /// Login con email y password.
  Future<void> signIn(String email, String password) async {
    _log.d('[AuthDb] signIn email=$email');
    await supabase.auth.signInWithPassword(email: email, password: password);
  }

  /// Registro de nuevo usuario (solo owner puede crear technicians desde la app).
  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? phone,
  }) async {
    _log.d('[AuthDb] signUp email=$email role=$role');
    await supabase.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'role': role,
        if (phone != null) 'phone': phone,
      },
    );
  }

  /// Cierra sesión.
  Future<void> signOut() async {
    _log.d('[AuthDb] signOut');
    await supabase.auth.signOut();
  }

  /// Obtiene el perfil del usuario logueado.
  Future<Profile?> getProfile(String userId) async {
    _log.d('[AuthDb] getProfile userId=$userId');
    try {
      final data = await supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
      _log.d('[AuthDb] getProfile result=$data');
      if (data == null) return null;
      return Profile.fromJson(data);
    } catch (e) {
      _log.e('[AuthDb] getProfile ERROR', error: e);
      rethrow;
    }
  }
}
