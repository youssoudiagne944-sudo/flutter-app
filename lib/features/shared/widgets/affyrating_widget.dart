import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Widget riutilizzabile che mostra il punteggio Affyrating.
// Usato in ActivityDashboard, RecommenderDashboard e QrScreen.
// I dati sono mock — in produzione arrivano da Firestore
// calcolati da una Cloud Function che aggrega le review.
class AffyratingCard extends StatelessWidget {
  final double score; // 0.0 – 5.0
  final int totalReviews;
  final String tier; // Bronzo | Argento | Oro | Platino
  final String label; // Etichetta contestuale (es. "La tua struttura", "Il tuo profilo")

  const AffyratingCard({
    super.key,
    required this.score,
    required this.totalReviews,
    required this.tier,
    this.label = 'Il tuo punteggio',
  });

  Color get _tierColor {
    switch (tier) {
      case 'Platino':
        return const Color(0xFF9B88F5);
      case 'Oro':
        return const Color(0xFFFFBE76);
      case 'Argento':
        return const Color(0xFFAAAAAA);
      default:
        return const Color(0xFFE17055); // Bronzo
    }
  }

  IconData get _tierIcon {
    switch (tier) {
      case 'Platino':
        return Icons.diamond_outlined;
      case 'Oro':
        return Icons.workspace_premium_rounded;
      case 'Argento':
        return Icons.military_tech_rounded;
      default:
        return Icons.emoji_events_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header con badge Affyrating e tier
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF6C5CE7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Affyrating™',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _tierColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_tierIcon, color: _tierColor, size: 12),
                    const SizedBox(width: 4),
                    Text(
                      tier,
                      style: GoogleFonts.inter(
                        color: _tierColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                '$totalReviews rec.',
                style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFFAAAAAA)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Score principale
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                score.toStringAsFixed(1),
                style: GoogleFonts.inter(
                  fontSize: 48,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1A1A2E),
                  letterSpacing: -2,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 10, left: 4),
                child: Text(
                  '/ 5.0',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    color: const Color(0xFFCCCCCC),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _buildStars(score),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: const Color(0xFFAAAAAA),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Barra progresso
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: score / 5.0,
              backgroundColor: const Color(0xFFF0EEFF),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Color(0xFF6C5CE7)),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 16),
          // Mini categorie
          Row(
            children: [
              _buildSubScore('Qualità', 4.9),
              _buildSubScore('Affidabilità', 4.7),
              _buildSubScore('Risposta', 4.5),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStars(double s) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        if (i < s.floor()) {
          return const Icon(Icons.star_rounded,
              color: Color(0xFF6C5CE7), size: 16);
        } else if (i < s) {
          return const Icon(Icons.star_half_rounded,
              color: Color(0xFF6C5CE7), size: 16);
        }
        return const Icon(Icons.star_outline_rounded,
            color: Color(0xFFDDDDDD), size: 16);
      }),
    );
  }

  Widget _buildSubScore(String label, double val) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            val.toStringAsFixed(1),
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1A1A2E),
            ),
          ),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 10,
              color: const Color(0xFFAAAAAA),
            ),
          ),
        ],
      ),
    );
  }
}

// Versione compatta usata inline nelle liste offerte (QrScreen)
class AffyratingBadge extends StatelessWidget {
  final double score;

  const AffyratingBadge({super.key, required this.score});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF0EEFF),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: Color(0xFF6C5CE7), size: 12),
          const SizedBox(width: 3),
          Text(
            score.toStringAsFixed(1),
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF6C5CE7),
            ),
          ),
        ],
      ),
    );
  }
}