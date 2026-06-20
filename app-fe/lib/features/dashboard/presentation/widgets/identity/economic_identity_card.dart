import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class EconomicIdentity {
  final String affyId;
  final String displayName;
  final String subtitle;
  final String sector;
  final String category;
  final String city;
  final String country;
  final String countryCode;
  final String about;
  final String mode;
  final bool verified;
  final double affyRating;
  final int activeAffyCount;
  final int clientsMoved;
  final double trustPercent;
  final List<String> tags;
  final List<String> languages;
  final String memberSince;
  final String headquarters;
  final String? website;
  final String? bannerUrl;
  final String? logoUrl;

  const EconomicIdentity({
    required this.affyId,
    required this.displayName,
    required this.subtitle,
    required this.sector,
    required this.category,
    required this.city,
    required this.country,
    required this.countryCode,
    required this.about,
    required this.mode,
    required this.verified,
    required this.affyRating,
    required this.activeAffyCount,
    required this.clientsMoved,
    required this.trustPercent,
    required this.tags,
    required this.languages,
    required this.memberSince,
    required this.headquarters,
    this.website,
    this.bannerUrl,
    this.logoUrl,
  });

  String get compactRoleLabel {
    if (mode == 'both') return 'Sender · Receiver';
    if (mode == 'sender') return 'Sender';
    if (mode == 'receiver') return 'Receiver';
    return 'Active';
  }

  factory EconomicIdentity.fromJson(Map<String, dynamic> json) {
    return EconomicIdentity(
      affyId: '${json['affyId'] ?? json['affy_id'] ?? 'AFFY-GLOBAL-0001'}',
      displayName:
          '${json['displayName'] ?? json['display_name'] ?? 'Affyliate Partner'}',
      subtitle:
          '${json['subtitle'] ?? json['businessType'] ?? json['business_type'] ?? 'Economic Entity'}',
      sector: '${json['sector'] ?? 'Global Business'}',
      category: '${json['category'] ?? 'Business'}',
      city: '${json['city'] ?? 'Global'}',
      country: '${json['country'] ?? 'World'}',
      countryCode: '${json['countryCode'] ?? json['country_code'] ?? 'GL'}',
      about:
          '${json['about'] ?? json['description'] ?? 'Verified economic identity inside the Affyliate ecosystem.'}',
      mode: '${json['mode'] ?? 'both'}',
      verified: json['verified'] == true,
      affyRating: _toDouble(json['affyRating'] ?? json['affy_rating'], 0),
      activeAffyCount: _toInt(
        json['activeAffyCount'] ?? json['active_affy_count'],
        0,
      ),
      clientsMoved: _toInt(json['clientsMoved'] ?? json['clients_moved'], 0),
      trustPercent: _toDouble(json['trustPercent'] ?? json['trust_percent'], 0),
      tags: _toStringList(json['tags']),
      languages: _toStringList(json['languages'], fallback: const ['EN']),
      memberSince: '${json['memberSince'] ?? json['member_since'] ?? '-'}',
      headquarters: '${json['headquarters'] ?? json['hq'] ?? '-'}',
      website: json['website']?.toString(),
      bannerUrl:
          json['bannerUrl']?.toString() ?? json['banner_url']?.toString(),
      logoUrl: json['logoUrl']?.toString() ?? json['logo_url']?.toString(),
    );
  }

  static double _toDouble(dynamic value, double fallback) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? fallback;
  }

  static int _toInt(dynamic value, int fallback) {
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? fallback;
  }

  static List<String> _toStringList(
    dynamic value, {
    List<String> fallback = const [],
  }) {
    if (value is List) {
      return value.map((e) => '$e').where((e) => e.trim().isNotEmpty).toList();
    }
    return fallback;
  }

  static EconomicIdentity mockReceiver() {
    return const EconomicIdentity(
      affyId: 'AFFY-IT-CTA-0184',
      displayName: 'Lava Experience Hub',
      subtitle: 'Premium Experience Operator',
      sector: 'Travel & Experiences',
      category: 'Tours / Experiences',
      city: 'Catania',
      country: 'Italy',
      countryCode: 'IT',
      about:
          'Operator specializzato in esperienze locali, tour e attività premium. Riceve traffico qualificato dai partner e lo trasforma in prenotazioni tracciate.',
      mode: 'both',
      verified: true,
      affyRating: 96.8,
      activeAffyCount: 14,
      clientsMoved: 342,
      trustPercent: 98.9,
      tags: ['Etna', 'Travel', 'Premium', 'Lifestyle'],
      languages: ['IT', 'EN', 'ES'],
      memberSince: '2026',
      headquarters: 'Catania, IT',
      website: 'lavaexperience.it',
    );
  }

  static EconomicIdentity mockSender() {
    return const EconomicIdentity(
      affyId: 'AFFY-IT-TAO-0503',
      displayName: 'Blue Coast Stay',
      subtitle: 'Boutique Hospitality Brand',
      sector: 'Hospitality',
      category: 'Boutique Hotel',
      city: 'Taormina',
      country: 'Italy',
      countryCode: 'IT',
      about:
          'Struttura ricettiva premium con ospiti internazionali. Genera traffico qualificato per partner locali e monetizza ogni collaborazione confermata.',
      mode: 'both',
      verified: true,
      affyRating: 92.4,
      activeAffyCount: 18,
      clientsMoved: 516,
      trustPercent: 97.1,
      tags: ['Hospitality', 'Luxury', 'Travel', 'Concierge'],
      languages: ['IT', 'EN', 'FR'],
      memberSince: '2026',
      headquarters: 'Taormina, IT',
      website: 'bluecoaststay.it',
    );
  }
}

