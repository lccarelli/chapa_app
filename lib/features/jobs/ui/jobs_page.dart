import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../shared/theme/chapa_theme.dart';
import '../../clients/domain/car.dart';
import '../../clients/domain/client.dart';
import '../../clients/providers/client_providers.dart';
import '../domain/job.dart';
import '../providers/job_providers.dart';

// ─── Página principal de trabajos ─────────────────────────────────────────────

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
                ? const SliverToBoxAdapter(child: _EmptyJobsMessage())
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
    final daysWithJobs = {
      for (final job in jobs)
        DateTime(job.createdAt.year, job.createdAt.month, job.createdAt.day): true,
    };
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
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        onDaySelected: (selected, focused) =>
            setState(() { _selectedDay = selected; _focusedDay = focused; }),
        eventLoader: (day) =>
            daysWithJobs.containsKey(DateTime(day.year, day.month, day.day)) ? [true] : [],
        calendarFormat: CalendarFormat.twoWeeks,
        headerStyle: const HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: ChapaColors.textPrimary),
          leftChevronIcon:  Icon(Icons.chevron_left_rounded,  color: ChapaColors.textSecondary),
          rightChevronIcon: Icon(Icons.chevron_right_rounded, color: ChapaColors.textSecondary),
        ),
        calendarStyle: CalendarStyle(
          todayDecoration:    BoxDecoration(color: ChapaColors.defaultTheme.primaryLight, shape: BoxShape.circle),
          todayTextStyle:     TextStyle(color: ChapaColors.defaultTheme.primary, fontWeight: FontWeight.w700),
          selectedDecoration: BoxDecoration(color: ChapaColors.defaultTheme.primary, shape: BoxShape.circle),
          selectedTextStyle:  const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          markerDecoration:   BoxDecoration(color: ChapaColors.defaultTheme.primary, shape: BoxShape.circle),
          defaultTextStyle:   const TextStyle(color: ChapaColors.textPrimary),
          weekendTextStyle:   const TextStyle(color: ChapaColors.textSecondary),
          outsideTextStyle:   const TextStyle(color: ChapaColors.textMuted),
        ),
      ),
    );
  }
}

// ─── Estado vacío ─────────────────────────────────────────────────────────────

class _EmptyJobsMessage extends StatelessWidget {
  const _EmptyJobsMessage();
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

// ─── Card de trabajo en el listado ────────────────────────────────────────────

class _JobCard extends StatelessWidget {
  final Job job;
  const _JobCard({required this.job});

  @override
  Widget build(BuildContext context) {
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
          if (job.priority == JobPriority.urgente)
            Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: ChapaColors.errorLight, borderRadius: BorderRadius.circular(6)),
              child: const Text('Urgente', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: ChapaColors.error)),
            ),
          _StatusBadge(status: job.status),
        ]),
        if (job.workType != null) ...[
          const SizedBox(height: 4),
          Text(job.workType!.label, style: const TextStyle(fontSize: 12, color: ChapaColors.textMuted)),
        ],
        if (job.clientName != null) ...[
          const SizedBox(height: 6),
          _InfoRow(icon: Icons.person_outline_rounded, text: job.clientName!),
        ],
        if (job.vehicleDisplay != null)
          _InfoRow(icon: Icons.directions_car_outlined, text: job.vehicleDisplay!),
        if (job.assignedTechnicianName != null)
          _InfoRow(icon: Icons.engineering_outlined, text: job.assignedTechnicianName!),
        if (job.appointmentAt != null) ...[
          const SizedBox(height: 4),
          _InfoRow(
            icon: Icons.calendar_today_outlined,
            text: 'Cita: ${DateFormat('dd/MM/yyyy HH:mm').format(job.appointmentAt!)}',
          ),
        ],
        if (job.isInsuranceClaim) ...[
          const SizedBox(height: 4),
          _InfoRow(icon: Icons.shield_outlined, text: 'Siniestro de seguro', color: ChapaColors.info),
        ],
      ]),
    );
  }


}

