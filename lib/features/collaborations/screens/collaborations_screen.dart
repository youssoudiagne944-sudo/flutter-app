import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Lista collaborazioni con sistema di filtri per stato.
// In produzione i dati arrivano da Firestore con un StreamProvider
// che ascolta la collezione 'collaborations' filtrata per uid.
class CollaborationsScreen extends StatefulWidget {
  const CollaborationsScreen({super.key});

  @override
  State<CollaborationsScreen> createState() => _CollaborationsScreenState();
}

class _CollaborationsScreenState extends State<CollaborationsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Dati mock — sostituire con stream Firestore
  final List<_Collaboration> _collabs = [
    _Collaboration(name: 'Ristorante Da Luigi', type: 'Ristorante', desc: 'Cena romantica • Sconto 15%', status: 'attiva', earned: '€ 240', icon: Icons.restaurant_rounded, color: const Color(0xFFE17055)),
    _Collaboration(name: 'Spa Centrale', type: 'Benessere', desc: 'Trattamento relax 60 min', status: 'attiva', earned: '€ 180', icon: Icons.spa_rounded, color: const Color(0xFF00B894)),
    _Collaboration(name: 'Tour Città Storica', type: 'Esperienze', desc: 'Visita guidata al tramonto', status: 'pending', earned: '—', icon: Icons.tour_rounded, color: const Color(0xFF0984E3)),
    _Collaboration(name: 'Aperitivo Rooftop', type: 'Locale', desc: 'Cocktail di benvenuto incluso', status: 'attiva', earned: '€ 95', icon: Icons.local_bar_rounded, color: const Color(0xFF6C5CE7)),
    _Collaboration(name: 'Noleggio Bici', type: 'Mobilità', desc: 'Giro panoramico 2 ore', status: 'scaduta', earned: '€ 60', icon: Icons.pedal_bike_rounded, color: const Color(0xFFAAAAAA)),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<_Collaboration> _filtered(String status) {
    if (status == 'tutte') return _collabs;
    return _collabs.where((c) => c.status == status).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Header con tab filtri
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Collaborazioni', style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w800, color: const Color(0xFF1A1A2E), letterSpacing: -0.5)),
              const SizedBox(height: 16),
              TabBar(
                controller: _tabController,
                labelStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13),
                unselectedLabelStyle: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 13),
                labelColor: const Color(0xFF6C5CE7),
                unselectedLabelColor: const Color(0xFFAAAAAA),
                indicatorColor: const Color(0xFF6C5CE7),
                indicatorWeight: 2,
                tabs: const [
                  Tab(text: 'Tutte'),
                  Tab(text: 'Attive'),
                  Tab(text: 'In attesa'),
                ],
              ),
            ],
          ),
        ),
        // Lista collaborazioni
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildList('tutte'),
              _buildList('attiva'),
              _buildList('pending'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildList(String filter) {
    final items = _filtered(filter);
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.handshake_outlined, size: 48, color: Color(0xFFCCCCCC)),
            const SizedBox(height: 12),
            Text('Nessuna collaborazione', style: GoogleFonts.inter(color: const Color(0xFFAAAAAA), fontSize: 15)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: items.length,
      itemBuilder: (_, i) => _buildCollabCard(items[i]),
    );
  }

  Widget _buildCollabCard(_Collaboration c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(color: c.color.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
            child: Icon(c.icon, color: c.color, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(c.name, style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14, color: const Color(0xFF1A1A2E))),
                    const Spacer(),
                    _buildStatusBadge(c.status),
                  ],
                ),
                const SizedBox(height: 2),
                Text(c.desc, style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF888888))),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: c.color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                      child: Text(c.type, style: GoogleFonts.inter(fontSize: 11, color: c.color, fontWeight: FontWeight.w600)),
                    ),
                    const Spacer(),
                    Text(c.earned, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF1A1A2E))),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    String label;
    switch (status) {
      case 'attiva':
        color = const Color(0xFF00B894);
        label = 'Attiva';
        break;
      case 'pending':
        color = const Color(0xFFFFBE76);
        label = 'In attesa';
        break;
      default:
        color = const Color(0xFFAAAAAA);
        label = 'Scaduta';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: GoogleFonts.inter(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
    );
  }
}

class _Collaboration {
  final String name, type, desc, status, earned;
  final IconData icon;
  final Color color;
  const _Collaboration({required this.name, required this.type, required this.desc, required this.status, required this.earned, required this.icon, required this.color});
}
