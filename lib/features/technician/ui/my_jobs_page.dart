import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../db/supabase_client.dart';
import '../../../shared/theme/chapa_theme.dart';
import '../../jobs/domain/job.dart';

// Provider para trabajos asignados al técnico logueado
final myAssignedJobsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final userId = supabase.auth.currentUser?.id;
  if (userId == null) return [];
  final data = await supabase
      .from('job_assignments')
      .select('*, jobs(*, cars(plate, brand, model, clients(full_name)))')
      .eq('technician_id', userId)
      .order('assigned_at', ascending: false);
  return (data as List).cast<Map<String, dynamic>>();
});

class MyJobsPage extends ConsumerWidget {
  const MyJobsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignments = ref.watch(myAssignedJobsProvider);
    return Scaffold(
      backgroundColor: ChapaColors.background,
      body: assignments.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e', style: const TextStyle(color: ChapaColors.error))),
        data: (list) => list.isEmpty
            ? const _EmptyAssignments()
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _AssignmentCard(assignment: list[i], ref: ref),
              ),
      ),
    );
  }
}

class _EmptyAssignments extends StatelessWidget {
  const _EmptyAssignments();
  @override
  Widget build(BuildContext context) => const Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.work_off_outlined, size: 64, color: ChapaColors.textMuted),
      SizedBox(height: 12),
      Text('Sin trabajos asignados', style: TextStyle(fontSize: 16, color: ChapaColors.textSecondary)),
    ]),
  );
}

class _AssignmentCard extends StatelessWidget {
  final Map<String, dynamic> assignment;
  final WidgetRef ref;
  const _AssignmentCard({required this.assignment, required this.ref});

  @override
  Widget build(BuildContext context) {
    final job     = assignment['jobs'] as Map<String, dynamic>? ?? {};
    final car     = job['cars'] as Map<String, dynamic>? ?? {};
    final client  = car['clients'] as Map<String, dynamic>? ?? {};
    final status  = JobStatusX.fromString(job['status'] as String? ?? 'pending');
    final isDone  = assignment['completed_at'] != null;

    return Container(
      decoration: BoxDecoration(
        color: ChapaColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDone ? ChapaColors.successBorder : ChapaColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(job['title'] as String? ?? '',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: ChapaColors.textPrimary))),
              _StatusBadge(status: status),
            ]),
            const SizedBox(height: 6),
            if (client['full_name'] != null)
              Row(children: [
                const Icon(Icons.person_outline_rounded, size: 14, color: ChapaColors.textMuted),
                const SizedBox(width: 4),
                Text(client['full_name'] as String, style: const TextStyle(fontSize: 13, color: ChapaColors.textSecondary)),
              ]),
            Row(children: [
              const Icon(Icons.directions_car_outlined, size: 14, color: ChapaColors.textMuted),
              const SizedBox(width: 4),
              Text('${car['brand'] ?? ''} ${car['model'] ?? ''} (${car['plate'] ?? ''})',
                  style: const TextStyle(fontSize: 13, color: ChapaColors.textSecondary)),
            ]),
            if (job['description'] != null) ...[
              const SizedBox(height: 6),
              Text(job['description'] as String,
                  style: const TextStyle(fontSize: 13, color: ChapaColors.textSecondary)),
            ],
            if (assignment['report'] != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: ChapaColors.successLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.notes_rounded, size: 14, color: ChapaColors.success),
                  const SizedBox(width: 6),
                  Expanded(child: Text(assignment['report'] as String,
                      style: const TextStyle(fontSize: 13, color: ChapaColors.success))),
                ]),
              ),
            ],
          ]),
        ),
        if (!isDone)
          Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: ChapaColors.border)),
            ),
            child: TextButton.icon(
              onPressed: () => _showCompleteDialog(context, ref, assignment['id'] as String),
              icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
              label: const Text('Marcar completado'),
              style: TextButton.styleFrom(
                foregroundColor: ChapaColors.success,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                minimumSize: const Size(double.infinity, 0),
                alignment: Alignment.centerLeft,
              ),
            ),
          ),
      ]),
    );
  }

  void _showCompleteDialog(BuildContext context, WidgetRef ref, String assignmentId) {
    final reportCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Completar trabajo', style: TextStyle(fontWeight: FontWeight.w700)),
        content: TextField(
          controller: reportCtrl,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: 'Describí el trabajo realizado...',
            filled: true,
            fillColor: ChapaColors.background,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: ChapaColors.borderMid)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: ChapaColors.borderMid)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(color: ChapaColors.textSecondary))),
          ElevatedButton(
            onPressed: () async {
              await supabase.from('job_assignments').update({
                'completed_at': DateTime.now().toIso8601String(),
                'report': reportCtrl.text.trim().isEmpty ? null : reportCtrl.text.trim(),
              }).eq('id', assignmentId);
              ref.invalidate(myAssignedJobsProvider);
              if (context.mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: ChapaColors.success, foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final JobStatus status;
  const _StatusBadge({required this.status});
  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status) {
      case JobStatus.pending:    color = ChapaColors.statusPending; break;
      case JobStatus.assigned:   color = ChapaColors.statusAssigned; break;
      case JobStatus.inProgress: color = ChapaColors.statusInProgress; break;
      case JobStatus.completed:  color = ChapaColors.statusCompleted; break;
      case JobStatus.paid:       color = ChapaColors.statusPaid; break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
      child: Text(status.label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
    );
  }
}
