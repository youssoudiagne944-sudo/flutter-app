import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../../shared/widgets/affyrating_widget.dart';

// Dashboard per il ruolo Attività (alberghi, ristoranti, locali).
// Tutti i dati sono mock — in produzione arrivano da Firestore
// tramite StreamProvider di Riverpod (vedere providers/).
class ActivityDashboard extends StatelessWidget {
  const ActivityDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildGreeting(),
          const SizedBox(height: 24),
          _buildStatsGrid(),
          const SizedBox(height: 20),

          // ── AFFYRATING ────────────────────────────────────────────
          // Punteggio calcolato da Affyliate sulla base di review,
          // completezza profilo, performance collaborazioni e risposta media.
          const AffyratingCard(
            score: 4.7,
            totalReviews: 142,
            tier: 'Oro',
            label: 'La tua struttura',
          ),
          // ─────────────────────────────────────────────────────────

          const SizedBox(height: 28),
          _buildQrBanner(context),
          const SizedBox(height: 28),
          _buildSectionTitle('Collaborazioni attive'),
          const SizedBox(height: 12),
          _buildCollaborationItem(
            name: 'Ristorante Da Luigi',
            desc: 'Cena romantica • -15% per gli ospiti',
            status: 'Attiva',
            color: const Color(0xFF00B894),
          ),
          _buildCollaborationItem(
            name: 'Spa Centrale',
            desc: 'Trattamento benessere 60 min',
            status: 'Attiva',
            color: const Color(0xFF00B894),
          ),
          _buildCollaborationItem(
            name: 'Tour Città Storica',
            desc: 'Visita guidata al tramonto',
            status: 'In attesa',
            color: const Color(0xFFFFBE76),
          ),
          const SizedBox(height: 28),
          _buildSectionTitle('Scansioni questa settimana'),
          const SizedBox(height: 12),
          _buildScanChart(),
        ],
      ),
    );
  }

  Widget _buildGreeting() {
    final hour = DateTime.now().hour;
    final saluto =
        hour < 12 ? 'Buongiorno' : hour < 18 ? 'Buon pomeriggio' : 'Buonasera';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$saluto 👋',
          style: GoogleFonts.inter(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1A1A2E),
              letterSpacing: -0.5),
        ),
        const SizedBox(height: 4),
        Text(
          'Hotel Bella Vista — Milano',
          style:
              GoogleFonts.inter(fontSize: 14, color: const Color(0xFF888888)),
        ),
      ],
    );
  }

  Widget _buildStatsGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.4,
      children: [
        _buildStatCard('Scansioni oggi', '47', Icons.qr_code_scanner,
            const Color(0xFF6C5CE7)),
        _buildStatCard('Collaborazioni', '12', Icons.handshake_outlined,
            const Color(0xFF00B894)),
        _buildStatCard('Guadagni mese', '€ 1.240', Icons.euro_rounded,
            const Color(0xFFE17055)),
        _buildStatCard(
            'QR attivi', '8', Icons.qr_code_2, const Color(0xFF0984E3)),
      ],
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 18),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: GoogleFonts.inter(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1A1A2E))),
              Text(label,
                  style: GoogleFonts.inter(
                      fontSize: 11, color: const Color(0xFF888888))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQrBanner(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go('/qr'),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF6C5CE7), Color(0xFF9B88F5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Gestisci i tuoi QR',
                      style: GoogleFonts.inter(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 17)),
                  const SizedBox(height: 4),
                  Text('8 QR attivi nelle tue camere',
                      style: GoogleFonts.inter(
                          color: Colors.white60, fontSize: 13)),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10)),
                    child: Text('Vai ai QR',
                        style: GoogleFonts.inter(
                            color: const Color(0xFF6C5CE7),
                            fontWeight: FontWeight.w700,
                            fontSize: 13)),
                  ),
                ],
              ),
            ),
            const Icon(Icons.qr_code_2, color: Colors.white12, size: 90),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title,
        style: GoogleFonts.inter(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1A1A2E)));
  }

  Widget _buildCollaborationItem({
    required String name,
    required String desc,
    required String status,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04), blurRadius: 8)
        ],
      ),
      child: Row(
        children: [
          Container(
              width: 10,
              height: 10,
              decoration:
                  BoxDecoration(shape: BoxShape.circle, color: color)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: const Color(0xFF1A1A2E))),
                Text(desc,
                    style: GoogleFonts.inter(
                        fontSize: 12, color: const Color(0xFF888888))),
              ],
            ),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20)),
            child: Text(status,
                style: GoogleFonts.inter(
                    fontSize: 11,
                    color: color,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  // Grafico mock scansioni — sostituire con fl_chart in produzione
  Widget _buildScanChart() {
    final data = [12, 28, 19, 35, 47, 30, 22];
    final days = ['L', 'M', 'M', 'G', 'V', 'S', 'D'];
    final maxVal =
        data.reduce((a, b) => a > b ? a : b).toDouble();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04), blurRadius: 10)
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(7, (i) {
          final isToday = i == 4;
          final height = (data[i] / maxVal) * 100;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${data[i]}',
                  style: GoogleFonts.inter(
                      fontSize: 10,
                      color: isToday
                          ? const Color(0xFF6C5CE7)
                          : const Color(0xFFBBBBBB),
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Container(
                width: 28,
                height: height,
                decoration: BoxDecoration(
                  color: isToday
                      ? const Color(0xFF6C5CE7)
                      : const Color(0xFFEEEEEE),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 6),
              Text(days[i],
                  style: GoogleFonts.inter(
                      fontSize: 11, color: const Color(0xFFAAAAAA))),
            ],
          );
        }),
      ),
    );
  }
}