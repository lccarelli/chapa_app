import 'package:logger/logger.dart';
import '../../features/clients/domain/client.dart';
import '../../features/clients/domain/car.dart';
import '../supabase_client.dart';

final _log = Logger();

class ClientsDb {
  Future<List<Client>> getAll() async {
    _log.d('[ClientsDb] getAll');
    final data = await supabase
        .from('clients')
        .select()
        .order('full_name');
    return (data as List).map((e) => Client.fromJson(e)).toList();
  }

  Future<Client> create({
    required String fullName,
    String? phone,
    String? email,
    String? dni,
    String? notes,
  }) async {
    _log.d('[ClientsDb] create fullName=$fullName');
    final data = await supabase.from('clients').insert({
      'full_name': fullName,
      'phone':     phone,
      'email':     email,
      'dni':       dni,
      'notes':     notes,
    }).select().single();
    return Client.fromJson(data);
  }

  Future<List<Car>> getCarsForClient(String clientId) async {
    _log.d('[ClientsDb] getCarsForClient clientId=$clientId');
    final data = await supabase
        .from('cars')
        .select()
        .eq('client_id', clientId)
        .order('created_at');
    return (data as List).map((e) => Car.fromJson(e)).toList();
  }

  Future<Car> createCar({
    required String clientId,
    required String plate,
    required String brand,
    required String model,
    int? year,
    String? color,
  }) async {
    _log.d('[ClientsDb] createCar plate=$plate');
    final data = await supabase.from('cars').insert({
      'client_id': clientId,
      'plate':     plate.toUpperCase(),
      'brand':     brand,
      'model':     model,
      'year':      year,
      'color':     color,
    }).select().single();
    return Car.fromJson(data);
  }
}
