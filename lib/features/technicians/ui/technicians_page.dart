import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/theme/chapa_theme.dart';
import '../domain/technician.dart';
import '../providers/technician_providers.dart';

class TechniciansPage extends ConsumerWidget {
  const TechniciansPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final technicians = ref.watch(techniciansProvider);
    return Scaffold(
      backgroundColor: ChapaColors.background,
      body: technicians.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e', style: const TextStyle(color: ChapaColors.error))),
        data: (list) => list.isEmpty
            ? _buildEmpty()
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _TechnicianCard(technician: list[i]),
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateSheet(context, ref),
        backgroundColor: ChapaColors.defaultTheme.primary,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
    );
  }

  Widget _buildEmpty() => const Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.engineering_rounded, size: 64, color: ChapaColors.textMuted),
          SizedBox(height: 12),
          Text('Sin técnicos aún', style: TextStyle(fontSize: 16, color: ChapaColors.textSecondary)),
          Text('Tocá + para agregar', style: TextStyle(fontSize: 13, color: ChapaColors.textMuted)),
        ]),
      );

  void _showCreateSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CreateTechnicianSheet(),
    );
  }
}

class _TechnicianCard extends StatelessWidget {
  final Technician technician;
  const _TechnicianCard({required this.technician});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ChapaColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ChapaColors.border),
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: ChapaColors.defaultTheme.primaryLight,
          child: Text(technician.initials,
              style: TextStyle(fontWeight: FontWeight.w700, color: ChapaColors.defaultTheme.primary)),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(technician.fullName,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: ChapaColors.textPrimary)),
          if (technician.specialty != null)
            Text(technician.specialty!,
                style: const TextStyle(fontSize: 13, color: ChapaColors.textSecondary)),
          if (technician.phone != null)
            Text(technician.phone!,
                style: const TextStyle(fontSize: 12, color: ChapaColors.textMuted)),
        ])),
        if (technician.rate != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: ChapaColors.defaultTheme.primaryLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text('\$${technician.rate!.toStringAsFixed(0)}',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: ChapaColors.defaultTheme.primary)),
          ),
      ]),
    );
  }
}

class _CreateTechnicianSheet extends ConsumerStatefulWidget {
  const _CreateTechnicianSheet();
  @override
  ConsumerState<_CreateTechnicianSheet> createState() => _CreateTechnicianSheetState();
}

class _CreateTechnicianSheetState extends ConsumerState<_CreateTechnicianSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl      = TextEditingController();
  final _emailCtrl     = TextEditingController();
  final _specialtyCtrl = TextEditingController();
  final _rateCtrl      = TextEditingController();
  final _dniCtrl       = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose(); _emailCtrl.dispose();
    _specialtyCtrl.dispose(); _rateCtrl.dispose(); _dniCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(technicianNotifierProvider.notifier).invite(
      email:     _emailCtrl.text.trim(),
      fullName:  _nameCtrl.text.trim(),
      specialty: _specialtyCtrl.text.trim().isEmpty ? null : _specialtyCtrl.text.trim(),
      rate:      double.tryParse(_rateCtrl.text),
      dni:       _dniCtrl.text.trim().isEmpty ? null : _dniCtrl.text.trim(),
    );
    final err = ref.read(technicianNotifierProvider).error;
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(err.toString()), backgroundColor: ChapaColors.error));
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(technicianNotifierProvider).isLoading;
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      maxChildSize: 0.95,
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
          const Text('Invitar técnico', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: ChapaColors.textPrimary)),
          const SizedBox(height: 16),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(controller: controller, padding: const EdgeInsets.fromLTRB(24, 0, 24, 40), children: [
                _field(_nameCtrl,  'Nombre completo', required: true),
                const SizedBox(height: 12),
                _field(_emailCtrl, 'Email', keyboardType: TextInputType.emailAddress, required: true,
                    autocorrect: false, textCapitalization: TextCapitalization.none,
                    validator: (v) => (v?.contains('@') ?? false) ? null : 'Email inválido'),
                const SizedBox(height: 12),
                _field(_specialtyCtrl,'Especialidad (ej: Chapa, Pintura)'),
                const SizedBox(height: 12),
                _field(_rateCtrl,     'Tarifa por trabajo (\$)', keyboardType: TextInputType.number),
                const SizedBox(height: 12),
                _field(_dniCtrl,      'DNI', keyboardType: TextInputType.number),
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ChapaColors.defaultTheme.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: isLoading
                        ? const SizedBox(width: 22, height: 22,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                        : const Text('Crear técnico', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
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
    bool obscure = false, bool required = false,
    bool autocorrect = true,
    TextCapitalization textCapitalization = TextCapitalization.sentences,
    String? Function(String?)? validator,
  }) => TextFormField(
    controller: ctrl,
    keyboardType: keyboardType,
    obscureText: obscure,
    autocorrect: autocorrect,
    textCapitalization: textCapitalization,
    validator: validator ?? (required ? (v) => (v?.trim().isEmpty ?? true) ? 'Requerido' : null : null),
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
}