class EconomicIdentityBadge extends StatelessWidget {
  final EconomicIdentity identity;
  final bool expanded;
  final VoidCallback onTap;
  final VoidCallback? onCreateAffy;
  final VoidCallback? onViewHub;

  const EconomicIdentityBadge({
    super.key,
    required this.identity,
    required this.expanded,
    required this.onTap,
    this.onCreateAffy,
    this.onViewHub,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 340),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: expanded
          ? _OpenIdentityBadge(
              key: const ValueKey('open_badge'),
              identity: identity,
              onTap: onTap,
              onCreateAffy: onCreateAffy,
              onViewHub: onViewHub,
            )
          : _CompactIdentityBadge(
              key: const ValueKey('compact_badge'),
              identity: identity,
              onTap: onTap,
            ),
    );
  }
}

class _CompactIdentityBadge extends StatelessWidget {
  final EconomicIdentity identity;
  final VoidCallback onTap;

  const _CompactIdentityBadge({
    super.key,
    required this.identity,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 238,
      width: double.infinity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Ink(
            decoration: _badgeDecoration(),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: Stack(
                children: [
                  Positioned.fill(child: _WarmPaperTexture()),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 96,
                    child: _CompactHero(identity: identity),
                  ),
                  Positioned(
                    top: 78,
                    left: 18,
                    child: _SmallLogo(identity: identity),
                  ),
                  Positioned(
                    top: 105,
                    left: 98,
                    right: 96,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          identity.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF26221A),
                            fontSize: 23,
                            height: 1,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.7,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          identity.subtitle.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF7C6C49),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.7,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 92,
                    right: 18,
                    child: _CompactRating(rating: identity.affyRating),
                  ),
                  Positioned(
                    left: 18,
                    right: 18,
                    bottom: 54,
                    child: Row(
                      children: [
                        Expanded(
                          child: _CompactPill(
                            icon: Icons.category_rounded,
                            text: identity.sector,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _CompactPill(
                            icon: Icons.place_rounded,
                            text: '${identity.city}, ${identity.countryCode}',
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 18,
                    right: 18,
                    bottom: 14,
                    child: Row(
                      children: [
                        Expanded(
                          child: _RoleMiniPill(
                            icon: Icons.near_me_rounded,
                            label: 'Sender',
                            active:
                                identity.mode == 'sender' ||
                                identity.mode == 'both',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _RoleMiniPill(
                            icon: Icons.inbox_rounded,
                            label: 'Receiver',
                            active:
                                identity.mode == 'receiver' ||
                                identity.mode == 'both',
                          ),
                        ),
                        const SizedBox(width: 8),
                        _VerifiedMini(verified: identity.verified),
                      ],
                    ),
                  ),
                  Positioned(top: 13, right: 14, child: _AffySeal(size: 34)),
                  Positioned(
                    top: 13,
                    left: 14,
                    child: _IdMicroPill(text: identity.affyId),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OpenIdentityBadge extends StatelessWidget {
  final EconomicIdentity identity;
  final VoidCallback onTap;
  final VoidCallback? onCreateAffy;
  final VoidCallback? onViewHub;

  const _OpenIdentityBadge({
    super.key,
    required this.identity,
    required this.onTap,
    this.onCreateAffy,
    this.onViewHub,
  });

  @override
  Widget build(BuildContext context) {
    return Ink(
      decoration: _badgeDecoration(),
      child: InkWell(
        borderRadius: BorderRadius.circular(32),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: Stack(
            children: [
              Positioned.fill(child: _WarmPaperTexture()),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _OpenHero(identity: identity),
                  Transform.translate(
                    offset: const Offset(0, -40),
                    child: _BigRatingMedallion(rating: identity.affyRating),
                  ),
                  Transform.translate(
                    offset: const Offset(0, -24),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _LargePill(
                                  icon: Icons.place_rounded,
                                  text:
                                      '${identity.city}, ${identity.countryCode}',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _LargePill(
                                  icon: Icons.category_rounded,
                                  text: identity.sector,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _LargeRolePill(
                                  icon: Icons.near_me_rounded,
                                  title: 'Sender',
                                  active:
                                      identity.mode == 'sender' ||
                                      identity.mode == 'both',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _LargeRolePill(
                                  icon: Icons.inbox_rounded,
                                  title: 'Receiver',
                                  active:
                                      identity.mode == 'receiver' ||
                                      identity.mode == 'both',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _OpenAbout(identity: identity),
                          const SizedBox(height: 14),
                          _MetricBlackBar(identity: identity),
                          const SizedBox(height: 14),
                          _TagStrip(tags: identity.tags),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _GoldButton(
                                  label: 'Create Affy',
                                  onTap: onCreateAffy,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _GoldButton(
                                  label: 'View Hub',
                                  onTap: onViewHub,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: 1,
                                  color: const Color(0xFFC7D0DA),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  'AFFYLIATE',
                                  style: TextStyle(
                                    color: Color(0xFF9B7D3A),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 3,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  height: 1,
                                  color: const Color(0xFFC7D0DA),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(top: 14, right: 14, child: _AffySeal(size: 40)),
            ],
          ),
        ),
      ),
    );
  }
}

BoxDecoration _badgeDecoration() {
  return BoxDecoration(
    color: const Color(0xFFF5F7FA),
    borderRadius: BorderRadius.circular(32),
    border: Border.all(color: const Color(0xFF9AA6B2), width: 1.15),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.16),
        blurRadius: 28,
        offset: const Offset(0, 16),
      ),
      BoxShadow(
        color: const Color(0xFF94A3B8).withValues(alpha: 0.14),
        blurRadius: 20,
        offset: const Offset(0, 8),
      ),
    ],
  );
}

class _WarmPaperTexture extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF9F4E9), Color(0xFFF1E4C9), Color(0xFFF8F2E6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        backgroundBlendMode: BlendMode.softLight,
      ),
      child: CustomPaint(painter: _FineLinesPainter()),
    );
  }
}

class _FineLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF9AA6B2).withValues(alpha: 0.07)
      ..strokeWidth = 0.7;

    for (double y = 10; y < size.height; y += 11) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y + 24), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CompactHero extends StatelessWidget {
  final EconomicIdentity identity;

  const _CompactHero({required this.identity});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        _HeroImage(identity: identity),
        Container(color: Colors.black.withValues(alpha: 0.58)),
        Positioned(
          left: 98,
          right: 58,
          bottom: 18,
          child: Text(
            identity.displayName.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFFEAD9A0),
              fontSize: 17,
              fontWeight: FontWeight.w400,
              letterSpacing: 5.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _OpenHero extends StatelessWidget {
  final EconomicIdentity identity;

  const _OpenHero({required this.identity});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 188,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _HeroImage(identity: identity),
          Container(color: Colors.black.withValues(alpha: 0.54)),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: 0.70),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.62),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
            ),
          ),
          Positioned(
            top: 28,
            left: 22,
            child: _SmallLogo(identity: identity, large: true),
          ),
          Positioned(
            left: 118,
            right: 24,
            top: 60,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  identity.displayName.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFEAD9A0),
                    fontSize: 28,
                    height: 1,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 7,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  identity.subtitle.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFE9DEC1),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 3.2,
                  ),
                ),
                const SizedBox(height: 11),
                Container(height: 2, width: 80, color: const Color(0xFF3E5F7A)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroImage extends StatelessWidget {
  final EconomicIdentity identity;

  const _HeroImage({required this.identity});

  @override
  Widget build(BuildContext context) {
    if (identity.bannerUrl != null && identity.bannerUrl!.trim().isNotEmpty) {
      return Image.network(
        identity.bannerUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const _FallbackHero(),
      );
    }

    return const _FallbackHero();
  }
}

class _FallbackHero extends StatelessWidget {
  const _FallbackHero();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF111827),
                  const Color(0xFF2E3A4A),
                  const Color(0xFF0F172A),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
        ),
        Positioned(
          right: -18,
          bottom: -42,
          child: Icon(
            Icons.apartment_rounded,
            size: 170,
            color: Colors.white.withValues(alpha: 0.06),
          ),
        ),
      ],
    );
  }
}

