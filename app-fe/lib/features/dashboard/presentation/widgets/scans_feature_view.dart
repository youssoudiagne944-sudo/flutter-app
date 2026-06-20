import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/api/affyliate_api_endpoints.dart';
import 'workspace_bottom_bar.dart';

class ScansFeatureView extends StatefulWidget {
  final WorkspaceMode mode;
  final WorkspaceNavItem feature;

  const ScansFeatureView({
    super.key,
    required this.mode,
    required this.feature,
  });

  @override
  State<ScansFeatureView> createState() => _ScansFeatureViewState();
}

class _ScansFeatureViewState extends State<ScansFeatureView> {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 3),
    ),
  );

  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
    torchEnabled: false,
  );

  bool _isScannerOpen = false;
  bool _isSending = false;
  bool _scanConfirmed = false;

  String? _lastQrCode;
  String? _lastBackendStatus;
  DateTime? _lastScanAt;

  bool get _isReceiver => widget.mode == WorkspaceMode.receiver;

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _handleScan(String qrValue) async {
    if (_isSending) return;

    setState(() {
      _isSending = true;
      _scanConfirmed = false;
      _lastQrCode = qrValue;
      _lastScanAt = DateTime.now();
      _lastBackendStatus = 'Invio conferma al backend...';
    });

    final payload = {
      'source': 'affyliate_mobile',
      'mode': widget.mode.slug,
      'qrPayload': qrValue,
      'receiverConfirmation': true,
      'confirmationType': 'receiver_qr_scan',
      'scannedAt': DateTime.now().toIso8601String(),
      'device': 'ios_simulator',
    };

    try {
      await _dio.post(AffyliateApiEndpoints.confirmQrScan, data: payload);

      if (!mounted) return;

      setState(() {
        _scanConfirmed = true;
        _lastBackendStatus = 'Cliente confermato. Commissione sbloccabile.';
      });
    } catch (e) {
      debugPrint('[QR-SCAN-BACKEND-FAKE] Backend non disponibile: $e');

      if (!mounted) return;

      setState(() {
        _scanConfirmed = true;
        _lastBackendStatus =
            'Backend fake non disponibile: scansione salvata in anteprima locale.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
          _isScannerOpen = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = !_isReceiver;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 150),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ScansHero(isReceiver: _isReceiver),
          const SizedBox(height: 16),
          _ScannerCard(
            isReceiver: _isReceiver,
            scannerController: _scannerController,
            isOpen: _isScannerOpen,
            isSending: _isSending,
            onOpenScanner: () {
              setState(() {
                _isScannerOpen = true;
                _scanConfirmed = false;
              });
            },
            onCloseScanner: () {
              setState(() {
                _isScannerOpen = false;
              });
            },
            onDetect: (capture) {
              final barcodes = capture.barcodes;
              if (barcodes.isEmpty) return;

              final value = barcodes.first.rawValue;
              if (value == null || value.trim().isEmpty) return;

              _handleScan(value.trim());
            },
          ),
          const SizedBox(height: 18),
          _SectionTitle(
            dark: dark,
            title: 'Conferma cliente',
            subtitle:
                'Quando scannerizzi il QR, il backend conferma che il cliente è arrivato davvero.',
          ),
          const SizedBox(height: 12),
          _ScanResultCard(
            isReceiver: _isReceiver,
            confirmed: _scanConfirmed,
            qrCode: _lastQrCode,
            status: _lastBackendStatus,
            scannedAt: _lastScanAt,
          ),
          const SizedBox(height: 14),
          _ScanRuleCard(isReceiver: _isReceiver),
        ],
      ),
    );
  }
}

class _ScansHero extends StatelessWidget {
  final bool isReceiver;

