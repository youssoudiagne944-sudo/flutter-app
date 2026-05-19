import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_brand.dart';
import '../../domain/host_data.dart';
import '../controllers/host_controller.dart';

class HostSubordinatesSection extends ConsumerWidget {
  const HostSubordinatesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(hostControllerProvider);
    final subordinates = state.data?.subordinates ?? [];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppBrand.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 18,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Staff',
                  style: TextStyle(
                    color: AppBrand.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              _AddSubordinateButton(),
            ],
          ),
          const SizedBox(height: 14),
          if (state.isLoading)
            const Center(child: CircularProgressIndicator())
          else if (subordinates.isEmpty)
            const _EmptyState(message: 'Nessun collaboratore aggiunto.')
          else
            ...subordinates.map(
              (sub) => _SubordinateRow(subordinate: sub),
            ),
        ],
      ),
    );
  }
}

// ─── BOTTONE AGGIUNGI ─────────────────────────────────────────────────────────

class _AddSubordinateButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () => _showAddSheet(context, ref),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          gradient: AppBrand.primaryGradient,
          borderRadius: BorderRadius.circular(999),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, color: Colors.white, size: 16),
            SizedBox(width: 5),
            Text(
              'Aggiungi',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddSubordinateSheet(ref: ref),
    );
  }
}

// ─── SHEET AGGIUNGI ───────────────────────────────────────────────────────────

class _AddSubordinateSheet extends StatefulWidget {
  final WidgetRef ref;

  const _AddSubordinateSheet({required this.ref});

  @override
  State<_AddSubordinateSheet> createState() => _AddSubordinateSheetState();
}

class _AddSubordinateSheetState extends State<_AddSubordinateSheet> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  SubordinateRole _selectedRole = SubordinateRole.receptionist;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();

    if (name.isEmpty || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Compila tutti i campi.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    await widget.ref.read(hostControllerProvider.notifier).addSubordinate(
          fullName: name,
          email: email,
          role: _selectedRole,
        );

    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Aggiungi collaboratore',
              style: TextStyle(
                color: AppBrand.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Nome completo',
                prefixIcon: const Icon(Icons.person_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Email',
                prefixIcon: const Icon(Icons.email_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<SubordinateRole>(
              value: _selectedRole,
              decoration: InputDecoration(
                labelText: 'Ruolo',
                prefixIcon: const Icon(Icons.badge_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              items: SubordinateRole.values.map((role) {
                return DropdownMenuItem(
                  value: role,
                  child: Text(role.label),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) setState(() => _selectedRole = value);
              },
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppBrand.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Aggiungi',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── RIGA SUBORDINATO ─────────────────────────────────────────────────────────

class _SubordinateRow extends ConsumerWidget {
  final HostSubordinate subordinate;

  const _SubordinateRow({required this.subordinate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: subordinate.isActive
                  ? AppBrand.primary.withValues(alpha: 0.10)
                  : AppBrand.border,
            ),
            child: Icon(
              Icons.person_rounded,
              color: subordinate.isActive
                  ? AppBrand.primary
                  : AppBrand.textSecondary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subordinate.fullName,
                  style: const TextStyle(
                    color: AppBrand.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subordinate.role.label,
                  style: const TextStyle(
                    color: AppBrand.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: subordinate.isActive
                  ? AppBrand.success.withValues(alpha: 0.12)
                  : AppBrand.border,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              subordinate.isActive ? 'Attivo' : 'Inattivo',
              style: TextStyle(
                color: subordinate.isActive
                    ? AppBrand.success
                    : AppBrand.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            color: AppBrand.danger,
            iconSize: 20,
            tooltip: 'Rimuovi',
            onPressed: () => _confirmRemove(context, ref),
          ),
        ],
      ),
    );
  }

  void _confirmRemove(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        title: const Text(
          'Rimuovi collaboratore',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(
          'Vuoi rimuovere ${subordinate.fullName}?',
          style: const TextStyle(color: AppBrand.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              ref
                  .read(hostControllerProvider.notifier)
                  .removeSubordinate(subordinate.id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppBrand.danger,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Rimuovi',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── EMPTY STATE ──────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final String message;

  const _EmptyState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Text(
          message,
          style: const TextStyle(
            color: AppBrand.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}