class _StatusBadge extends StatelessWidget {
  final JobStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = _colorForStatus(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
      child: Text(status.label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
    );
  }

  Color _colorForStatus(JobStatus s) {
    switch (s) {
      case JobStatus.pending:    return ChapaColors.statusPending;
      case JobStatus.assigned:   return ChapaColors.statusAssigned;
      case JobStatus.inProgress: return ChapaColors.statusInProgress;
      case JobStatus.completed:  return ChapaColors.statusCompleted;
      case JobStatus.paid:       return ChapaColors.statusPaid;
    }
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const _InfoRow({required this.icon, required this.text, this.color = ChapaColors.textSecondary});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Row(children: [
      Icon(icon, size: 14, color: ChapaColors.textMuted),
      const SizedBox(width: 4),
      Expanded(child: Text(text, style: TextStyle(fontSize: 13, color: color))),
    ]),
  );
}

// ─── Formulario: Crear nuevo trabajo ─────────────────────────────────────────

class _CreateJobSheet extends ConsumerStatefulWidget {
  const _CreateJobSheet();
  @override
  ConsumerState<_CreateJobSheet> createState() => _CreateJobSheetState();
}

class _CreateJobSheetState extends ConsumerState<_CreateJobSheet> {
  final _formKey   = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl  = TextEditingController();
  final _priceCtrl = TextEditingController();

  // Tipo de trabajo
  WorkType? _selectedWorkType;

  // Cita y entrega
  DateTime? _appointmentDate;
  TimeOfDay? _appointmentTime;
  DateTime? _estimatedDelivery;

  // Prioridad y siniestro
  bool _isUrgent         = false;
  bool _isInsuranceClaim = false;

  // Zonas afectadas del vehículo
  final Set<VehicleZone> _selectedZones = {};

  // Cliente y auto
  Client? _selectedClient;
  Car?    _selectedCar;
  bool    _creatingNewClient = false;

  // Campos para cliente nuevo
  final _newClientNameCtrl  = TextEditingController();
  final _newClientPhoneCtrl = TextEditingController();
  // Campos para auto nuevo
  final _newCarPlateCtrl = TextEditingController();
  final _newCarBrandCtrl = TextEditingController();
  final _newCarModelCtrl = TextEditingController();

  bool get _canSubmit => _selectedCar != null || _creatingNewClient;

  DateTime? get _fullAppointmentDateTime {
    if (_appointmentDate == null) return null;
    final time = _appointmentTime ?? const TimeOfDay(hour: 9, minute: 0);
    return DateTime(
      _appointmentDate!.year, _appointmentDate!.month, _appointmentDate!.day,
      time.hour, time.minute,
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose(); _descCtrl.dispose(); _priceCtrl.dispose();
    _newClientNameCtrl.dispose(); _newClientPhoneCtrl.dispose();
    _newCarPlateCtrl.dispose(); _newCarBrandCtrl.dispose(); _newCarModelCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAppointmentDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _appointmentDate = picked);
  }

