import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../shared/theme/chapa_theme.dart';
import '../../clients/domain/car.dart';
import '../../clients/domain/client.dart';
import '../../clients/providers/client_providers.dart';
import '../domain/job.dart';
import '../providers/job_providers.dart';

class JobsPage extends ConsumerStatefulWidget {
  const JobsPage({super.key});
  @override
  ConsumerState<JobsPage> createState() => _JobsPageState();
}

class _JobsPageState extends ConsumerState<JobsPage> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final jobs = ref.watch(recentJobsProvider);
    return Scaffold(
      backgroundColor: ChapaColors.background,
      body: jobs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e', style: const TextStyle(color: ChapaColors.error))),
        data: (list) => CustomScrollView(slivers: [
          SliverToBoxAdapter(child: _buildCalendar(list)),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            sliver: list.isEmpty
                ? const SliverToBoxAdapter(child: _EmptyJobs())
                : SliverList(delegate: SliverChildBuilderDelegate(
                    (_, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _JobCard(job: list[i]),
                    ),
                    childCount: list.length,
                  )),
          ),
        ]),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const _CreateJobSheet(),
        ),
        backgroundColor: ChapaColors.defaultTheme.primary,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
    );
  }

  Widget _buildCalendar(List<Job> jobs) {
    final eventDays = {for (final j in jobs) DateTime(j.createdAt.year, j.createdAt.month, j.createdAt.day): true};
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ChapaColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ChapaColors.border),
      ),
      child: TableCalendar(
        firstDay: DateTime.now().subtract(const Duration(days: 365)),
        lastDay: DateTime.now().add(const Duration(days: 365)),
        focusedDay: _focusedDay,
        selectedDayPredicate: (d) => isSameDay(_selectedDay, d),
        onDaySelected: (selected, focused) =>
            setState(() { _selectedDay = selected; _focusedDay = focused; }),
        eventLoader: (day) => eventDays.containsKey(DateTime(day.year, day.month, day.day)) ? [true] : [],
        calendarFormat: CalendarFormat.twoWeeks,
        headerStyle: const HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: ChapaColors.textPrimary),
          leftChevronIcon: Icon(Icons.chevron_left_rounded, color: ChapaColors.textSecondary),
          rightChevronIcon: Icon(Icons.chevron_right_rounded, color: ChapaColors.textSecondary),
        ),
        calendarStyle: CalendarStyle(
          todayDecoration: BoxDecoration(color: ChapaColors.defaultTheme.primaryLight, shape: BoxShape.circle),
          todayTextStyle: TextStyle(color: ChapaColors.defaultTheme.primary, fontWeight: FontWeight.w700),
          selectedDecoration: BoxDecoration(color: ChapaColors.defaultTheme.primary, shape: BoxShape.circle),
          selectedTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          markerDecoration: BoxDecoration(color: ChapaColors.defaultTheme.primary, shape: BoxShape.circle),
          defaultTextStyle: const TextStyle(color: ChapaColors.textPrimary),
          weekendTextStyle: const TextStyle(color: ChapaColors.textSecondary),
          outsideTextStyle: const TextStyle(color: ChapaColors.textMuted),
        ),
      ),
    );
  }
}

class _EmptyJobs extends StatelessWidget {
  const _EmptyJobs();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 32),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.work_off_outlined, size: 64, color: ChapaColors.textMuted),
      SizedBox(height: 12),
      Text('Sin trabajos aún', style: TextStyle(fontSize: 16, color: ChapaColors.textSecondary)),
      Text('Tocá + para crear el primero', style: TextStyle(fontSize: 13, color: ChapaColors.textMuted)),
    ]),
  );
}

class _JobCard extends StatelessWidget {
  final Job job;
  const _JobCard({required this.job});

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(job.status);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ChapaColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ChapaColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(job.title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: ChapaColors.textPrimary))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
            child: Text(job.status.label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: statusColor)),
          ),
        ]),
        if (job.clientName != null) ...[
          const SizedBox(height: 6),
          Row(children: [
            const Icon(Icons.person_outline_rounded, size: 14, color: ChapaColors.textMuted),
            const SizedBox(width: 4),
            Text(job.clientName!, style: const TextStyle(fontSize: 13, color: ChapaColors.textSecondary)),
          ]),
        ],
        if (job.carDisplay != null) ...[
          const SizedBox(height: 2),
          Row(children: [
            const Icon(Icons.directions_car_outlined, size: 14, color: ChapaColors.textMuted),
            const SizedBox(width: 4),
            Text(job.carDisplay!, style: const TextStyle(fontSize: 13, color: ChapaColors.textSecondary)),
          ]),
        ],
        if (job.technicianName != null) ...[
          const SizedBox(height: 2),
          Row(children: [
            const Icon(Icons.engineering_outlined, size: 14, color: ChapaColors.textMuted),
            const SizedBox(width: 4),
            Text(job.technicianName!, style: const TextStyle(fontSize: 13, color: ChapaColors.textSecondary)),
          ]),
        ],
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

