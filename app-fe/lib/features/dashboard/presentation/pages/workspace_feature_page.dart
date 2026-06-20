import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../widgets/workspace_bottom_bar.dart';

class WorkspaceFeaturePage extends StatelessWidget {
  final String modeSlug;
  final String featureSlug;

  const WorkspaceFeaturePage({
    super.key,
    required this.modeSlug,
    required this.featureSlug,
  });

  @override
  Widget build(BuildContext context) {
    final mode = WorkspaceModeX.fromSlug(modeSlug);
    final feature = WorkspaceNavCatalog.find(mode, featureSlug);

    if (feature == null) {
      return Scaffold(
        body: Center(
          child: Text(
            'Sezione non trovata: $featureSlug',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FC),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 150),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _TopHeader(mode: mode, onBack: () => context.go('/home')),
                  const SizedBox(height: 24),
                  _FeatureHero(mode: mode, feature: feature),
                  const SizedBox(height: 18),
                  const _InfoCard(
                    title: 'Area operativa pronta',
                    body:
                        'La navigazione è attiva e questa pagina è già separata in modo pulito. Ora possiamo costruire qui dentro la funzione reale con controller, datasource e API dedicata senza toccare la dashboard.',
                  ),
                  const SizedBox(height: 14),
                  _ActionPreviewCard(feature: feature),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: WorkspaceBottomBar(
                mode: mode,
                selectedSlug: feature.slug,
                onHomeTap: () => context.go('/home'),
                onItemTap: (item) {
                  context.go('/workspace/${mode.slug}/${item.slug}');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopHeader extends StatelessWidget {
  final WorkspaceMode mode;
  final VoidCallback onBack;

  const _TopHeader({required this.mode, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton.filledTonal(
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Affyliate',
                style: TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF6678F7),
                  letterSpacing: -0.8,
                ),
              ),
              Text(
                'Workspace ${mode.label}',
                style: const TextStyle(
                  color: Color(0xFF697085),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FeatureHero extends StatelessWidget {
  final WorkspaceMode mode;
  final WorkspaceNavItem feature;

  const _FeatureHero({required this.mode, required this.feature});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          colors: [Color(0xFF705AF6), Color(0xFF26C7D7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF705AF6).withValues(alpha: 0.20),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 58,
            width: 58,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(feature.icon, size: 30, color: Colors.white),
          ),
          const SizedBox(height: 18),
          Text(
            feature.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            feature.subtitle,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.95),
              fontSize: 15,
              height: 1.35,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'Modalità ${mode.label}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final String body;

  const _InfoCard({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFE4E7F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Color(0xFF171B2D),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(
              color: Color(0xFF697085),
              fontSize: 14,
              height: 1.45,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionPreviewCard extends StatelessWidget {
  final WorkspaceNavItem feature;

  const _ActionPreviewCard({required this.feature});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F3FC),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: [
          Container(
            height: 54,
            width: 54,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: Colors.white,
            ),
            child: Icon(feature.icon, color: const Color(0xFF6B57F6)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Modulo “${feature.label}” pronto per essere collegato al backend.',
              style: const TextStyle(
                color: Color(0xFF33394D),
                fontWeight: FontWeight.w800,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
