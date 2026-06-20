import 'dart:ui';

import 'package:flutter/material.dart';

enum WorkspaceMode { receiver, sender }

extension WorkspaceModeX on WorkspaceMode {
  String get slug => switch (this) {
    WorkspaceMode.receiver => 'receiver',
    WorkspaceMode.sender => 'sender',
  };

  String get label => switch (this) {
    WorkspaceMode.receiver => 'Receiver',
    WorkspaceMode.sender => 'Sender',
  };

  static WorkspaceMode fromSlug(String raw) {
    return raw.toLowerCase() == 'sender'
        ? WorkspaceMode.sender
        : WorkspaceMode.receiver;
  }
}

class WorkspaceNavItem {
  final String slug;
  final String label;
  final IconData icon;
  final String title;
  final String subtitle;

  const WorkspaceNavItem({
    required this.slug,
    required this.label,
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}

class WorkspaceNavCatalog {
  /// Voci operative della bottom bar.
  /// Home NON è qui perché resta fissa a sinistra con onHomeTap.
  static const List<WorkspaceNavItem> mainItems = [
    WorkspaceNavItem(
      slug: 'partnership',
      label: 'Affyliate',
      icon: Icons.handshake_rounded,
      title: 'Affyliate',
      subtitle: 'Partnership, collaborazioni, richieste e accordi.',
    ),
    WorkspaceNavItem(
      slug: 'nexus',
      label: 'Nexus',
      icon: Icons.auto_awesome_rounded,
      title: 'Nexus',
      subtitle: 'La tua intelligenza operativa dedicata.',
    ),
    WorkspaceNavItem(
      slug: 'prenotazioni',
      label: 'Prenotazioni',
      icon: Icons.calendar_month_rounded,
      title: 'Prenotazioni',
      subtitle: 'Clienti, richieste e conversioni.',
    ),
    WorkspaceNavItem(
      slug: 'profilo',
      label: 'Profilo',
      icon: Icons.person_rounded,
      title: 'Profilo',
      subtitle: 'Account, attività, sicurezza e impostazioni.',
    ),
  ];

  static List<WorkspaceNavItem> forMode(WorkspaceMode mode) {
    return mainItems;
  }

  static WorkspaceNavItem? find(WorkspaceMode mode, String slug) {
    for (final item in forMode(mode)) {
      if (item.slug == slug) return item;
    }
    return null;
  }
}

class WorkspaceBottomBar extends StatelessWidget {
  final WorkspaceMode mode;
  final String? selectedSlug;
  final ValueChanged<WorkspaceNavItem> onItemTap;
  final VoidCallback onHomeTap;

  const WorkspaceBottomBar({
    super.key,
    required this.mode,
    required this.selectedSlug,
    required this.onItemTap,
    required this.onHomeTap,
  });

  bool get _isReceiver => mode == WorkspaceMode.receiver;

  @override
  Widget build(BuildContext context) {
    final items = WorkspaceNavCatalog.forMode(mode);
    final safeBottom = MediaQuery.of(context).padding.bottom;
    final isHomeSelected = selectedSlug == null;

    final shellLight = _isReceiver
        ? Colors.white.withValues(alpha: 0.62)
        : const Color(0xFF171B26).withValues(alpha: 0.82);

    final shellDark = _isReceiver
        ? Colors.white.withValues(alpha: 0.26)
        : const Color(0xFF090B12).withValues(alpha: 0.90);

    final borderColor = _isReceiver
        ? Colors.white.withValues(alpha: 0.78)
        : const Color(0xFFD8FF8F).withValues(alpha: 0.22);

    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, 10 + safeBottom),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(36),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 34, sigmaY: 34),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 360),
            curve: Curves.easeOutCubic,
            height: 82,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(36),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [shellLight, shellDark],
              ),
              border: Border.all(color: borderColor, width: 1.15),
              boxShadow: [
                BoxShadow(
                  color: _isReceiver
                      ? const Color(0xFF8EA2FF).withValues(alpha: 0.12)
                      : const Color(0xFFD8FF8F).withValues(alpha: 0.10),
                  blurRadius: 36,
                  offset: const Offset(0, 18),
                ),
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: _isReceiver ? 0.08 : 0.32,
                  ),
                  blurRadius: 30,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  top: -30,
                  left: 26,
                  right: 26,
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(
                            alpha: _isReceiver ? 0.56 : 0.18,
                          ),
                          Colors.white.withValues(alpha: 0.03),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: -24,
                  bottom: -30,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 360),
                    height: 74,
                    width: 175,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        colors: _isReceiver
                            ? [
                                const Color(0xFF8EA2FF).withValues(alpha: 0.16),
                                const Color(0xFF8DEAF2).withValues(alpha: 0.28),
                              ]
                            : [
                                const Color(0xFFD8FF8F).withValues(alpha: 0.23),
                                const Color(0xFFB7AEFF).withValues(alpha: 0.16),
                              ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 7,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _WorkspaceDockButton(
                          mode: mode,
                          icon: Icons.home_rounded,
                          label: 'Home',
                          selected: isHomeSelected,
                          onTap: onHomeTap,
                        ),
                      ),
                      const SizedBox(width: 4),
                      for (final item in items) ...[
                        Expanded(
                          child: _WorkspaceDockButton(
                            mode: mode,
                            icon: item.icon,
                            label: item.label,
                            selected: selectedSlug == item.slug,
                            onTap: () => onItemTap(item),
                          ),
                        ),
                        if (item != items.last) const SizedBox(width: 4),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkspaceDockButton extends StatelessWidget {
  final WorkspaceMode mode;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _WorkspaceDockButton({
    required this.mode,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  bool get _isReceiver => mode == WorkspaceMode.receiver;

  @override
  Widget build(BuildContext context) {
    final content = _isReceiver
        ? const Color(0xFF222638)
        : const Color(0xFFFAFFE9);

    final inactive = _isReceiver
        ? const Color(0xFF697085)
        : const Color(0xFFD0D8EA);

    return InkWell(
      borderRadius: BorderRadius.circular(28),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: _isReceiver
                      ? [
                          Colors.white.withValues(alpha: 0.72),
                          Colors.white.withValues(alpha: 0.32),
                        ]
                      : [
                          const Color(0xFFD8FF8F).withValues(alpha: 0.23),
                          const Color(0xFFB7AEFF).withValues(alpha: 0.18),
                        ],
                )
              : null,
          border: Border.all(
            color: selected
                ? (_isReceiver
                      ? Colors.white.withValues(alpha: 0.88)
                      : const Color(0xFFD8FF8F).withValues(alpha: 0.32))
                : Colors.transparent,
            width: 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: _isReceiver
                        ? const Color(0xFF8EA2FF).withValues(alpha: 0.10)
                        : const Color(0xFFD8FF8F).withValues(alpha: 0.10),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: selected ? 23 : 21,
              color: selected ? content : inactive,
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected ? content : inactive,
                  fontSize: selected ? 11.2 : 10.5,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w800,
                  letterSpacing: -0.18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
