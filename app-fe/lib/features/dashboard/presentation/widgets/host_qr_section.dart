import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_brand.dart';
import '../../domain/host_data.dart';
import '../controllers/host_controller.dart';

class HostQrSection extends ConsumerWidget {
  const HostQrSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(hostControllerProvider);
    final qrCodes = state.data?.qrCodes ?? [];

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
                  'QR Code',
                  style: TextStyle(
                    color: AppBrand.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              _CreateQrButton(),
            ],
          ),
          const SizedBox(height: 14),
          if (state.isLoading)
            const Center(child: CircularProgressIndicator())
          else if (qrCodes.isEmpty)
            const _EmptyState(message: 'Nessun QR code generato.')
          else
            ...qrCodes.map((qr) => _QrRow(qrCode: qr)),
        ],
      ),
    );
  }
}

// ─── BOTTONE CREA QR ──────────────────────────────────────────────────────────

class _CreateQrButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () => _showCreateSheet(context, ref),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          gradient: AppBrand.primaryGradient,
          borderRadius: BorderRadius.circular(999),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.qr_code_2_rounded, color: Colors.white, size: 16),
            SizedBox(width: 5),
            Text(
              'Crea QR',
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

  void _showCreateSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CreateQrSheet(ref: ref),
    );
  }
}

// ─── SHEET CREA QR ────────────────────────────────────────────────────────────

class _CreateQrSheet extends StatefulWidget {
  final WidgetRef ref;

  const _CreateQrSheet({required this.ref});

  @override
  State<_CreateQrSheet> createState() => _CreateQrSheetState();
}

class _CreateQrSheetState extends State<_CreateQrSheet> {
  final _labelController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final label = _labelController.text.trim();

    if (label.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inserisci un nome per il QR code.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    await widget.ref
        .read(hostControllerProvider.notifier)
        .createQrCode(label);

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
              'Nuovo QR code',
              style: TextStyle(
                color: AppBrand.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Assegna un nome alla posizione, es. "Camera 101" o "Lobby".',
              style: TextStyle(
                color: AppBrand.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _labelController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Nome posizione',
                prefixIcon: const Icon(Icons.location_on_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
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
                        'Genera QR',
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

// ─── RIGA QR ──────────────────────────────────────────────────────────────────

class _QrRow extends ConsumerWidget {
  final HostQrCode qrCode;

  const _QrRow({required this.qrCode});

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
              color: qrCode.isActive
                  ? AppBrand.primary.withValues(alpha: 0.10)
                  : AppBrand.border,
            ),
            child: Icon(
              Icons.qr_code_2_rounded,
              color: qrCode.isActive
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
                  qrCode.label,
                  style: const TextStyle(
                    color: AppBrand.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${qrCode.scanCount} scansioni',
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
              color: qrCode.isActive
                  ? AppBrand.success.withValues(alpha: 0.12)
                  : AppBrand.border,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              qrCode.isActive ? 'Attivo' : 'Inattivo',
              style: TextStyle(
                color: qrCode.isActive
                    ? AppBrand.success
                    : AppBrand.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 4),
          // Copia link
          IconButton(
            icon: const Icon(Icons.copy_rounded),
            color: AppBrand.textSecondary,
            iconSize: 18,
            tooltip: 'Copia link',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: qrCode.url));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Link copiato negli appunti.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
          // Disattiva
          if (qrCode.isActive)
            IconButton(
              icon: const Icon(Icons.block_rounded),
              color: AppBrand.danger,
              iconSize: 18,
              tooltip: 'Disattiva',
              onPressed: () => _confirmDeactivate(context, ref),
            ),
        ],
      ),
    );
  }

  void _confirmDeactivate(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        title: const Text(
          'Disattiva QR code',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(
          'Vuoi disattivare il QR "${qrCode.label}"? Non sarà più scansionabile.',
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
                  .deactivateQrCode(qrCode.id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppBrand.danger,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Disattiva',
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