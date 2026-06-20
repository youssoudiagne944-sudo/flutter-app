import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_brand.dart';

class IntroPage extends StatefulWidget {
  const IntroPage({super.key});

  @override
  State<IntroPage> createState() => _IntroPageState();
}

class _IntroPageState extends State<IntroPage> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  final List<_SlideData> _slides = const [
    _SlideData(
      badge: 'NETWORK',
      title: 'Crea una rete che porta clienti.',
      subtitle:
          'Affyliate collega aziende vicine e compatibili: hotel, ristoranti, studi, servizi e professionisti possono stringere collaborazioni reali, eleganti e misurabili.',
      highlight:
          'Ogni collaborazione apre un nuovo flusso: più clienti, più relazioni, più fatturato.',
      icon: Icons.hub_rounded,
      visualType: _VisualType.network,
    ),
    _SlideData(
      badge: 'ARIA AI',
      title: 'La nostra IA cerca partner nel tuo stesso giro.',
      subtitle:
          'ARIA analizza zona, settore, compatibilità e potenziale commerciale per proporti attività vicine con cui vale davvero la pena collaborare.',
      highlight:
          'Un ristorante può ricevere clienti ogni giorno da hotel, B&B, tour, palestre e attività già frequentate dal suo pubblico ideale.',
      icon: Icons.auto_awesome_rounded,
      visualType: _VisualType.ai,
    ),
    _SlideData(
      badge: 'QR FLOW',
      title: 'Mandare clienti diventa semplicissimo.',
      subtitle:
          'Quando due aziende collaborano, Affyliate genera QR code dedicati. Il cliente li scansiona e accede a vantaggi o sconti esclusivi nati da quella collaborazione.',
      highlight:
          'Tutto è digitale, ordinato e tracciabile: meno confusione, più conversioni.',
      icon: Icons.qr_code_2_rounded,
      visualType: _VisualType.qr,
    ),
    _SlideData(
      badge: 'WIN-WIN',
      title: 'È un sistema che premia tutti.',
      subtitle:
          'L’Owner riceve clienti, l’Host genera commissioni, il cliente ottiene un vantaggio concreto. Ogni relazione può trasformarsi in un flusso economico intelligente.',
      highlight:
          'Un hotel manda a un ristorante. Un medico indirizza a un radiologo. Un’attività riceve clienti e può anche inviarne ad altri guadagnando sul flusso.',
      icon: Icons.workspace_premium_rounded,
      visualType: _VisualType.reward,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentIndex == _slides.length - 1) {
      context.go('/register');
      return;
    }

    _pageController.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  void _goToLogin() {
    context.go('/login');
  }

  void _goToRegister() {
    context.go('/register');
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentIndex == _slides.length - 1;

    return Scaffold(
      backgroundColor: AppBrand.background,
      body: SafeArea(
        child: Stack(
          children: [
            const _IntroBackground(),
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                  child: Row(
                    children: [
                      ShaderMask(
                        shaderCallback: (bounds) {
                          return AppBrand.primaryGradient.createShader(bounds);
                        },
                        child: const Text(
                          'Affyliate',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 35,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1.4,
                          ),
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: _goToLogin,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.64),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.88),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.06),
                                blurRadius: 18,
                                offset: const Offset(0, 9),
                              ),
                            ],
                          ),
                          child: const Text(
                            'Accedi',
                            style: TextStyle(
                              color: AppBrand.textSecondary,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'L’app migliore amica dell’impresa.',
                      style: TextStyle(
                        color: AppBrand.textSecondary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: (index) {
                      setState(() {
                        _currentIndex = index;
                      });
                    },
                    itemBuilder: (context, index) {
                      final slide = _slides[index];

                      return Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 580),
                            child: _SlideCard(slide: slide),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 580),
                    child: _BottomPanel(
                      currentIndex: _currentIndex,
                      total: _slides.length,
                      isLast: isLast,
                      onNext: _next,
                      onRegister: _goToRegister,
                      onLogin: _goToLogin,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum _VisualType { network, ai, qr, reward }

class _SlideData {
  final String badge;
  final String title;
  final String subtitle;
  final String highlight;
  final IconData icon;
  final _VisualType visualType;

  const _SlideData({
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.highlight,
    required this.icon,
    required this.visualType,
  });
}

class _SlideCard extends StatelessWidget {
  final _SlideData slide;

  const _SlideCard({required this.slide});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 500),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.98),
            const Color(0xFFF7F9FF).withValues(alpha: 0.96),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: Colors.white.withValues(alpha: 0.88)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6257F6).withValues(alpha: 0.13),
            blurRadius: 34,
            offset: const Offset(0, 18),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Badge(text: slide.badge),
            const SizedBox(height: 14),
            _VisualHero(icon: slide.icon, visualType: slide.visualType),
            const SizedBox(height: 14),
            const _IntroSignalStrip(),
            const SizedBox(height: 18),
            Text(
              slide.title,
              style: const TextStyle(
                color: AppBrand.textPrimary,
                fontWeight: FontWeight.w900,
                fontSize: 29,
                letterSpacing: -0.6,
                height: 1.05,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              slide.subtitle,
              style: const TextStyle(
                color: AppBrand.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 15,
                height: 1.40,
              ),
            ),
            const SizedBox(height: 20),
            _HighlightBox(text: slide.highlight),
            const SizedBox(height: 16),
            const _FeatureRow(
              icon: Icons.handshake_rounded,
              text: 'Collaborazioni interne tra aziende',
            ),
            const _FeatureRow(
              icon: Icons.travel_explore_rounded,
              text: 'Partner vicini suggeriti in modo intelligente',
            ),
            const _FeatureRow(
              icon: Icons.qr_code_scanner_rounded,
              text: 'QR per offerte esclusive e tracciate',
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;

  const _Badge({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppBrand.primary.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppBrand.primary.withValues(alpha: 0.10)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppBrand.primary,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.1,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _VisualHero extends StatelessWidget {
  final IconData icon;
  final _VisualType visualType;

  const _VisualHero({required this.icon, required this.visualType});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Container(
        height: 202,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0A1024), Color(0xFF30206F), Color(0xFF2F73F6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: AppBrand.primary.withValues(alpha: 0.22),
              blurRadius: 26,
              offset: const Offset(0, 13),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: -40,
              right: -20,
              child: _SoftGlow(
                size: 120,
                color: AppBrand.accent.withValues(alpha: 0.20),
              ),
            ),
            Positioned(
              bottom: -55,
              left: -10,
              child: _SoftGlow(
                size: 150,
                color: AppBrand.primary.withValues(alpha: 0.18),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _buildVisual(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVisual() {
    switch (visualType) {
      case _VisualType.network:
        return Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _NetworkPainter())),
            const Positioned(
              left: 6,
              top: 18,
              child: _PartnerChip(
                label: 'Hotel',
                subtitle: 'ospiti',
                icon: Icons.hotel_rounded,
              ),
            ),
            const Positioned(
              right: 6,
              top: 18,
              child: _PartnerChip(
                label: 'Ristorante',
                subtitle: 'tavoli',
                icon: Icons.restaurant_rounded,
              ),
            ),
            const Positioned(
              left: 18,
              bottom: 12,
              child: _PartnerChip(
                label: 'Studio',
                subtitle: 'clienti',
                icon: Icons.medical_services_rounded,
              ),
            ),
            const Positioned(
              right: 18,
              bottom: 12,
              child: _PartnerChip(
                label: 'Tour',
                subtitle: 'esperienze',
                icon: Icons.map_rounded,
              ),
            ),
            Center(
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  gradient: AppBrand.primaryGradient,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.34),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppBrand.accent.withValues(alpha: 0.35),
                      blurRadius: 30,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                    SizedBox(height: 4),
                    Text(
                      'ARIA',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );

      case _VisualType.ai:
        return Row(
          children: [
            Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 40,
              ),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _AlgorithmLine(widthFactor: 0.92),
                  SizedBox(height: 10),
                  _AlgorithmLine(widthFactor: 0.68),
                  SizedBox(height: 10),
                  _AlgorithmLine(widthFactor: 0.84),
                  SizedBox(height: 16),
                  Text(
                    'Match intelligente vicino a te',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

      case _VisualType.qr:
        return Row(
          children: [
            Container(
              width: 110,
              height: 110,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
              ),
              child: const Icon(
                Icons.qr_code_2_rounded,
                color: AppBrand.textPrimary,
                size: 74,
              ),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'QR della collaborazione',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 17,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Il cliente scansiona e sblocca l’offerta nata da quella partnership.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

      case _VisualType.reward:
        return const Row(
          children: [
            Expanded(
              child: _RewardPill(
                label: 'Owner',
                value: 'clienti',
                icon: Icons.storefront_rounded,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _RewardPill(
                label: 'Host',
                value: 'fee',
                icon: Icons.handshake_rounded,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _RewardPill(
                label: 'Cliente',
                value: 'sconti',
                icon: Icons.local_offer_rounded,
              ),
            ),
          ],
        );
    }
  }
}

class _IntroSignalStrip extends StatelessWidget {
  const _IntroSignalStrip();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Expanded(
          child: _IntroSignalTile(
            label: 'Partner',
            value: 'AI',
            icon: Icons.auto_awesome_rounded,
          ),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _IntroSignalTile(
            label: 'QR',
            value: 'Flow',
            icon: Icons.qr_code_2_rounded,
          ),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _IntroSignalTile(
            label: 'Payout',
            value: 'Split',
            icon: Icons.payments_rounded,
          ),
        ),
      ],
    );
  }
}

class _IntroSignalTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _IntroSignalTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4FF),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppBrand.primary, size: 20),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppBrand.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppBrand.textSecondary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PartnerChip extends StatelessWidget {
  final String label;
  final String subtitle;
  final IconData icon;

  const _PartnerChip({
    required this.label,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 108,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.68),
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NetworkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final points = [
      Offset(size.width * 0.18, size.height * 0.28),
      Offset(size.width * 0.82, size.height * 0.28),
      Offset(size.width * 0.24, size.height * 0.78),
      Offset(size.width * 0.78, size.height * 0.78),
    ];

    final glowPaint = Paint()
      ..color = AppBrand.accent.withValues(alpha: 0.18)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.24)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    for (final point in points) {
      canvas.drawLine(center, point, glowPaint);
      canvas.drawLine(center, point, linePaint);
    }

    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.82);

    for (final point in points) {
      canvas.drawCircle(point, 3.5, dotPaint);
    }

    canvas.drawCircle(center, 4.5, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AlgorithmLine extends StatelessWidget {
  final double widthFactor;

  const _AlgorithmLine({required this.widthFactor});

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: 9,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}

class _RewardPill extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _RewardPill({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 128,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _HighlightBox extends StatelessWidget {
  final String text;

  const _HighlightBox({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppBrand.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppBrand.primary.withValues(alpha: 0.10)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.bolt_rounded, color: AppBrand.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppBrand.textPrimary,
                fontWeight: FontWeight.w800,
                height: 1.32,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _FeatureRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        children: [
          Icon(icon, size: 21, color: AppBrand.success),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppBrand.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomPanel extends StatelessWidget {
  final int currentIndex;
  final int total;
  final bool isLast;
  final VoidCallback onNext;
  final VoidCallback onRegister;
  final VoidCallback onLogin;

  const _BottomPanel({
    required this.currentIndex,
    required this.total,
    required this.isLast,
    required this.onNext,
    required this.onRegister,
    required this.onLogin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.82)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 28,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              total,
              (index) => _DotIndicator(isActive: index == currentIndex),
            ),
          ),
          const SizedBox(height: 16),
          _GradientButton(
            text: isLast ? 'Inizia ora' : 'Continua',
            onPressed: isLast ? onRegister : onNext,
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: onLogin,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
              backgroundColor: Colors.white.withValues(alpha: 0.72),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: const Text(
              'Ho già un account',
              style: TextStyle(
                color: AppBrand.textPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DotIndicator extends StatelessWidget {
  final bool isActive;

  const _DotIndicator({required this.isActive});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: isActive ? 26 : 8,
      height: 8,
      decoration: BoxDecoration(
        color: isActive ? AppBrand.primary : AppBrand.border,
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;

  const _GradientButton({required this.text, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: AppBrand.primaryGradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppBrand.accentShadow,
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(double.infinity, 54),
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
        ),
      ),
    );
  }
}

class _IntroBackground extends StatelessWidget {
  const _IntroBackground();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: -140,
          right: -110,
          child: _SoftGlow(
            size: 280,
            color: AppBrand.primary.withValues(alpha: 0.16),
          ),
        ),
        Positioned(
          top: 260,
          left: -150,
          child: _SoftGlow(
            size: 240,
            color: AppBrand.accent.withValues(alpha: 0.12),
          ),
        ),
        Positioned(
          bottom: -140,
          right: -100,
          child: _SoftGlow(
            size: 260,
            color: AppBrand.primaryDark.withValues(alpha: 0.10),
          ),
        ),
      ],
    );
  }
}

class _SoftGlow extends StatelessWidget {
  final double size;
  final Color color;

  const _SoftGlow({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
