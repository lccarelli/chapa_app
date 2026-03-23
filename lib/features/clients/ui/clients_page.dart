import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/theme/chapa_theme.dart';
import '../domain/client.dart';
import '../providers/client_providers.dart';

class ClientsPage extends ConsumerWidget {
  const ClientsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clients = ref.watch(clientsProvider);
    return Scaffold(
      backgroundColor: ChapaColors.background,
      body: clients.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e', style: const TextStyle(color: ChapaColors.error))),
        data: (list) => list.isEmpty
            ? _buildEmpty()
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _ClientCard(client: list[i]),
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const _CreateClientSheet(),
        ),
        backgroundColor: ChapaColors.defaultTheme.primary,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
    );
  }

  Widget _buildEmpty() => const Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.people_outline_rounded, size: 64, color: ChapaColors.textMuted),
          SizedBox(height: 12),
          Text('Sin clientes aún', style: TextStyle(fontSize: 16, color: ChapaColors.textSecondary)),
          Text('Tocá + para agregar', style: TextStyle(fontSize: 13, color: ChapaColors.textMuted)),
        ]),
      );
}

class _ClientCard extends StatelessWidget {
  final Client client;
  const _ClientCard({required this.client});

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
          backgroundColor: ChapaColors.infoLight,
          child: Text(client.initials,
              style: const TextStyle(fontWeight: FontWeight.w700, color: ChapaColors.info)),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(client.fullName,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: ChapaColors.textPrimary)),
          if (client.phone != null)
            Text(client.phone!, style: const TextStyle(fontSize: 13, color: ChapaColors.textSecondary)),
          if (client.email != null)
            Text(client.email!, style: const TextStyle(fontSize: 12, color: ChapaColors.textMuted)),
        ])),
        const Icon(Icons.chevron_right_rounded, color: ChapaColors.textMuted),
      ]),
    );
  }
}

class _CreateClientSheet extends ConsumerStatefulWidget {
  const _CreateClientSheet();
  @override
  ConsumerState<_CreateClientSheet> createState() => _CreateClientSheetState();
}

class _CreateClientSheetState extends ConsumerState<_CreateClientSheet> {
  final _formKey  = GlobalKey<FormState>();
  final _nameCtrl  = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _dniCtrl   = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose(); _phoneCtrl.dispose(); _emailCtrl.dispose(); _dniCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(clientNotifierProvider.notifier).create(
      fullName: _nameCtrl.text.trim(),
      phone:    _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
      email:    _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
      dni:      _dniCtrl.text.trim().isEmpty ? null : _dniCtrl.text.trim(),
    );
    if (!mounted) return;
    if (ref.read(clientNotifierProvider).hasError) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ref.read(clientNotifierProvider).error.toString()),
        backgroundColor: ChapaColors.error));
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(clientNotifierProvider).isLoading;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: ChapaColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Form(
              key: _formKey,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 40, height: 4, decoration: BoxDecoration(color: ChapaColors.borderMid, borderRadius: BorderRadius.circular(2))),
                const SizedBox(height: 16),
                const Text('Nuevo cliente', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: ChapaColors.textPrimary)),
                const SizedBox(height: 20),
                _field(_nameCtrl, 'Nombre completo', required: true),
                const SizedBox(height: 12),
                _field(_phoneCtrl, 'Teléfono', keyboardType: TextInputType.phone),
                const SizedBox(height: 12),
                _field(_emailCtrl, 'Email', keyboardType: TextInputType.emailAddress,
                    autocorrect: false, textCapitalization: TextCapitalization.none),
                const SizedBox(height: 12),
                _field(_dniCtrl, 'DNI', keyboardType: TextInputType.number),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity, height: 52,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ChapaColors.defaultTheme.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: isLoading
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                        : const Text('Crear cliente', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label, {
    TextInputType keyboardType = TextInputType.text, bool required = false,
    bool autocorrect = true,
    TextCapitalization textCapitalization = TextCapitalization.sentences,
  }) => TextFormField(
    controller: ctrl,
    keyboardType: keyboardType,
    autocorrect: autocorrect,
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
}
