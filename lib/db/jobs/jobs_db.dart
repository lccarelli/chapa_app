import 'package:logger/logger.dart';
import '../../features/jobs/domain/job.dart';
import '../supabase_client.dart';

final _log = Logger();

class JobsDb {
  Future<List<Job>> getRecent({int limit = 20}) async {
    _log.d('[JobsDb] getRecent');
    final data = await supabase
        .from('jobs')
        .select('''
          *,
          cars(plate, brand, model, clients(full_name)),
          job_assignments(technicians(full_name))
        ''')
        .order('created_at', ascending: false)
        .limit(limit);
    return (data as List).map((e) => Job.fromJson(e)).toList();
  }

  Future<Job> create({
    required String carId,
    required String title,
    String? description,
    double? estimatedPrice,
  }) async {
    _log.d('[JobsDb] create title=$title carId=$carId');
    final data = await supabase.from('jobs').insert({
      'car_id':          carId,
      'title':           title,
      'description':     description,
      'estimated_price': estimatedPrice,
      'status':          'pending',
    }).select('''
      *,
      cars(plate, brand, model, clients(full_name)),
      job_assignments(technicians(full_name))
    ''').single();
    return Job.fromJson(data);
  }
}
