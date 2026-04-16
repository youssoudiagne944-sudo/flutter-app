import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

// Questionario multi-step per costruire il profilo IA del raccomandante.
// Le risposte vengono salvate su Firestore e passate alla Cloud Function
// che chiama OpenAI per generare il vettore di preferenze usato nel matching.
class QuestionnaireScreen extends StatefulWidget {
  const QuestionnaireScreen({super.key});

  @override
  State<QuestionnaireScreen> createState() => _QuestionnaireScreenState();
}

class _QuestionnaireScreenState extends State<QuestionnaireScreen> {
  int _step = 0;
  final Map<int, String> _answers = {};

  final List<_Question> _questions = [
    _Question(
      question: 'In quale settore hai più esperienza?',
      options: ['Ospitalità e alberghi', 'Ristorazione', 'Turismo ed esperienze', 'Benessere e spa', 'Intrattenimento'],
      icon: Icons.work_outline_rounded,
    ),
    _Question(
      question: 'Qual è la tua area geografica principale?',
      options: ['Nord Italia', 'Centro Italia', 'Sud Italia e Isole', 'Tutta Italia', 'Internazionale'],
      icon: Icons.location_on_outlined,
    ),
    _Question(
      question: 'Che tipo di clientela preferisci portare?',
      options: ['Coppie e romantici', 'Famiglie', 'Business traveler', 'Giovani e gruppi', 'Luxury e alto spendente'],
      icon: Icons.people_outline_rounded,
    ),
    _Question(
      question: 'Quante ore a settimana puoi dedicare?',
      options: ['Meno di 5 ore', '5 - 10 ore', '10 - 20 ore', 'Full time'],
      icon: Icons.schedule_outlined,
    ),
    _Question(
      question: 'Qual è il tuo obiettivo principale?',
      options: ['Guadagno extra', 'Attività principale', 'Networking', 'Testare il servizio'],
      icon: Icons.flag_outlined,
    ),
  ];

  void _selectAnswer(String answer) {
    setState(() {
      _answers[_step] = answer;
    });
  }

  void _next() {
    if (_answers[_step] == null) return;
    if (_step < _questions.length - 1) {
      setState(() => _step++);
    } else {
      // In produzione: salvare _answers su Firestore
      // e triggerare la Cloud Function per il calcolo del profilo IA
      _showCompletionDialog();
    }
  }

  void _showCompletionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: const Color(0xFF00B894).withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFF00B894), size: 32),
              ),
              const SizedBox(height: 16),
              Text('Profilo IA aggiornato!', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800, color: const Color(0xFF1A1A2E))),
              const SizedBox(height: 8),
              Text('Stiamo calcolando i tuoi abbinamenti migliori', textAlign: TextAlign.center, style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF888888), height: 1.5)),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () {
                  Navigator.of(context).pop();
                  context.go('/home/raccomandante');
                },
                child: Container(
                  width: double.infinity,
                  height: 50,
                  decoration: BoxDecoration(color: const Color(0xFF6C5CE7), borderRadius: BorderRadius.circular(14)),
                  child: Center(child: Text('Vedi abbinamenti', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w700))),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _questions[_step];
    final progress = (_step + 1) / _questions.length;

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 20),
          onPressed: () => _step > 0 ? setState(() => _step--) : context.pop(),
        ),
        title: Text('${_step + 1} di ${_questions.length}', style: GoogleFonts.inter(color: Colors.white54, fontSize: 14)),
        centerTitle: true,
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
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF6C5CE7)),
                  minHeight: 4,
                ),
              ),
              const SizedBox(height: 36),
              // Icona domanda
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: const Color(0xFF6C5CE7).withOpacity(0.2), borderRadius: BorderRadius.circular(14)),
                child: Icon(q.icon, color: const Color(0xFF6C5CE7), size: 26),
              ),
              const SizedBox(height: 20),
              Text(
                q.question,
                style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.5, height: 1.3),
              ),
              const SizedBox(height: 32),
              // Opzioni di risposta
              ...q.options.map((opt) {
                final selected = _answers[_step] == opt;
                return GestureDetector(
                  onTap: () => _selectAnswer(opt),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: selected ? const Color(0xFF6C5CE7) : Colors.white.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: selected ? const Color(0xFF6C5CE7) : Colors.white12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(opt, style: GoogleFonts.inter(color: selected ? Colors.white : Colors.white70, fontWeight: selected ? FontWeight.w700 : FontWeight.w400, fontSize: 15)),
                        ),
                        if (selected) const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                      ],
                    ),
                  ),
                );
              }),
              const Spacer(),
              // Bottone avanti
              GestureDetector(
                onTap: _next,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: double.infinity,
                  height: 54,
                  decoration: BoxDecoration(
                    color: _answers[_step] != null ? const Color(0xFF6C5CE7) : Colors.white12,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: _answers[_step] != null
                        ? [BoxShadow(color: const Color(0xFF6C5CE7).withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8))]
                        : [],
                  ),
                  child: Center(
                    child: Text(
                      _step < _questions.length - 1 ? 'Avanti' : 'Completa',
                      style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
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
}

class _Question {
  final String question;
  final List<String> options;
  final IconData icon;
  const _Question({required this.question, required this.options, required this.icon});
}
