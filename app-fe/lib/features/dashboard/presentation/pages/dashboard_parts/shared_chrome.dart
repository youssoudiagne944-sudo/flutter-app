part of '../dashboard_page.dart';

class _ProgressRing extends StatelessWidget {
  final int index;

  const _ProgressRing({required this.index});

  @override
  Widget build(BuildContext context) {
    final values = [0.72, 0.58, 0.42];

    return SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(
        value: values[index % values.length],
        strokeWidth: 3,
        backgroundColor: const Color(0xFFD8DEE8),
        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF26A8FF)),
      ),
    );
  }
}

class _CardSource extends StatelessWidget {
  final String source;
  final MockForYouType type;

  const _CardSource({required this.source, required this.type});

  @override
  Widget build(BuildContext context) {
    final color = type == MockForYouType.scan
        ? const Color(0xFF6257F6)
        : type == MockForYouType.aria
        ? const Color(0xFF2F73F6)
        : const Color(0xFF374151);

    final icon = type == MockForYouType.scan
        ? Icons.qr_code_scanner_rounded
        : type == MockForYouType.aria
        ? Icons.auto_awesome_rounded
        : type == MockForYouType.chat
        ? Icons.notifications_none_rounded
        : Icons.handshake_rounded;

    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 5),
        Text(
          source,
          style: TextStyle(
            color: color,
            fontSize: 13.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _MiniPartnerStack extends StatelessWidget {
  const _MiniPartnerStack();

  @override
  Widget build(BuildContext context) {
    final colors = [
      const Color(0xFFF33B2F),
      const Color(0xFF4A6D65),
      const Color(0xFF17243A),
      const Color(0xFF0F1220),
    ];

    return SizedBox(
      height: 38,
      child: Stack(
        children: [
          for (int i = 0; i < colors.length; i++)
            Positioned(
              left: i * 26,
              child: Transform.rotate(
                angle: -0.14 + (i * 0.07),
                child: Container(
                  width: 34,
                  height: 38,
                  decoration: BoxDecoration(
                    color: colors[i],
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: Colors.white, width: 1.4),
                  ),
                  child: Center(
                    child: Text(
                      'Af',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w900,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DashboardBackground extends StatelessWidget {
  final bool isSender;

  const _DashboardBackground({required this.isSender});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isSender
              ? const [Color(0xFF3B7BFF), Color(0xFF2364E8), Color(0xFF1746B6)]
              : const [
                  Color(0xFF050712),
                  Color(0xFF101426),
                  Color(0xFF221B48),
                  Color(0xFF675AF7),
                ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -120,
            right: -90,
            child: _GlowCircle(
              size: 260,
              color: isSender
                  ? const Color(0xFF84B9FF).withValues(alpha: 0.24)
                  : const Color(0xFF786BFF).withValues(alpha: 0.22),
            ),
          ),
          Positioned(
            bottom: 140,
            left: -130,
            child: _GlowCircle(
              size: 300,
              color: isSender
                  ? const Color(0xFF0B2C7C).withValues(alpha: 0.28)
                  : const Color(0xFFE9E6FF).withValues(alpha: 0.12),
            ),
          ),
          Positioned(
            bottom: -120,
            right: -80,
            child: _GlowCircle(
              size: 280,
              color: isSender
                  ? const Color(0xFF76D6FF).withValues(alpha: 0.24)
                  : const Color(0xFF5E5CF5).withValues(alpha: 0.42),
            ),
          ),
          if (!isSender)
            Positioned(
              top: 120,
              right: -90,
              child: _GlowCircle(
                size: 230,
                color: const Color(0xFFDAD7FF).withValues(alpha: 0.15),
              ),
            ),
        ],
      ),
    );
  }
}

class _GlowCircle extends StatelessWidget {
  final double size;
  final Color color;

  const _GlowCircle({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _PressableScale({required this.child, required this.onTap});

  @override
  State<_PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<_PressableScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.965 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                              ACTIVITY MOCK                                 */
/* -------------------------------------------------------------------------- */