  Future<void> _pickAppointmentTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _appointmentTime ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked != null) setState(() => _appointmentTime = picked);
  }

  Future<void> _pickEstimatedDelivery() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _appointmentDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _estimatedDelivery = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    String? carId = _selectedCar?.id;

    if (_creatingNewClient) {
      final newClient = await ref.read(clientNotifierProvider.notifier).create(
        fullName: _newClientNameCtrl.text.trim(),
        phone: _newClientPhoneCtrl.text.trim().isEmpty ? null : _newClientPhoneCtrl.text.trim(),
      );
      if (newClient == null || !mounted) return;
      final newCar = await ref.read(clientNotifierProvider.notifier).createCar(
        clientId: newClient.id,
        plate:    _newCarPlateCtrl.text.trim(),
        brand:    _newCarBrandCtrl.text.trim(),
        model:    _newCarModelCtrl.text.trim(),
      );
      if (newCar == null || !mounted) return;
      carId = newCar.id;
    }

    if (carId == null) return;

    await ref.read(jobNotifierProvider.notifier).createJob(
      carId:            carId,
      title:            _titleCtrl.text.trim(),
      description:      _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
      estimatedPrice:   double.tryParse(_priceCtrl.text),
      appointmentAt:    _fullAppointmentDateTime,
      workType:         _selectedWorkType?.value,
      affectedZones:    _selectedZones.map((z) => z.value).toList(),
      isInsuranceClaim: _isInsuranceClaim,
      priority:         _isUrgent ? 'urgente' : 'normal',
      estimatedDelivery: _estimatedDelivery,
    );

    if (!mounted) return;
    if (!ref.read(jobNotifierProvider).hasError) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(jobNotifierProvider).isLoading ||
        ref.watch(clientNotifierProvider).isLoading;
    final allClients = ref.watch(clientsProvider).valueOrNull ?? [];

    return DraggableScrollableSheet(
      initialChildSize: 0.95,
      maxChildSize: 0.97,
      minChildSize: 0.5,
      builder: (_, scrollController) => Container(
        decoration: const BoxDecoration(
          color: ChapaColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(children: [
          const SizedBox(height: 12),
          Container(width: 40, height: 4,
              decoration: BoxDecoration(color: ChapaColors.borderMid, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          const Text('Nuevo trabajo',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: ChapaColors.textPrimary)),
          const Divider(height: 24),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                children: [

                  // ── Sección: Tipo de trabajo ──────────────────────────────
                  _SectionLabel('Tipo de trabajo'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8, runSpacing: 8,
                    children: WorkType.values.map((type) {
                      final isSelected = _selectedWorkType == type;
                      return ChoiceChip(
                        label: Text(type.label),
                        selected: isSelected,
                        onSelected: (_) => setState(() =>
                          _selectedWorkType = isSelected ? null : type),
                        selectedColor: ChapaColors.defaultTheme.primaryLight,
                        labelStyle: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? ChapaColors.defaultTheme.primary
                              : ChapaColors.textSecondary,
                        ),
                        side: BorderSide(
                          color: isSelected
                              ? ChapaColors.defaultTheme.primary
                              : ChapaColors.borderMid,
                        ),
                        backgroundColor: ChapaColors.surface,
                        showCheckmark: false,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  // ── Sección: Detalle del trabajo ──────────────────────────
                  _SectionLabel('Detalle del trabajo'),
                  const SizedBox(height: 8),
                  _textField(_titleCtrl, 'Título (ej: Abolladuras puerta trasera izq.)', required: true),
                  const SizedBox(height: 12),
                  _textField(_descCtrl, 'Descripción detallada del daño', maxLines: 3),
                  const SizedBox(height: 20),

                  // ── Sección: Zonas afectadas ──────────────────────────────
                  _SectionLabel('Zonas del vehículo afectadas'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8, runSpacing: 8,
                    children: VehicleZone.values.map((zone) {
                      final isSelected = _selectedZones.contains(zone);
                      return FilterChip(
                        label: Text(zone.label),
                        selected: isSelected,
                        onSelected: (selected) => setState(() =>
                          selected ? _selectedZones.add(zone) : _selectedZones.remove(zone)),
                        selectedColor: ChapaColors.warningLight,
                        checkmarkColor: ChapaColors.warning,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          color: isSelected ? ChapaColors.warning : ChapaColors.textSecondary,
                        ),
                        side: BorderSide(
                          color: isSelected ? ChapaColors.warningBorder : ChapaColors.borderMid,
                        ),
                        backgroundColor: ChapaColors.surface,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  // ── Sección: Cita ─────────────────────────────────────────
                  _SectionLabel('Cita con el cliente'),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: _DateButton(
                        label: _appointmentDate != null
                            ? DateFormat('dd/MM/yyyy').format(_appointmentDate!)
                            : 'Fecha de cita',
                        icon: Icons.calendar_today_outlined,
                        onTap: _pickAppointmentDate,
                        hasValue: _appointmentDate != null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _DateButton(
                        label: _appointmentTime != null
                            ? _appointmentTime!.format(context)
                            : 'Hora',
                        icon: Icons.access_time_rounded,
                        onTap: _pickAppointmentTime,
                        hasValue: _appointmentTime != null,
                      ),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  _DateButton(
                    label: _estimatedDelivery != null
                        ? 'Entrega est.: ${DateFormat('dd/MM/yyyy').format(_estimatedDelivery!)}'
                        : 'Fecha estimada de entrega',
                    icon: Icons.event_available_outlined,
                    onTap: _pickEstimatedDelivery,
                    hasValue: _estimatedDelivery != null,
                  ),
                  const SizedBox(height: 20),

                  // ── Sección: Prioridad y siniestro ────────────────────────
                  _SectionLabel('Opciones'),
                  const SizedBox(height: 8),
                  _SwitchRow(
                    label: 'Urgente',
                    subtitle: 'Se marca en rojo en el listado',
                    value: _isUrgent,
                    onChanged: (v) => setState(() => _isUrgent = v),
                    activeColor: ChapaColors.error,
                  ),
                  const SizedBox(height: 8),
                  _SwitchRow(
                    label: 'Siniestro de seguro',
                    subtitle: 'El trabajo está cubierto por una aseguradora',
                    value: _isInsuranceClaim,
                    onChanged: (v) => setState(() => _isInsuranceClaim = v),
                    activeColor: ChapaColors.info,
                  ),
                  const SizedBox(height: 20),

                  // ── Sección: Precio estimado ──────────────────────────────
                  _SectionLabel('Precio estimado'),
                  const SizedBox(height: 8),
                  _textField(_priceCtrl, 'Precio estimado (\$)',
                      keyboardType: TextInputType.number),
                  const SizedBox(height: 20),

                  // ── Sección: Cliente ──────────────────────────────────────
                  _SectionLabel('Cliente'),
                  const SizedBox(height: 8),
                  if (!_creatingNewClient) ...[
                    DropdownButtonFormField<Client>(
                      value: _selectedClient,
                      hint: const Text('Seleccionar cliente', style: TextStyle(color: ChapaColors.textMuted)),
                      decoration: _dropdownDecoration(),
                      items: allClients.map((c) =>
                          DropdownMenuItem(value: c, child: Text(c.fullName))).toList(),
                      onChanged: (c) => setState(() { _selectedClient = c; _selectedCar = null; }),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => setState(() {
                        _creatingNewClient = true;
                        _selectedClient = null;
                        _selectedCar = null;
                      }),
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('Nuevo cliente'),
                      style: TextButton.styleFrom(foregroundColor: ChapaColors.defaultTheme.primary),
                    ),
                  ] else ...[
                    _textField(_newClientNameCtrl, 'Nombre del cliente', required: true),
                    const SizedBox(height: 12),
                    _textField(_newClientPhoneCtrl, 'Teléfono', keyboardType: TextInputType.phone),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => setState(() => _creatingNewClient = false),
                      icon: const Icon(Icons.arrow_back_rounded, size: 16),
                      label: const Text('Seleccionar existente'),
                      style: TextButton.styleFrom(foregroundColor: ChapaColors.textSecondary),
                    ),
                  ],

                  // ── Auto del cliente seleccionado ─────────────────────────
                  if (_selectedClient != null) ...[
                    const SizedBox(height: 20),
                    _SectionLabel('Vehículo'),
                    const SizedBox(height: 8),
                    _VehicleSelector(
                      client: _selectedClient!,
                      onVehicleSelected: (car) => setState(() => _selectedCar = car),
                    ),
                  ],

                  // ── Auto nuevo (cuando se crea cliente nuevo) ──────────────
                  if (_creatingNewClient) ...[
                    const SizedBox(height: 20),
                    _SectionLabel('Vehículo'),
                    const SizedBox(height: 8),
                    _textField(_newCarPlateCtrl, 'Patente', required: true,
                        textCapitalization: TextCapitalization.characters),
                    const SizedBox(height: 12),
                    _textField(_newCarBrandCtrl, 'Marca', required: true),
                    const SizedBox(height: 12),
                    _textField(_newCarModelCtrl, 'Modelo', required: true),
                  ],

                  // ── Botón crear ───────────────────────────────────────────
                  const SizedBox(height: 28),
                  SizedBox(
                    height: 52, width: double.infinity,
                    child: ElevatedButton(
                      onPressed: (isLoading || !_canSubmit) ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ChapaColors.defaultTheme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                        disabledBackgroundColor: ChapaColors.borderStrong,
                      ),
                      child: isLoading
                          ? const SizedBox(width: 22, height: 22,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                          : const Text('Crear trabajo',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _textField(
    TextEditingController ctrl,
    String label, {
    TextInputType keyboardType = TextInputType.text,
    bool required = false,
    int maxLines = 1,
    TextCapitalization textCapitalization = TextCapitalization.sentences,
  }) =>
      TextFormField(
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

  InputDecoration _dropdownDecoration() => InputDecoration(
    filled: true, fillColor: ChapaColors.surface,
    border:        OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ChapaColors.borderMid)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ChapaColors.borderMid)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: ChapaColors.defaultTheme.primary, width: 2)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  );
}

// ─── Widgets auxiliares del formulario ───────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: ChapaColors.textSecondary));
}

class _DateButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool hasValue;
  const _DateButton({required this.label, required this.icon, required this.onTap, required this.hasValue});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: ChapaColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasValue ? ChapaColors.defaultTheme.primary : ChapaColors.borderMid,
          width: hasValue ? 2 : 1,
        ),
      ),
      child: Row(children: [
        Icon(icon, size: 16,
            color: hasValue ? ChapaColors.defaultTheme.primary : ChapaColors.textMuted),
        const SizedBox(width: 8),
        Expanded(child: Text(label,
            style: TextStyle(
              fontSize: 13,
              color: hasValue ? ChapaColors.textPrimary : ChapaColors.textMuted,
            ))),
      ]),
    ),
  );
}

class _SwitchRow extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color activeColor;
  const _SwitchRow({
    required this.label, required this.subtitle,
    required this.value, required this.onChanged, required this.activeColor,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: ChapaColors.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: ChapaColors.borderMid),
    ),
    child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: ChapaColors.textPrimary)),
        Text(subtitle, style: const TextStyle(fontSize: 12, color: ChapaColors.textMuted)),
      ])),
      Switch(value: value, onChanged: onChanged, activeThumbColor: activeColor),
    ]),
  );
}

