import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../db/clients/clients_db.dart';
import '../domain/client.dart';
import '../domain/car.dart';

final clientsDbProvider = Provider<ClientsDb>((ref) => ClientsDb());

final clientsProvider = FutureProvider<List<Client>>((ref) {
  return ref.watch(clientsDbProvider).getAll();
});

final clientCarsProvider = FutureProvider.family<List<Car>, String>((ref, clientId) {
  return ref.watch(clientsDbProvider).getCarsForClient(clientId);
});

class ClientNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<Client?> create({
    required String fullName,
    String? phone,
    String? email,
    String? dni,
    String? notes,
  }) async {
    state = const AsyncLoading();
    Client? result;
    state = await AsyncValue.guard(() async {
      result = await ref.read(clientsDbProvider).create(
            fullName: fullName, phone: phone, email: email, dni: dni, notes: notes);
    });
    if (!state.hasError) ref.invalidate(clientsProvider);
    return result;
  }

  Future<Car?> createCar({
    required String clientId,
    required String plate,
    required String brand,
    required String model,
    int? year,
    String? color,
  }) async {
    state = const AsyncLoading();
    Car? result;
    state = await AsyncValue.guard(() async {
      result = await ref.read(clientsDbProvider).createCar(
            clientId: clientId, plate: plate, brand: brand,
            model: model, year: year, color: color);
    });
    if (!state.hasError) ref.invalidate(clientCarsProvider(clientId));
    return result;
  }
}

final clientNotifierProvider =
    AsyncNotifierProvider<ClientNotifier, void>(ClientNotifier.new);
