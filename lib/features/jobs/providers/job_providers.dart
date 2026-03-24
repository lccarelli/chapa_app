import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../db/jobs/jobs_db.dart';
import '../domain/job.dart';

final jobsDbProvider = Provider<JobsDb>((ref) => JobsDb());

/// Lista de trabajos recientes — se invalida cada vez que se crea un nuevo trabajo.
final recentJobsProvider = FutureProvider<List<Job>>((ref) {
  return ref.watch(jobsDbProvider).fetchRecentJobs();
});

class JobNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> createJob({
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
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(jobsDbProvider).createJob(
      carId:            carId,
      title:            title,
      description:      description,
      estimatedPrice:   estimatedPrice,
      appointmentAt:    appointmentAt,
      workType:         workType,
      affectedZones:    affectedZones,
      isInsuranceClaim: isInsuranceClaim,
      priority:         priority,
      estimatedDelivery: estimatedDelivery,
    ));
    if (!state.hasError) ref.invalidate(recentJobsProvider);
  }
}

final jobNotifierProvider =
    AsyncNotifierProvider<JobNotifier, void>(JobNotifier.new);