class _VehicleSelector extends ConsumerStatefulWidget {
  final Client client;
  final void Function(Car car) onVehicleSelected;
  const _VehicleSelector({required this.client, required this.onVehicleSelected});
  @override
  ConsumerState<_VehicleSelector> createState() => _VehicleSelectorState();
}

class _VehicleSelectorState extends ConsumerState<_VehicleSelector> {
  Car? _selectedVehicle;

  @override
  Widget build(BuildContext context) {
    final vehicles = ref.watch(clientCarsProvider(widget.client.id)).valueOrNull ?? [];
    if (vehicles.isEmpty) {
      return const Text('Este cliente no tiene vehículos registrados',
          style: TextStyle(fontSize: 13, color: ChapaColors.textMuted));
    }
    return DropdownButtonFormField<Car>(
      value: _selectedVehicle,
      hint: const Text('Seleccionar vehículo', style: TextStyle(color: ChapaColors.textMuted)),
      decoration: InputDecoration(
        filled: true, fillColor: ChapaColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ChapaColors.borderMid)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ChapaColors.borderMid)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      items: vehicles.map((v) =>
          DropdownMenuItem(value: v, child: Text(v.display))).toList(),
      onChanged: (v) {
        setState(() => _selectedVehicle = v);
        if (v != null) widget.onVehicleSelected(v);
      },
    );
  }
}
