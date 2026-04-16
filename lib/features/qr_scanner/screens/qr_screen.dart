import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../shared/widgets/affyrating_widget.dart';

// Schermata QR con due modalità:
// - Pre-scan: mostra il mirino e simula la scansione (mock)
// - Post-scan: mostra le offerte della struttura collegata al QR
// In produzione usa il pacchetto mobile_scanner per la lettura reale
// e recupera i dati dal QR ID su Firestore.
class QrScreen extends StatefulWidget {
  const QrScreen({super.key});

  @override
  State<QrScreen> createState() => _QrScreenState();
}

class _QrScreenState extends State<QrScreen>
    with SingleTickerProviderStateMixin {
  bool _scanned = false;
  bool _scanning = false;
  late AnimationController _lineController;
  late Animation<double> _lineAnim;

  @override
  void initState() {
    super.initState();
    _lineController = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _lineAnim = Tween<double>(begin: 0, end: 1).animate(_lineController);
  }

  @override
  void dispose() {
    _lineController.dispose();
    super.dispose();
  }

  void _simulateScan() async {
    setState(() => _scanning = true);
    await Future.delayed(const Duration(milliseconds: 1800));
    if (mounted) setState(() {
      _scanning = false;
      _scanned = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return _scanned ? _buildOffers() : _buildScanner();
  }

  Widget _buildScanner() {
    return Container(
      color: const Color(0xFF1A1A2E),
      child: Stack(
        children: [
          Positioned.fill(child: Container(color: Colors.black54)),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Scansiona il QR',
                  style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  'Punta la fotocamera sul QR code\ndella struttura',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                      color: Colors.white54, fontSize: 14, height: 1.5),
                ),
                const SizedBox(height: 40),
                SizedBox(
                  width: 240,
                  height: 240,
                  child: Stack(
                    children: [
                      ..._buildCorners(),
                      AnimatedBuilder(
                        animation: _lineAnim,
                        builder: (_, __) => Positioned(
                          top: _lineAnim.value * 220,
                          left: 10,
                          right: 10,
                          child: Container(
                            height: 2,
                            decoration: BoxDecoration(
                              color: const Color(0xFF6C5CE7),
                              boxShadow: [
                                BoxShadow(
                                    color: const Color(0xFF6C5CE7)
                                        .withOpacity(0.6),
                                    blurRadius: 8)
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (!_scanning)
                        const Center(
                            child: Icon(Icons.qr_code_2,
                                color: Colors.white24, size: 80)),
                      if (_scanning)
                        const Center(
                            child: CircularProgressIndicator(
                                color: Color(0xFF6C5CE7))),
                    ],
                  ),
                ),
                const SizedBox(height: 48),
                GestureDetector(
                  onTap: _scanning ? null : _simulateScan,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 32, vertical: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6C5CE7),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                            color:
                                const Color(0xFF6C5CE7).withOpacity(0.4),
                            blurRadius: 20,
                            offset: const Offset(0, 8))
                      ],
                    ),
                    child: Text(
                      _scanning
                          ? 'Scansione in corso...'
                          : 'Simula scansione',
                      style: GoogleFonts.inter(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildCorners() {
    const size = 24.0;
    const thick = 3.0;
    const color = Color(0xFF6C5CE7);
    return [
      Positioned(
          top: 0,
          left: 0,
          child: _corner(size, thick, color, true, true)),
      Positioned(
          top: 0,
          right: 0,
          child: _corner(size, thick, color, true, false)),
      Positioned(
          bottom: 0,
          left: 0,
          child: _corner(size, thick, color, false, true)),
      Positioned(
          bottom: 0,
          right: 0,
          child: _corner(size, thick, color, false, false)),
    ];
  }

  Widget _corner(
      double size, double thick, Color color, bool top, bool left) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        border: Border(
          top: top
              ? BorderSide(color: color, width: thick)
              : BorderSide.none,
          bottom: !top
              ? BorderSide(color: color, width: thick)
              : BorderSide.none,
          left: left
              ? BorderSide(color: color, width: thick)
              : BorderSide.none,
          right: !left
              ? BorderSide(color: color, width: thick)
              : BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildOffers() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header struttura
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFF6C5CE7), Color(0xFF9B88F5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.hotel_rounded,
                      color: Colors.white, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hotel Bella Vista',
                          style: GoogleFonts.inter(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 18)),
                      Text('Milano Centro • 4 stelle',
                          style: GoogleFonts.inter(
                              color: Colors.white60, fontSize: 13)),
                    ],
                  ),
                ),
                // Affyrating badge della struttura nell'header
                Column(
                  children: [
                    const AffyratingBadge(score: 4.7),
                    const SizedBox(height: 2),
                    Text('Affyrating',
                        style: GoogleFonts.inter(
                            color: Colors.white60, fontSize: 9)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── AFFYRATING STRUTTURA ──────────────────────────────────
          // Card completa con il punteggio certificato della struttura.
          // Visibile dal cliente per valutare l'affidabilità
          // delle offerte prima di prenotare.
          const AffyratingCard(
            score: 4.7,
            totalReviews: 142,
            tier: 'Oro',
            label: 'Struttura certificata',
          ),
          // ─────────────────────────────────────────────────────────

          const SizedBox(height: 24),
          Text('Offerte per te',
              style: GoogleFonts.inter(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1A1A2E),
                  letterSpacing: -0.5)),
          const SizedBox(height: 4),
          Text('Vantaggi esclusivi per gli ospiti',
              style: GoogleFonts.inter(
                  fontSize: 13, color: const Color(0xFF888888))),
          const SizedBox(height: 16),

          // Ogni offerta ha il badge Affyrating del partner
          _buildOffer('🍝', 'Ristorante Da Luigi',
              'Cena romantica con -15%', 'A 200m • Aperto fino alle 23:00',
              const Color(0xFFE17055), 4.6),
          _buildOffer('🧖', 'Spa Centrale', 'Trattamento relax 60 min',
              'In hotel • Prenotazione consigliata',
              const Color(0xFF00B894), 4.9),
          _buildOffer('🏛️', 'Tour Città Storica',
              'Visita guidata al tramonto',
              'A 500m • Ogni sera alle 19:30',
              const Color(0xFF0984E3), 4.4),
          _buildOffer('🍹', 'Aperitivo Rooftop',
              'Cocktail di benvenuto incluso',
              'Piano 10 • 18:00 - 21:00', const Color(0xFF6C5CE7), 4.8),

          const SizedBox(height: 20),
          GestureDetector(
            onTap: () => setState(() => _scanned = false),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                  color: const Color(0xFFF0EEFF),
                  borderRadius: BorderRadius.circular(14)),
              child: Center(
                child: Text('Scansiona un altro QR',
                    style: GoogleFonts.inter(
                        color: const Color(0xFF6C5CE7),
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOffer(String emoji, String title, String desc, String info,
      Color color, double rating) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04), blurRadius: 10)
        ],
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 34)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(title,
                          style: GoogleFonts.inter(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: const Color(0xFF1A1A2E))),
                    ),
                    // Badge Affyrating del singolo partner/offerta
                    AffyratingBadge(score: rating),
                  ],
                ),
                Text(desc,
                    style: GoogleFonts.inter(
                        fontSize: 13,
                        color: color,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(info,
                    style: GoogleFonts.inter(
                        fontSize: 11, color: const Color(0xFFAAAAAA))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.arrow_forward_ios_rounded,
              size: 14, color: Color(0xFFCCCCCC)),
        ],
      ),
    );
  }
}