import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

// Questionario first-session per il ruolo Attività.
// Viene mostrato automaticamente alla prima apertura dell'app.
// Al termine mostra i raccomandanti che l'algoritmo mock
// ha selezionato come più compatibili con la struttura.
// In produzione: dati salvati su Firestore + Cloud Function
// che genera il vettore di matching e chiama i raccomandanti via FCM.
class ActivityQuestionnaireScreen extends StatefulWidget {
  const ActivityQuestionnaireScreen({super.key});

  @override
  State<ActivityQuestionnaireScreen> createState() =>
      _ActivityQuestionnaireScreenState();
}

class _ActivityQuestionnaireScreenState
    extends State<ActivityQuestionnaireScreen> {
  int _step = 0;
  bool _showResults = false;
  final Map<int, String> _answers = {};

  final List<_Question> _questions = [
    _Question(
      question: 'Che tipo di attività gestisci?',
      options: [
        'Hotel / B&B',
        'Ristorante / Pizzeria',
        'Spa / Centro benessere',
        'Bar / Cocktail bar',
        'Esperienza / Tour operator',
      ],
      icon: Icons.business_center_rounded,
    ),
    _Question(
      question: 'Dove si trova la tua struttura?',
      options: [
        'Centro città',
        'Zona costiera',
        'Montagna / Collina',
        'Campagna / Agriturismo',
        'Zona aeroportuale',
      ],
      icon: Icons.location_city_rounded,
    ),
    _Question(
      question: 'Qual è il tuo target principale?',
      options: [
        'Coppie e romantici',
        'Famiglie con bambini',
        'Business traveler',
        'Gruppi e comitive',
        'Turisti internazionali',
      ],
      icon: Icons.people_alt_rounded,
    ),
    _Question(
      question: 'Quante collaborazioni vuoi attivare?',
      options: [
        '1 – 3 partner',
        '4 – 8 partner',
        '9 – 15 partner',
        'Più possibile',
      ],
      icon: Icons.handshake_rounded,
    ),
    _Question(
      question: 'Cosa vuoi offrire tramite Affyliate?',
      options: [
        'Sconti e promozioni',
        'Esperienze esclusive',
        'Pacchetti combinati',
        'Servizi aggiuntivi gratuiti',
      ],
      icon: Icons.card_giftcard_rounded,
    ),
  ];

  // Raccomandanti mock — in produzione restituiti dalla Cloud Function
  final List<_MatchedRecommender> _matches = [
    _MatchedRecommender(
      name: 'Giulia Ferretti',
      role: 'Travel influencer',
      location: 'Milano',
      match: 96,
      followers: '28k',
      color: const Color(0xFF6C5CE7),
    ),
    _MatchedRecommender(
      name: 'Marco Bellini',
      role: 'Concierge freelance',
      location: 'Roma',
      match: 91,
      followers: '—',
      color: const Color(0xFF00B894),
    ),
    _MatchedRecommender(
      name: 'Sara Conti',
      role: 'Wedding planner',
      location: 'Firenze',
      match: 85,
      followers: '12k',
      color: const Color(0xFFE17055),
    ),
    _MatchedRecommender(
      name: 'Luca Marino',
      role: 'Tour operator',
      location: 'Napoli',
      match: 78,
      followers: '5k',
      color: const Color(0xFF0984E3),
    ),
  ];

  void _selectAnswer(String answer) {
    setState(() => _answers[_step] = answer);
  }

  void _next() {
    if (_answers[_step] == null) return;
    if (_step < _questions.length - 1) {
      setState(() => _step++);
    } else {
      setState(() => _showResults = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_showResults) return _buildResults();
    return _buildQuestionnaire();
  }

  Widget _buildQuestionnaire() {
    final q = _questions[_step];
    final progress = (_step + 1) / _questions.length;

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              color: Colors.white, size: 20),
          onPressed: () {
            if (_step > 0) {
              setState(() => _step--);
            } else {
              context.pop();
            }
          },
        ),
        title: Text(
          '${_step + 1} di ${_questions.length}',
          style: GoogleFonts.inter(color: Colors.white54, fontSize: 14),
        ),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Salta',
              style: GoogleFonts.inter(
                  color: Colors.white38,
                  fontSize: 13,
                  fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Barra progresso
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.white12,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF6C5CE7)),
                  minHeight: 4,
                ),
              ),
              const SizedBox(height: 36),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFF6C5CE7).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(q.icon,
                    color: const Color(0xFF6C5CE7), size: 26),
              ),
              const SizedBox(height: 20),
              Text(
                q.question,
                style: GoogleFonts.inter(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.5,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Le tue risposte migliorano gli abbinamenti con i raccomandanti',
                style: GoogleFonts.inter(
                    fontSize: 13, color: Colors.white38, height: 1.4),
              ),
              const SizedBox(height: 28),
              ...q.options.map((opt) {
                final selected = _answers[_step] == opt;
                return GestureDetector(
                  onTap: () => _selectAnswer(opt),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFF6C5CE7)
                          : Colors.white.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? const Color(0xFF6C5CE7)
                            : Colors.white12,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            opt,
                            style: GoogleFonts.inter(
                              color: selected
                                  ? Colors.white
                                  : Colors.white70,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (selected)
                          const Icon(Icons.check_circle_rounded,
                              color: Colors.white, size: 20),
                      ],
                    ),
                  ),
                );
              }),
              const Spacer(),
              GestureDetector(
                onTap: _next,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: double.infinity,
                  height: 54,
                  decoration: BoxDecoration(
                    color: _answers[_step] != null
                        ? const Color(0xFF6C5CE7)
                        : Colors.white12,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: _answers[_step] != null
                        ? [
                            BoxShadow(
                              color: const Color(0xFF6C5CE7)
                                  .withOpacity(0.4),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ]
                        : [],
                  ),
                  child: Center(
                    child: Text(
                      _step < _questions.length - 1
                          ? 'Avanti'
                          : 'Trova i miei match',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  // Schermata risultati con raccomandanti abbinati
  Widget _buildResults() {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded,
              color: Color(0xFF1A1A2E), size: 22),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'I tuoi match Affyliate',
          style: GoogleFonts.inter(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1A1A2E),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header successo
            Container(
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
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.auto_awesome_rounded,
                        color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Profilo attività creato!',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Abbiamo trovato ${_matches.length} raccomandanti compatibili',
                          style: GoogleFonts.inter(
                              color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Raccomandanti suggeriti per te',
              style: GoogleFonts.inter(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Basati sul profilo della tua attività',
              style: GoogleFonts.inter(
                  fontSize: 13, color: const Color(0xFF888888)),
            ),
            const SizedBox(height: 16),
            ..._matches.map((m) => _buildMatchCard(m)),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                width: double.infinity,
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFF6C5CE7),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6C5CE7).withOpacity(0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    'Vai alla dashboard',
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildMatchCard(_MatchedRecommender m) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04), blurRadius: 10),
        ],
      ),
      child: Row(
        children: [
          // Avatar placeholder con iniziale
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: m.color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                m.name[0],
                style: GoogleFonts.inter(
                  color: m.color,
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      m.name,
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: const Color(0xFF1A1A2E),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${m.match}%',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: m.color,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${m.role} • ${m.location}',
                  style: GoogleFonts.inter(
                      fontSize: 12, color: const Color(0xFF888888)),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: m.match / 100,
                    backgroundColor: m.color.withOpacity(0.1),
                    valueColor: AlwaysStoppedAnimation<Color>(m.color),
                    minHeight: 4,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (m.followers != '—') ...[
                      const Icon(Icons.people_outline_rounded,
                          size: 12, color: Color(0xFFAAAAAA)),
                      const SizedBox(width: 4),
                      Text(
                        '${m.followers} follower',
                        style: GoogleFonts.inter(
                            fontSize: 11,
                            color: const Color(0xFFAAAAAA)),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: m.color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Invia richiesta',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: m.color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Question {
  final String question;
  final List<String> options;
  final IconData icon;
  const _Question(
      {required this.question,
      required this.options,
      required this.icon});
}

class _MatchedRecommender {
  final String name, role, location, followers;
  final int match;
  final Color color;
  const _MatchedRecommender({
    required this.name,
    required this.role,
    required this.location,
    required this.match,
    required this.followers,
    required this.color,
  });
}