class _SmallLogo extends StatelessWidget {
  final EconomicIdentity identity;
  final bool large;

  const _SmallLogo({required this.identity, this.large = false});

  @override
  Widget build(BuildContext context) {
    final size = large ? 72.0 : 58.0;
    final initial = identity.displayName.isNotEmpty
        ? identity.displayName[0]
        : 'A';

    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(large ? 18 : 16),
        border: Border.all(color: const Color(0xFFB8C2CC), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 12,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Center(
        child: Text(
          initial.toUpperCase(),
          style: TextStyle(
            color: const Color(0xFF334155),
            fontSize: large ? 32 : 27,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _CompactRating extends StatelessWidget {
  final double rating;

  const _CompactRating({required this.rating});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 74,
      height: 74,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFF11100D), Color(0xFF2E2619)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: const Color(0xFF8FA1B3), width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF94A3B8).withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'AFFY',
            style: TextStyle(
              color: Color(0xFFEAD9A0),
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
          Text(
            rating.toStringAsFixed(1),
            style: const TextStyle(
              color: Color(0xFFEAD9A0),
              fontSize: 24,
              height: 1,
              fontWeight: FontWeight.w400,
            ),
          ),
          const Text(
            '★★★★★',
            style: TextStyle(
              color: Color(0xFFD2AA50),
              fontSize: 7,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _BigRatingMedallion extends StatelessWidget {
  final double rating;

  const _BigRatingMedallion({required this.rating});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 134,
      width: 134,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFF11100D), Color(0xFF2E2619)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: const Color(0xFF8FA1B3), width: 3),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF94A3B8).withValues(alpha: 0.26),
            blurRadius: 22,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.38),
            blurRadius: 18,
            offset: const Offset(0, 13),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 15,
            child: Text(
              'AFFY RATING',
              style: TextStyle(
                color: const Color(0xFFEAF0F6).withValues(alpha: 0.86),
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
          ),
          Text(
            rating.toStringAsFixed(1),
            style: const TextStyle(
              color: Color(0xFFEAD9A0),
              fontSize: 41,
              fontWeight: FontWeight.w300,
              letterSpacing: -1.2,
            ),
          ),
          const Positioned(
            bottom: 28,
            child: Text(
              'EXCEPTIONAL',
              style: TextStyle(
                color: Color(0xFFEAD9A0),
                fontSize: 8.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.1,
              ),
            ),
          ),
          const Positioned(
            bottom: 13,
            child: Text(
              '★★★★★',
              style: TextStyle(
                color: Color(0xFFD2AA50),
                fontSize: 12,
                letterSpacing: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactPill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _CompactPill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F5F8),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: const Color(0xFFD2D8E0).withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF536579), size: 15),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF2E2B24),
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LargePill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _LargePill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F5F8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFD2D8E0).withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF536579), size: 18),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF2E2B24),
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleMiniPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;

