import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../db/supabase_client.dart';
import '../../../shared/theme/chapa_theme.dart';
import '../../auth/providers/auth_providers.dart';
import '../../technicians/providers/technician_providers.dart';

class MyProfilePage extends ConsumerStatefulWidget {
  const MyProfilePage({super.key});
  @override
  ConsumerState<MyProfilePage> createState() => _MyProfilePageState();
}

class _MyProfilePageState extends ConsumerState<MyProfilePage> {
  final _formKey      = GlobalKey<FormState>();
  final _phoneCtrl    = TextEditingController();
  final _specialtyCtrl = TextEditingController();
  final _cbuCtrl      = TextEditingController();
  final _bankCtrl     = TextEditingController();
  bool _loaded = false;

  @override
  void dispose() {
    _phoneCtrl.dispose(); _specialtyCtrl.dispose();
    _cbuCtrl.dispose(); _bankCtrl.dispose();
    super.dispose();
  }

  void _loadData() {
    if (_loaded) return;
    final tech = ref.read(ownTechnicianProvider).valueOrNull;
    if (tech != null) {
      _phoneCtrl.text     = tech.phone ?? '';
      _specialtyCtrl.text = tech.specialty ?? '';
      _cbuCtrl.text       = tech.cbu ?? '';
      _bankCtrl.text      = tech.bankName ?? '';
      _loaded = true;
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return;
    await ref.read(technicianNotifierProvider.notifier).updateProfile(
      id:        userId,
      phone:     _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
      specialty: _specialtyCtrl.text.trim().isEmpty ? null : _specialtyCtrl.text.trim(),
      cbu:       _cbuCtrl.text.trim().isEmpty ? null : _cbuCtrl.text.trim(),
      bankName:  _bankCtrl.text.trim().isEmpty ? null : _bankCtrl.text.trim(),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Perfil actualizado'),
        backgroundColor: ChapaColors.success,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tech      = ref.watch(ownTechnicianProvider);
    final profile   = ref.watch(profileProvider).valueOrNull;
    final isLoading = ref.watch(technicianNotifierProvider).isLoading;

    tech.whenData((_) => _loadData());

    return Scaffold(
      backgroundColor: ChapaColors.background,
      body: tech.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e', style: const TextStyle(color: ChapaColors.error))),
        data: (_) => Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              // Avatar
              Center(child: Column(children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: ChapaColors.defaultTheme.primaryLight,
                  child: Text(
                    profile?.fullName.isNotEmpty == true
                        ? profile!.fullName.split(' ').map((w) => w[0]).take(2).join().toUpperCase()
                        : '?',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: ChapaColors.defaultTheme.primary),
                  ),
                ),
                const SizedBox(height: 10),
                Text(profile?.fullName ?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: ChapaColors.textPrimary)),
                Text(supabase.auth.currentUser?.email ?? '', style: const TextStyle(fontSize: 13, color: ChapaColors.textSecondary)),
              ])),
              const SizedBox(height: 28),

              _sectionLabel('Contacto'),
              const SizedBox(height: 8),
              _field(_phoneCtrl, 'Teléfono', keyboardType: TextInputType.phone),
              const SizedBox(height: 12),
              _field(_specialtyCtrl, 'Especialidad'),

              const SizedBox(height: 24),
              _sectionLabel('Datos de cobro'),
              const SizedBox(height: 8),
              _field(_cbuCtrl, 'CBU / Alias', hint: 'mi.alias o 22 dígitos'),
              const SizedBox(height: 12),
              _field(_bankCtrl, 'Banco'),

              const SizedBox(height: 28),
              SizedBox(
                height: 52, width: double.infinity,
                child: ElevatedButton(
                  onPressed: isLoading ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ChapaColors.defaultTheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: isLoading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : const Text('Guardar cambios', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),

              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _showChangePasswordDialog(context),
                icon: const Icon(Icons.lock_outline_rounded, size: 18),
                label: const Text('Cambiar contraseña'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ChapaColors.textSecondary,
                  side: const BorderSide(color: ChapaColors.borderMid),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: ChapaColors.textSecondary));

  Widget _field(TextEditingController ctrl, String label, {
    TextInputType keyboardType = TextInputType.text, String? hint,
  }) => TextFormField(
    controller: ctrl,
    keyboardType: keyboardType,
    style: const TextStyle(fontSize: 15, color: ChapaColors.textPrimary),
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true, fillColor: ChapaColors.surface,
      labelStyle: const TextStyle(fontSize: 13, color: ChapaColors.textSecondary),
      hintStyle: const TextStyle(color: ChapaColors.textMuted),
      border:        OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ChapaColors.borderMid)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ChapaColors.borderMid)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: ChapaColors.defaultTheme.primary, width: 2)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
  );

  void _showChangePasswordDialog(BuildContext context) {
    final newPassCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Nueva contraseña', style: TextStyle(fontWeight: FontWeight.w700)),
        content: TextField(
          controller: newPassCtrl,
          obscureText: true,
          decoration: InputDecoration(
            hintText: 'Mínimo 6 caracteres',
            filled: true, fillColor: ChapaColors.background,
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
              if (newPassCtrl.text.length < 6) return;
              await supabase.auth.updateUser(UserAttributes(password: newPassCtrl.text));
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Contraseña actualizada'),
                  backgroundColor: ChapaColors.success,
                  behavior: SnackBarBehavior.floating,
                ));
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: ChapaColors.defaultTheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}
