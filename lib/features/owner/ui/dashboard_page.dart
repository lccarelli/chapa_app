import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/theme/chapa_theme.dart';
import '../../jobs/providers/job_providers.dart';
import '../../jobs/domain/job.dart';
import '../../technicians/providers/technician_providers.dart';
import '../../clients/providers/client_providers.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobs        = ref.watch(recentJobsProvider).valueOrNull ?? [];
    final technicians = ref.watch(techniciansProvider).valueOrNull ?? [];
    final clients     = ref.watch(clientsProvider).valueOrNull ?? [];

    final active    = jobs.where((j) => j.status == JobStatus.inProgress || j.status == JobStatus.assigned).length;
    final pending   = jobs.where((j) => j.status == JobStatus.pending).length;
    final completed = jobs.where((j) => j.status == JobStatus.completed || j.status == JobStatus.paid).length;

    return Scaffold(
      backgroundColor: ChapaColors.background,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(children: [
            _StatCard(label: 'Activos',     value: '$active',          color: ChapaColors.statusInProgress),
            const SizedBox(width: 8),
            _StatCard(label: 'Pendientes',  value: '$pending',         color: ChapaColors.statusAssigned),
            const SizedBox(width: 8),
            _StatCard(label: 'Completados', value: '$completed',       color: ChapaColors.statusCompleted),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            _StatCard(label: 'Técnicos',   value: '${technicians.length}', color: ChapaColors.defaultTheme.primary),
            const SizedBox(width: 8),
            _StatCard(label: 'Clientes',   value: '${clients.length}',     color: ChapaColors.info),
            const SizedBox(width: 8),
            _StatCard(label: 'Total jobs', value: '${jobs.length}',        color: ChapaColors.textSecondary),
          ]),
          const SizedBox(height: 20),
          const Text('Últimos trabajos',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: ChapaColors.textPrimary)),
          const SizedBox(height: 10),
          if (jobs.isEmpty)
            const Center(child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Sin trabajos aún', style: TextStyle(color: ChapaColors.textMuted)),
            ))
          else
            ...jobs.take(5).map((j) => _RecentJobRow(job: j)),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatCard({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: ChapaColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ChapaColors.border),
      ),
      child: Column(children: [
        Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, color: ChapaColors.textMuted)),
      ]),
    ),
  );
}

class _RecentJobRow extends StatelessWidget {
  final Job job;
  const _RecentJobRow({required this.job});

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(job.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ChapaColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ChapaColors.border),
      ),
      child: Row(children: [
        Container(width: 4, height: 40, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(job.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: ChapaColors.textPrimary)),
          if (job.clientName != null)
            Text(job.clientName!, style: const TextStyle(fontSize: 12, color: ChapaColors.textSecondary)),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
          child: Text(job.status.label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
        ),
      ]),
    );
  }

  Color _statusColor(JobStatus s) {
    switch (s) {
      case JobStatus.pending:    return ChapaColors.statusPending;
      case JobStatus.assigned:   return ChapaColors.statusAssigned;
      case JobStatus.inProgress: return ChapaColors.statusInProgress;
      case JobStatus.completed:  return ChapaColors.statusCompleted;
      case JobStatus.paid:       return ChapaColors.statusPaid;
    }
  }
}
