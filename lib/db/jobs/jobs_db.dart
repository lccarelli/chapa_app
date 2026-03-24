import 'package:logger/logger.dart';
import '../../features/jobs/domain/job.dart';
import '../supabase_client.dart';

final _log = Logger();

/// Query de joins que usamos en todos los selects de jobs.
/// - cars → para mostrar patente, marca, modelo del vehículo
/// - cars.clients → para mostrar el nombre del cliente
/// - job_assignments → para saber qué técnico está asignado
/// - job_assignments.technicians.profiles → full_name vive en profiles, no en technicians
const _jobSelectQuery = '''
  *,
  cars(plate, brand, model, clients(full_name)),
  job_assignments(technicians(profiles(full_name)))
''';

class JobsDb {
  /// Trae los trabajos más recientes, con cliente, vehículo y técnico asignado.
  Future<List<Job>> fetchRecentJobs({int limit = 20}) async {
    _log.d('[JobsDb] fetchRecentJobs limit=$limit');
    final rows = await supabase
        .from('jobs')
        .select(_jobSelectQuery)
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map(Job.fromJson).toList();
  }

  /// Crea un nuevo trabajo y devuelve el registro completo con sus relaciones.
  Future<Job> createJob({
    required String carId,
    required String title,
    String? description,
    double? estimatedPrice,
    DateTime? appointmentAt,
    String? workType,
    List<String>? affectedZones,
    bool isInsuranceClaim = false,
    String priority = 'normal',
    DateTime? estimatedDelivery,
  }) async {
    _log.d('[JobsDb] createJob title=$title carId=$carId workType=$workType');
    final row = await supabase.from('jobs').insert({
      'car_id':             carId,
      'title':              title,
      'description':        description,
      'estimated_price':    estimatedPrice,
      'status':             'pending',
      'appointment_at':     appointmentAt?.toIso8601String(),
      'work_type':          workType,
      'affected_zones':     affectedZones,
      'is_insurance_claim': isInsuranceClaim,
      'priority':           priority,
      'estimated_delivery': estimatedDelivery?.toIso8601String().split('T').first,
    }).select(_jobSelectQuery).single();
    return Job.fromJson(row);
  }
}