  const _ScansHero({required this.isReceiver});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        gradient: isReceiver
            ? const LinearGradient(
                colors: [Color(0xFF8EA2FF), Color(0xFF8DEAF2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : const LinearGradient(
                colors: [
                  Color(0xFF252D40),
                  Color(0xFF2F3850),
                  Color(0xFFD8FF8F),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.qr_code_scanner_rounded,
            color: isReceiver ? Colors.white : const Color(0xFF263049),
            size: 44,
          ),
          const SizedBox(height: 18),
          Text(
            'Scansiona. Conferma. Sblocca.',
            style: TextStyle(
              color: isReceiver ? Colors.white : const Color(0xFF263049),
              fontSize: 29,
              height: 1.04,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Il QR conferma il cliente reale e permette di validare commissioni, conversioni e storico.',
            style: TextStyle(
              color: isReceiver
                  ? Colors.white.withValues(alpha: 0.95)
                  : const Color(0xFF263049),
              fontSize: 15,
              height: 1.35,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerCard extends StatelessWidget {
  final bool isReceiver;
  final MobileScannerController scannerController;
  final bool isOpen;
  final bool isSending;
  final VoidCallback onOpenScanner;
  final VoidCallback onCloseScanner;
  final void Function(BarcodeCapture capture) onDetect;

  const _ScannerCard({
    required this.isReceiver,
    required this.scannerController,
    required this.isOpen,
    required this.isSending,
    required this.onOpenScanner,
    required this.onCloseScanner,
    required this.onDetect,
  });

  @override
  Widget build(BuildContext context) {
    final text = isReceiver ? const Color(0xFF263049) : const Color(0xFFFAFFE9);
    final sub = isReceiver ? const Color(0xFF78839C) : const Color(0xFFD0D8EA);

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isReceiver
            ? Colors.white.withValues(alpha: 0.96)
            : const Color(0xFF252D40).withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF9EA9FF).withValues(alpha: 0.12),
            blurRadius: 30,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            height: isOpen ? 310 : 190,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFF7F9FF),
                  Color(0xFFEFFBFF),
                  Color(0xFFEAE6FF),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                if (isOpen)
                  MobileScanner(
                    controller: scannerController,
                    onDetect: onDetect,
                  )
                else
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          height: 82,
                          width: 82,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF8EA2FF), Color(0xFF8DEAF2)],
                            ),
                          ),
                          child: const Icon(
                            Icons.qr_code_scanner_rounded,
                            color: Colors.white,
                            size: 42,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Scanner Receiver',
                          style: TextStyle(
                            color: text,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Apri la camera e conferma il cliente.',
                          style: TextStyle(
                            color: sub,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),

                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(painter: _ScannerFramePainter()),
                  ),
                ),

                if (isSending)
                  Positioned.fill(
                    child: Container(
                      color: Colors.white.withValues(alpha: 0.74),
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: isSending
                      ? null
                      : isOpen
                      ? onCloseScanner
                      : onOpenScanner,
                  icon: Icon(
                    isOpen ? Icons.close_rounded : Icons.camera_alt_rounded,
                  ),
                  label: Text(isOpen ? 'Chiudi scanner' : 'Apri scanner'),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filledTonal(
                onPressed: isSending
                    ? null
                    : () {
                        scannerController.toggleTorch();
                      },
                icon: const Icon(Icons.flash_on_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScannerFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final framePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final glowPaint = Paint()
      ..color = const Color(0xFF8DEAF2).withValues(alpha: 0.22)
      ..strokeWidth = 12
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final rectSize = size.width * 0.58;
    final left = (size.width - rectSize) / 2;
    final top = (size.height - rectSize) / 2;
    final right = left + rectSize;
    final bottom = top + rectSize;
    const corner = 34.0;

    void drawCorners(Paint paint) {
      canvas.drawLine(Offset(left, top + corner), Offset(left, top), paint);
      canvas.drawLine(Offset(left, top), Offset(left + corner, top), paint);

      canvas.drawLine(Offset(right - corner, top), Offset(right, top), paint);
      canvas.drawLine(Offset(right, top), Offset(right, top + corner), paint);

      canvas.drawLine(
        Offset(left, bottom - corner),
        Offset(left, bottom),
        paint,
      );
      canvas.drawLine(
        Offset(left, bottom),
        Offset(left + corner, bottom),
        paint,
      );

      canvas.drawLine(
        Offset(right - corner, bottom),
        Offset(right, bottom),
        paint,
      );
      canvas.drawLine(
        Offset(right, bottom),
        Offset(right, bottom - corner),
        paint,
      );
    }

    drawCorners(glowPaint);
    drawCorners(framePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ScanResultCard extends StatelessWidget {
  final bool isReceiver;
  final bool confirmed;
  final String? qrCode;
  final String? status;
  final DateTime? scannedAt;

  const _ScanResultCard({
    required this.isReceiver,
    required this.confirmed,
    required this.qrCode,
    required this.status,
    required this.scannedAt,
  });

  @override
  Widget build(BuildContext context) {
    final text = isReceiver ? const Color(0xFF263049) : const Color(0xFFFAFFE9);
    final sub = isReceiver ? const Color(0xFF78839C) : const Color(0xFFD0D8EA);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isReceiver
            ? Colors.white.withValues(alpha: 0.96)
            : const Color(0xFF252D40).withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Container(
            height: 56,
            width: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: confirmed
                  ? const Color(0xFFEAFBF3)
                  : const Color(0xFFF7F9FF),
            ),
            child: Icon(
              confirmed ? Icons.verified_rounded : Icons.qr_code_2_rounded,
              color: confirmed
                  ? const Color(0xFF1E8A57)
                  : const Color(0xFF78839C),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  confirmed ? 'Scansione confermata' : 'Nessuna scansione',
                  style: TextStyle(
                    color: text,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  status ?? 'Apri lo scanner e inquadra il QR del cliente.',
                  style: TextStyle(
                    color: sub,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (qrCode != null) ...[
                  const SizedBox(height: 7),
                  Text(
                    'QR: ${qrCode!.length > 22 ? '${qrCode!.substring(0, 22)}...' : qrCode!}',
                    style: TextStyle(
                      color: sub,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanRuleCard extends StatelessWidget {
  final bool isReceiver;

  const _ScanRuleCard({required this.isReceiver});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isReceiver ? const Color(0xFFEFFBFF) : const Color(0xFF252D40),
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Row(
        children: [
          Icon(Icons.lock_person_rounded),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Regola: il Sender matura il diritto alla commissione solo dopo conferma QR del Receiver.',
              style: TextStyle(fontWeight: FontWeight.w700, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final bool dark;
  final String title;
  final String subtitle;

  const _SectionTitle({
    required this.dark,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: dark ? const Color(0xFFFAFFE9) : const Color(0xFF263049),
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            color: dark ? const Color(0xFFD0D8EA) : const Color(0xFF78839C),
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