  const _RoleMiniPill({
    required this.icon,
    required this.label,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      decoration: BoxDecoration(
        gradient: active
            ? const LinearGradient(
                colors: [Color(0xFFE9D9AC), Color(0xFFC8A45B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: active ? null : const Color(0xFFF2F5F8),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: const Color(0xFFD2D8E0).withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: const Color(0xFF3E5F7A), size: 14),
          const SizedBox(width: 5),
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: Color(0xFF2E2B24),
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _LargeRolePill extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool active;

  const _LargeRolePill({
    required this.icon,
    required this.title,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        gradient: active
            ? const LinearGradient(
                colors: [Color(0xFFE9D9AC), Color(0xFFC8A45B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: active ? null : const Color(0xFFF2F5F8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFD2D8E0).withValues(alpha: 0.60),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: const Color(0xFF3E5F7A), size: 18),
          const SizedBox(width: 9),
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              color: Color(0xFF2E2B24),
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerifiedMini extends StatelessWidget {
  final bool verified;

  const _VerifiedMini({required this.verified});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 34,
      decoration: BoxDecoration(
        color: verified ? const Color(0xFFEAFBF1) : const Color(0xFFFFF5E8),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: verified ? const Color(0xFFBFE9CD) : const Color(0xFFEED8B8),
        ),
      ),
      child: Icon(
        verified ? Icons.verified_rounded : Icons.info_outline_rounded,
        color: verified ? const Color(0xFF1D9E57) : const Color(0xFFB9852C),
        size: 18,
      ),
    );
  }
}

class _IdMicroPill extends StatelessWidget {
  final String text;

  const _IdMicroPill({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 155),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: const Color(0xFFB8C2CC).withValues(alpha: 0.30),
        ),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Color(0xFFEAD9A0),
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _AffySeal extends StatelessWidget {
  final double size;

  const _AffySeal({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFFF6EBCB), Color(0xFFBFD8FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: const Color(0xFFB8C2CC)),
      ),
      child: Center(
        child: Text(
          'Af',
          style: TextStyle(
            color: const Color(0xFF526274),
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            fontSize: size * 0.34,
          ),
        ),
      ),
    );
  }
}

class _OpenAbout extends StatelessWidget {
  final EconomicIdentity identity;

  const _OpenAbout({required this.identity});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F8FA),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFD2D8E0).withValues(alpha: 0.42),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _AboutColumn(identity: identity)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    _SmallDetail(
                      icon: Icons.grid_view_rounded,
                      label: 'Category',
                      value: identity.category,
                    ),
                    _SmallDetail(
                      icon: Icons.language_rounded,
                      label: 'Languages',
                      value: identity.languages.join(', '),
                    ),
                    _SmallDetail(
                      icon: Icons.calendar_today_rounded,
                      label: 'Since',
                      value: identity.memberSince,
                    ),
                    _SmallDetail(
                      icon: Icons.location_on_outlined,
                      label: 'HQ',
                      value: identity.headquarters,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AboutColumn extends StatelessWidget {
  final EconomicIdentity identity;

  const _AboutColumn({required this.identity});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'ABOUT',
          style: TextStyle(
            color: Color(0xFF2E2B24),
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          identity.about,
          maxLines: 6,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFF312C25),
            fontSize: 11.5,
            height: 1.32,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (identity.website != null) ...[
          const SizedBox(height: 7),
          Text(
            identity.website!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF9F1E1E),
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ],
    );
  }
}

class _SmallDetail extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SmallDetail({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF6B7C8F), size: 16),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              label.toUpperCase(),
              style: const TextStyle(
                color: Color(0xFF4C4538),
                fontSize: 9.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF2E2B24),
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricBlackBar extends StatelessWidget {
  final EconomicIdentity identity;

  const _MetricBlackBar({required this.identity});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF8FA1B3).withValues(alpha: 0.60),
        ),
      ),
      child: Row(
        children: [
          _MetricBlock(
            icon: Icons.groups_rounded,
            value: _formatCount(identity.activeAffyCount),
            label: 'Active Affy',
          ),
          _GoldDivider(),
          _MetricBlock(
            icon: Icons.trending_up_rounded,
            value: _formatCount(identity.clientsMoved),
            label: 'Clients moved',
          ),
          _GoldDivider(),
          _MetricBlock(
            icon: Icons.shield_rounded,
            value: '${identity.trustPercent.toStringAsFixed(1)}%',
            label: 'Trust',
          ),
        ],
      ),
    );
  }

  String _formatCount(int value) {
    if (value >= 1000) {
      final v = value / 1000;
      return '${v.toStringAsFixed(v >= 10 ? 1 : 2)}K';
    }
    return '$value';
  }
}

class _MetricBlock extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _MetricBlock({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: const Color(0xFF8FA1B3), size: 21),
          const SizedBox(width: 6),
          Flexible(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFEAD9A0),
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1.1,
                  ),
                ),
                Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFEAD9A0),
                    fontSize: 7.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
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

class _GoldDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 44,
      color: const Color(0xFF8FA1B3).withValues(alpha: 0.45),
    );
  }
}

class _TagStrip extends StatelessWidget {
  final List<String> tags;

  const _TagStrip({required this.tags});

  @override
  Widget build(BuildContext context) {
    final shown = tags.take(4).toList();

    return Row(
      children: [
        for (int i = 0; i < shown.length; i++) ...[
          Expanded(
            child: Container(
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF6F8FA),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFFD2D8E0).withValues(alpha: 0.42),
                ),
              ),
              child: Text(
                shown[i].toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF2E2B24),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
          if (i != shown.length - 1) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

class _GoldButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const _GoldButton({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFE9D9AC), Color(0xFFC8A45B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: const Color(0xFF6B7C8F)),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              onTap?.call();
            },
            borderRadius: BorderRadius.circular(17),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFF2E2B24),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF2E2B24),
                  size: 19,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
