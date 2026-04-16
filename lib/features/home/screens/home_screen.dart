import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../dashboard/screens/activity_dashboard.dart';
import '../../dashboard/screens/recommender_dashboard.dart';
import '../../collaborations/screens/collaborations_screen.dart';
import '../../qr_scanner/screens/qr_screen.dart';

// Shell principale dell'app con bottom navigation.
// Riceve il ruolo come parametro dal router e adatta
// sia il contenuto che le voci del menu di conseguenza.
class HomeScreen extends StatefulWidget {
  final String role;
  const HomeScreen({super.key, required this.role});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  // Flag di sessione: il questionario first-session viene mostrato
  // una sola volta per ruolo per tutta la durata della sessione app.
  // In produzione: sostituire con un campo Firestore (es. 'onboardingDone')
  // letto dallo UserProvider per persistere tra sessioni.
  static final Set<String> _onboardedRoles = {};

  @override
  void initState() {
    super.initState();
    _maybeShowFirstSessionQuestionnaire();
  }

  void _maybeShowFirstSessionQuestionnaire() {
  if (_onboardedRoles.contains(widget.role)) return;
  if (widget.role != 'attivita' && widget.role != 'raccomandante') return;

  _onboardedRoles.add(widget.role);

  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    if (widget.role == 'attivita') {
      context.push('/questionnaire/activity');
    } else {
      context.push('/questionnaire');
    }
  });
}

  List<Widget> get _screens {
    if (widget.role == 'attivita') {
      return [
        const ActivityDashboard(),
        const CollaborationsScreen(),
        const QrScreen(),
        const _ProfilePlaceholder(),
      ];
    } else if (widget.role == 'raccomandante') {
      return [
        const RecommenderDashboard(),
        const CollaborationsScreen(),
        const QrScreen(),
        const _ProfilePlaceholder(),
      ];
    }
    return [
      const QrScreen(),
      const _ProfilePlaceholder(),
    ];
  }

  List<BottomNavigationBarItem> get _navItems {
    if (widget.role == 'cliente') {
      return const [
        BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner_rounded), label: 'Scan'),
        BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded), label: 'Profilo'),
      ];
    }
    return const [
      BottomNavigationBarItem(
          icon: Icon(Icons.home_rounded), label: 'Home'),
      BottomNavigationBarItem(
          icon: Icon(Icons.handshake_outlined), label: 'Collaborazioni'),
      BottomNavigationBarItem(
          icon: Icon(Icons.qr_code_scanner_rounded), label: 'QR'),
      BottomNavigationBarItem(
          icon: Icon(Icons.person_outline_rounded), label: 'Profilo'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: _buildAppBar(),
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      title: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFF6C5CE7),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.handshake_rounded,
                color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          Text(
            'Affyliate',
            style: GoogleFonts.inter(
              color: const Color(0xFF1A1A2E),
              fontWeight: FontWeight.w800,
              fontSize: 18,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
      actions: [
        Stack(
          children: [
            IconButton(
              icon: const Icon(Icons.notifications_outlined,
                  color: Color(0xFF1A1A2E)),
              onPressed: () {},
            ),
            Positioned(
              right: 10,
              top: 10,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFFE17055),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
        GestureDetector(
          onTap: () => context.go('/onboarding'),
          child: Container(
            margin: const EdgeInsets.only(right: 16),
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFF6C5CE7).withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                widget.role[0].toUpperCase(),
                style: GoogleFonts.inter(
                  color: const Color(0xFF6C5CE7),
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        backgroundColor: Colors.transparent,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF6C5CE7),
        unselectedItemColor: const Color(0xFFBBBBBB),
        selectedLabelStyle:
            GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: GoogleFonts.inter(fontSize: 11),
        items: _navItems,
      ),
    );
  }
}

class _ProfilePlaceholder extends StatelessWidget {
  const _ProfilePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.person_outline_rounded,
              size: 48, color: Color(0xFFCCCCCC)),
          const SizedBox(height: 12),
          Text(
            'Profilo — in sviluppo',
            style: GoogleFonts.inter(
                color: const Color(0xFFAAAAAA), fontSize: 15),
          ),
        ],
      ),
    );
  }
}