import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../db/jobs/jobs_db.dart';
import '../domain/job.dart';

final jobsDbProvider = Provider<JobsDb>((ref) => JobsDb());

final recentJobsProvider = FutureProvider<List<Job>>((ref) {
  return ref.watch(jobsDbProvider).getRecent();
});

class JobNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> create({
    required String carId,
    required String title,
    String? description,
    double? estimatedPrice,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(jobsDbProvider).create(
          carId: carId, title: title,
          description: description, estimatedPrice: estimatedPrice,
        ));
    if (!state.hasError) ref.invalidate(recentJobsProvider);
  }
}

final jobNotifierProvider =
    AsyncNotifierProvider<JobNotifier, void>(JobNotifier.new);