// ─── Create Job Sheet ────────────────────────────────────────────────────────

class _CreateJobSheet extends ConsumerStatefulWidget {
  const _CreateJobSheet();
  @override
  ConsumerState<_CreateJobSheet> createState() => _CreateJobSheetState();
}

class _CreateJobSheetState extends ConsumerState<_CreateJobSheet> {
  final _formKey    = GlobalKey<FormState>();
  final _titleCtrl  = TextEditingController();
  final _descCtrl   = TextEditingController();
  final _priceCtrl  = TextEditingController();

  Client? _selectedClient;
  Car? _selectedCar;
  bool _creatingClient = false;

  // New client fields
  final _newClientNameCtrl  = TextEditingController();
  final _newClientPhoneCtrl = TextEditingController();
  // New car fields
  final _newCarPlateCtrl = TextEditingController();
  final _newCarBrandCtrl = TextEditingController();
  final _newCarModelCtrl = TextEditingController();

  bool get _canSubmit => _selectedCar != null || _creatingClient;

  @override
  void dispose() {
    _titleCtrl.dispose(); _descCtrl.dispose(); _priceCtrl.dispose();
    _newClientNameCtrl.dispose(); _newClientPhoneCtrl.dispose();
    _newCarPlateCtrl.dispose(); _newCarBrandCtrl.dispose(); _newCarModelCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    String? carId = _selectedCar?.id;

    // Si está creando nuevo cliente + auto
    if (_creatingClient) {
      final client = await ref.read(clientNotifierProvider.notifier).create(
        fullName: _newClientNameCtrl.text.trim(),
        phone: _newClientPhoneCtrl.text.trim().isEmpty ? null : _newClientPhoneCtrl.text.trim(),
      );
      if (client == null || !mounted) return;
      final car = await ref.read(clientNotifierProvider.notifier).createCar(
        clientId: client.id,
        plate:    _newCarPlateCtrl.text.trim(),
        brand:    _newCarBrandCtrl.text.trim(),
        model:    _newCarModelCtrl.text.trim(),
      );
      if (car == null || !mounted) return;
      carId = car.id;
    }

    if (carId == null) return;

    await ref.read(jobNotifierProvider.notifier).create(
      carId:          carId,
      title:          _titleCtrl.text.trim(),
      description:    _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
      estimatedPrice: double.tryParse(_priceCtrl.text),
    );

    if (!mounted) return;
    if (!ref.read(jobNotifierProvider).hasError) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(jobNotifierProvider).isLoading ||
        ref.watch(clientNotifierProvider).isLoading;
    final clients = ref.watch(clientsProvider).valueOrNull ?? [];

    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      maxChildSize: 0.97,
      minChildSize: 0.5,
      builder: (_, controller) => Container(
        decoration: const BoxDecoration(
          color: ChapaColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(children: [
          const SizedBox(height: 12),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: ChapaColors.borderMid, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          const Text('Nuevo trabajo', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: ChapaColors.textPrimary)),
          const Divider(height: 24),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(controller: controller, padding: const EdgeInsets.fromLTRB(24, 0, 24, 40), children: [
                // Trabajo
                const _SectionLabel('Detalle del trabajo'),
                const SizedBox(height: 8),
                _field(_titleCtrl, 'Título (ej: Reparación puerta)', required: true),
                const SizedBox(height: 12),
                _field(_descCtrl, 'Descripción', maxLines: 3),
                const SizedBox(height: 12),
                _field(_priceCtrl, 'Precio estimado (\$)', keyboardType: TextInputType.number),
                const SizedBox(height: 20),

                // Cliente
                const _SectionLabel('Cliente'),
                const SizedBox(height: 8),
                if (!_creatingClient) ...[
                  DropdownButtonFormField<Client>(
                    value: _selectedClient,
                    hint: const Text('Seleccionar cliente', style: TextStyle(color: ChapaColors.textMuted)),
                    decoration: _dropdownDeco(),
                    items: clients.map((c) => DropdownMenuItem(value: c, child: Text(c.fullName))).toList(),
                    onChanged: (c) => setState(() { _selectedClient = c; _selectedCar = null; }),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => setState(() { _creatingClient = true; _selectedClient = null; _selectedCar = null; }),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('Nuevo cliente'),
                    style: TextButton.styleFrom(foregroundColor: ChapaColors.defaultTheme.primary),
                  ),
                ] else ...[
                  _field(_newClientNameCtrl, 'Nombre del cliente', required: true),
                  const SizedBox(height: 12),
                  _field(_newClientPhoneCtrl, 'Teléfono', keyboardType: TextInputType.phone),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => setState(() { _creatingClient = false; }),
                    icon: const Icon(Icons.arrow_back_rounded, size: 16),
                    label: const Text('Seleccionar existente'),
                    style: TextButton.styleFrom(foregroundColor: ChapaColors.textSecondary),
                  ),
                ],

                // Auto (si hay cliente seleccionado)
                if (_selectedClient != null) ...[
                  const SizedBox(height: 20),
                  const _SectionLabel('Auto'),
                  const SizedBox(height: 8),
                  _CarSelector(client: _selectedClient!, onCarSelected: (car) => setState(() => _selectedCar = car)),
                ],

                // Auto nuevo (si está creando cliente)
                if (_creatingClient) ...[
                  const SizedBox(height: 20),
                  const _SectionLabel('Auto'),
                  const SizedBox(height: 8),
                  _field(_newCarPlateCtrl, 'Patente', required: true,
                      textCapitalization: TextCapitalization.characters),
                  const SizedBox(height: 12),
                  _field(_newCarBrandCtrl, 'Marca', required: true),
                  const SizedBox(height: 12),
                  _field(_newCarModelCtrl, 'Modelo', required: true),
                ],

                const SizedBox(height: 24),
                SizedBox(
                  height: 52, width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (isLoading || !_canSubmit) ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ChapaColors.defaultTheme.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: isLoading
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                        : const Text('Crear trabajo', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label, {
    TextInputType keyboardType = TextInputType.text,
    bool required = false, int maxLines = 1,
    TextCapitalization textCapitalization = TextCapitalization.sentences,
  }) => TextFormField(
    controller: ctrl,
    keyboardType: keyboardType,
    maxLines: maxLines,
    textCapitalization: textCapitalization,
    validator: required ? (v) => (v?.trim().isEmpty ?? true) ? 'Requerido' : null : null,
    style: const TextStyle(fontSize: 15, color: ChapaColors.textPrimary),
    decoration: InputDecoration(
      labelText: label,
      filled: true, fillColor: ChapaColors.surface,
      labelStyle: const TextStyle(fontSize: 13, color: ChapaColors.textSecondary),
      border:        OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ChapaColors.borderMid)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ChapaColors.borderMid)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: ChapaColors.defaultTheme.primary, width: 2)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
  );

  InputDecoration _dropdownDeco() => InputDecoration(
    filled: true, fillColor: ChapaColors.surface,
    border:        OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ChapaColors.borderMid)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ChapaColors.borderMid)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: ChapaColors.defaultTheme.primary, width: 2)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  );
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: ChapaColors.textSecondary));
}

class _CarSelector extends ConsumerStatefulWidget {
  final Client client;
  final void Function(Car car) onCarSelected;
  const _CarSelector({required this.client, required this.onCarSelected});
  @override
  ConsumerState<_CarSelector> createState() => _CarSelectorState();
}

class _CarSelectorState extends ConsumerState<_CarSelector> {
  Car? _selected;

  @override
  Widget build(BuildContext context) {
    final cars = ref.watch(clientCarsProvider(widget.client.id)).valueOrNull ?? [];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (cars.isNotEmpty)
        DropdownButtonFormField<Car>(
          value: _selected,
          hint: const Text('Seleccionar auto', style: TextStyle(color: ChapaColors.textMuted)),
          decoration: InputDecoration(
            filled: true, fillColor: ChapaColors.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ChapaColors.borderMid)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ChapaColors.borderMid)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
          items: cars.map((c) => DropdownMenuItem(value: c, child: Text(c.display))).toList(),
          onChanged: (c) { setState(() => _selected = c); if (c != null) widget.onCarSelected(c); },
        )
      else
        Text('Este cliente no tiene autos registrados', style: const TextStyle(fontSize: 13, color: ChapaColors.textMuted)),
    ]);
  }
}
