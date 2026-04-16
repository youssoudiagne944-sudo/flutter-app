import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../../shared/widgets/affyrating_widget.dart';

// Dashboard per il ruolo Raccomandante.
// Gli abbinamenti IA mostrati qui in produzione arrivano
// dalla Cloud Function che elabora il questionario e chiama
// le API di OpenAI per generare il match score.
class RecommenderDashboard extends StatelessWidget {
  const RecommenderDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context),
          const SizedBox(height: 24),
          _buildEarningsCard(),
          const SizedBox(height: 20),

          // ── AFFYRATING ────────────────────────────────────────────
          // Punteggio del raccomandante calcolato su: conversioni
          // andate a buon fine, feedback dalle attività, volume
          // e velocità di risposta alle richieste di collaborazione.
          const AffyratingCard(
            score: 4.3,
            totalReviews: 87,
            tier: 'Argento',
            label: 'Il tuo profilo',
          ),
          // ─────────────────────────────────────────────────────────

          const SizedBox(height: 28),
          _buildSectionTitle('Abbinamenti IA per te'),
          const SizedBox(height: 4),
          Text(
            'Basati sul tuo questionario e sulle tue preferenze',
            style: GoogleFonts.inter(
                fontSize: 13, color: const Color(0xFF888888)),
          ),
          const SizedBox(height: 16),
          _buildAiMatchCard(
            name: 'Hotel Bella Vista',
            location: 'Milano Centro',
            type: 'Albergo 4★',
            match: 94,
            color: const Color(0xFF6C5CE7),
          ),
          _buildAiMatchCard(
            name: 'Resort La Palma',
            location: 'Lago di Como',
            type: 'Resort lusso',
            match: 87,
            color: const Color(0xFF00B894),
          ),
          _buildAiMatchCard(
            name: 'Ristorante Al Porto',
            location: 'Genova',
            type: 'Ristorante gourmet',
            match: 79,
            color: const Color(0xFF0984E3),
          ),
          const SizedBox(height: 28),
          _buildQuestionnairePrompt(context),
          const SizedBox(height: 28),
          _buildSectionTitle('Le tue collaborazioni'),
          const SizedBox(height: 12),
          _buildActiveCollab('Hotel Bella Vista', '€ 180 guadagnati', true),
          _buildActiveCollab('Spa Centrale', '€ 95 guadagnati', true),
          _buildActiveCollab(
              'Resort La Palma', 'In attesa di conferma', false),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ciao, Marco 👋',
              style: GoogleFonts.inter(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1A1A2E),
                  letterSpacing: -0.5),
            ),
            Text('Raccomandante verificato',
                style: GoogleFonts.inter(
                    fontSize: 14,
                    color: const Color(0xFF00B894),
                    fontWeight: FontWeight.w600)),
          ],
        ),
        GestureDetector(
          onTap: () => context.go('/questionnaire'),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF6C5CE7).withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome,
                    color: Color(0xFF6C5CE7), size: 16),
                const SizedBox(width: 6),
                Text('Profilo IA',
                    style: GoogleFonts.inter(
                        fontSize: 13,
                        color: const Color(0xFF6C5CE7),
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEarningsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Guadagni totali',
                    style: GoogleFonts.inter(
                        fontSize: 13, color: Colors.white38)),
                const SizedBox(height: 6),
                Text('€ 1.847',
                    style: GoogleFonts.inter(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -1)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.arrow_upward_rounded,
                        color: Color(0xFF00B894), size: 14),
                    const SizedBox(width: 4),
                    Text('+12% questo mese',
                        style: GoogleFonts.inter(
                            fontSize: 12,
                            color: const Color(0xFF00B894),
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _buildMiniStat('Attive', '3'),
              const SizedBox(height: 12),
              _buildMiniStat('Pending', '1'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(value,
            style: GoogleFonts.inter(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Colors.white)),
        Text(label,
            style:
                GoogleFonts.inter(fontSize: 11, color: Colors.white38)),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title,
        style: GoogleFonts.inter(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1A1A2E)));
  }

  Widget _buildAiMatchCard({
    required String name,
    required String location,
    required String type,
    required int match,
    required Color color,
  }) {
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
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.hotel_rounded, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: const Color(0xFF1A1A2E))),
                Text('$location • $type',
                    style: GoogleFonts.inter(
                        fontSize: 12, color: const Color(0xFF888888))),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: match / 100,
                    backgroundColor: color.withOpacity(0.1),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            children: [
              Text('$match%',
                  style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: color)),
              Text('match',
                  style: GoogleFonts.inter(
                      fontSize: 10, color: const Color(0xFFAAAAAA))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionnairePrompt(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go('/questionnaire'),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF00B894).withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border:
              Border.all(color: const Color(0xFF00B894).withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.auto_awesome_rounded,
                color: Color(0xFF00B894), size: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Aggiorna il tuo profilo IA',
                      style: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: const Color(0xFF1A1A2E))),
                  Text(
                      'Migliora i tuoi abbinamenti rispondendo al questionario',
                      style: GoogleFonts.inter(
                          fontSize: 12,
                          color: const Color(0xFF888888))),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: Color(0xFF00B894)),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveCollab(String name, String earnings, bool active) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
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
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active
                  ? const Color(0xFF00B894)
                  : const Color(0xFFFFBE76),
            ),
          ),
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
                Text(earnings,
                    style: GoogleFonts.inter(
                        fontSize: 12, color: const Color(0xFF888888))),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              color: Color(0xFFCCCCCC), size: 20),
        ],
      ),
    );
  }
}