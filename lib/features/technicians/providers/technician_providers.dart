import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../db/technicians/technicians_db.dart';
import '../domain/technician.dart';

final techniciansDbProvider = Provider<TechniciansDb>((ref) => TechniciansDb());

final techniciansProvider = FutureProvider<List<Technician>>((ref) {
  return ref.watch(techniciansDbProvider).getAll();
});

final ownTechnicianProvider = FutureProvider<Technician?>((ref) {
  return ref.watch(techniciansDbProvider).getOwn();
});

class TechnicianNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> invite({
    required String email,
    required String fullName,
    String? specialty,
    double? rate,
    String? dni,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(techniciansDbProvider).invite(
          email: email, fullName: fullName,
          specialty: specialty, rate: rate, dni: dni,
        ));
    if (!state.hasError) ref.invalidate(techniciansProvider);
  }

  Future<void> updateProfile({
    required String id,
    String? cbu,
    String? bankName,
    String? specialty,
    String? phone,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(techniciansDbProvider).updateProfile(
          id: id, cbu: cbu, bankName: bankName, specialty: specialty, phone: phone,
        ));
    if (!state.hasError) ref.invalidate(ownTechnicianProvider);
  }
}

final technicianNotifierProvider =
    AsyncNotifierProvider<TechnicianNotifier, void>(TechnicianNotifier.new);
