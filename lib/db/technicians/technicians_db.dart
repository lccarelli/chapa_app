import 'package:logger/logger.dart';
import '../../features/technicians/domain/technician.dart';
import '../supabase_client.dart';

final _log = Logger();

class TechniciansDb {
  Future<List<Technician>> getAll() async {
    _log.d('[TechniciansDb] getAll');
    final data = await supabase
        .from('technicians')
        .select('*, profiles(full_name, phone)')
        .eq('active', true)
        .order('profiles(full_name)');
    return (data as List).map((e) => Technician.fromJson(e)).toList();
  }

  Future<Technician?> getOwn() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return null;
    _log.d('[TechniciansDb] getOwn userId=$userId');
    final data = await supabase
        .from('technicians')
        .select('*, profiles(full_name, phone)')
        .eq('id', userId)
        .maybeSingle();
    if (data == null) return null;
    return Technician.fromJson(data);
  }

  Future<void> updateProfile({
    required String id,
    String? cbu,
    String? bankName,
    String? specialty,
    String? phone,
  }) async {
    _log.d('[TechniciansDb] updateProfile id=$id');
    await supabase.from('technicians').update({
      if (cbu != null)      'cbu': cbu,
      if (bankName != null) 'bank_name': bankName,
      if (specialty != null) 'specialty': specialty,
    }).eq('id', id);
    if (phone != null) {
      await supabase.from('profiles').update({'phone': phone}).eq('id', id);
    }
  }

  /// Invita un técnico via Edge Function (usa service role en el server).
  Future<void> invite({
    required String email,
    required String fullName,
    String? specialty,
    double? rate,
    String? dni,
  }) async {
    _log.d('[TechniciansDb] invite email=$email');
    final response = await supabase.functions.invoke('invite-technician', body: {
      'email':     email,
      'fullName':  fullName,
      'specialty': specialty,
      'rate':      rate,
      'dni':       dni,
    });
    _log.d('[TechniciansDb] invite response status=${response.status} data=${response.data}');
    if (response.status != 200) {
      final msg = response.data?['error'] ?? 'Error al invitar técnico (${response.status})';
      throw Exception(msg);
    }
  }
}
