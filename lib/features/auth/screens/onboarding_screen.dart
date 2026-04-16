import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

// Schermata di scelta ruolo mostrata al primo accesso.
// In produzione: il ruolo viene salvato su Firebase Auth custom claims
// e letto all'avvio per saltare questa schermata.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  String? _selectedRole;
  late AnimationController _controller;
  late Animation<Offset> _slideAnim;

  final List<_RoleCard> _roles = [
    _RoleCard(
      id: 'attivita',
      icon: Icons.hotel_rounded,
      title: 'Attività',
      subtitle: 'Alberghi, ristoranti e locali\nche cercano collaborazioni',
      color: const Color(0xFF6C5CE7),
    ),
    _RoleCard(
      id: 'raccomandante',
      icon: Icons.people_alt_rounded,
      title: 'Raccomandante',
      subtitle: 'Porta clienti alle attività\ne guadagna sulle collaborazioni',
      color: const Color(0xFF00B894),
    ),
    _RoleCard(
      id: 'cliente',
      icon: Icons.qr_code_scanner_rounded,
      title: 'Cliente',
      subtitle: 'Scopri offerte e vantaggi\nscansionando il QR',
      color: const Color(0xFF0984E3),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onContinue() {
    if (_selectedRole == null) return;
    // Il ruolo viene passato come path param al router
    context.go('/home/$_selectedRole');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      body: SafeArea(
        child: SlideTransition(
          position: _slideAnim,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 48),
                Text(
                  'Chi sei?',
                  style: GoogleFonts.inter(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Scegli il tuo ruolo per personalizzare\nl\'esperienza.',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    color: Colors.white38,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 40),
                // Cards ruolo
                ..._roles.map((role) => _buildRoleCard(role)),
                const Spacer(),
                // Bottone continua
                AnimatedOpacity(
                  opacity: _selectedRole != null ? 1 : 0.3,
                  duration: const Duration(milliseconds: 200),
                  child: GestureDetector(
                    onTap: _onContinue,
                    child: Container(
                      width: double.infinity,
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFF6C5CE7),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: _selectedRole != null
                            ? [
                                BoxShadow(
                                  color:
                                      const Color(0xFF6C5CE7).withOpacity(0.4),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                )
                              ]
                            : [],
                      ),
                      child: Center(
                        child: Text(
                          'Continua',
                          style: GoogleFonts.inter(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCard(_RoleCard role) {
    final isSelected = _selectedRole == role.id;
    return GestureDetector(
      onTap: () => setState(() => _selectedRole = role.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected
              ? role.color.withOpacity(0.15)
              : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? role.color : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: role.color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(role.icon, color: role.color, size: 26),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    role.title,
                    style: GoogleFonts.inter(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    role.subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: Colors.white38,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? role.color : Colors.transparent,
                border: Border.all(
                  color: isSelected ? role.color : Colors.white24,
                  width: 1.5,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check, color: Colors.white, size: 14)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

// Modello locale per le card del ruolo
class _RoleCard {
  final String id;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  const _RoleCard({
    required this.id,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });
}
