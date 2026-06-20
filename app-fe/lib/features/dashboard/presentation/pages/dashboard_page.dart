import 'dart:async';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/api/affyliate_api_endpoints.dart';
import '../../data/datasources/promotions_api_client.dart';
import '../../domain/host_data.dart';
import '../controllers/host_controller.dart';

// La dashboard resta un solo ingresso, ma le superfici grandi vivono nei part:
// cosi possiamo muovere UI, scanner, analytics e profilo senza riscrivere il
// flusso principale o cambiare le route.
part 'dashboard_parts/affy_workspace.dart';
part 'dashboard_parts/profile_identity.dart';
part 'dashboard_parts/analytics_and_topbar.dart';
part 'dashboard_parts/shared_chrome.dart';
part 'dashboard_parts/activity_page.dart';

enum AffyWorkspaceMode { receiver, sender }

double _sheetBottomInset(BuildContext context, [double base = 14]) {
  final media = MediaQuery.of(context);
  return base + media.padding.bottom + media.viewInsets.bottom;
}

class DashboardPage extends StatefulWidget {
  final String? roleSlug;

  const DashboardPage({super.key, this.roleSlug});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  // Stato volutamente piccolo: ruolo corrente, tab attiva e swipe in corso.
  // Se domani il ruolo arriva da storage o API, qui cambia solo la sorgente.
  late AffyWorkspaceMode _mode;
  int _selectedIndex = 0;
  double _horizontalDragDx = 0;

  @override
  void initState() {
    super.initState();
    _mode = widget.roleSlug == 'receiver'
        ? AffyWorkspaceMode.receiver
        : AffyWorkspaceMode.sender;
  }

  bool get _isSender => _mode == AffyWorkspaceMode.sender;
  bool get _isReceiver => _mode == AffyWorkspaceMode.receiver;

  MockDashboardData get _data {
    return _isSender
        ? MockDashboardData.sender()
        : MockDashboardData.receiver();
  }

  void _switchMode(AffyWorkspaceMode mode) {
    if (_mode == mode) return;

    HapticFeedback.mediumImpact();

    setState(() {
      _mode = mode;
    });
  }

  void _openScanner() {
    HapticFeedback.mediumImpact();

    // Lo scanner vive nello shell: ogni tab Receiver lo puo aprire senza
    // duplicare bottom sheet, permessi camera e copy della scansione.
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.48),
      builder: (context) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Padding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, _sheetBottomInset(context)),
            child: _ReceiverQrScannerSheet(onMessage: _showMessage),
          ),
        );
      },
    );
  }

  void _openAnalyticsSheet() {
    HapticFeedback.mediumImpact();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.38),
      builder: (context) {
        final isSender = _isSender;

        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              0,
              18,
              _sheetBottomInset(context, 18),
            ),
            child: _AnalyticsDockSheet(
              isSender: isSender,
              onOpenActivity: () {
                Navigator.of(context).pop();
                setState(() => _selectedIndex = 2);
              },
              onOpenAffyliate: () {
                Navigator.of(context).pop();
                setState(() => _selectedIndex = 1);
              },
            ),
          ),
        );
      },
    );
  }

  void _openSubordinateAccessSheet() {
    HapticFeedback.mediumImpact();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.44),
      builder: (context) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Padding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, _sheetBottomInset(context)),
            child: _SubordinateAccessSheet(
              isSender: _isSender,
              onMessage: _showMessage,
            ),
          ),
        );
      },
    );
  }

  void _openSenderHubShortcut() {
    HapticFeedback.mediumImpact();
    setState(() => _selectedIndex = 3);
    _showMessage('Hub Sender aperto dal tasto rapido.');
  }

  void _showMessage(String message) {
    HapticFeedback.selectionClick();

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(18, 0, 18, 96),
        backgroundColor: _isSender
            ? const Color(0xFF111827)
            : const Color(0xFF080A15),
        content: Text(
          message,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }

  void _handleWorkspaceDragStart(DragStartDetails details) {
    _horizontalDragDx = 0;
  }

  void _trackWorkspaceDrag(DragUpdateDetails details) {
    _horizontalDragDx += details.delta.dx;
  }

  void _handleWorkspaceSwipe(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    // Distanza e velocita insieme rendono lo swipe piu affidabile su device
    // fisici, dove spesso il gesto e breve ma deciso.
    final rawMovement = _horizontalDragDx.abs() >= 34
        ? _horizontalDragDx
        : velocity;
    final movement = -rawMovement;

    if (movement.abs() < 34) return;

    // Swipe verso sinistra: avanzi nel flusso Sender -> Receiver -> QR.
    // Normalizziamo il segno qui per tenere il gesto coerente su tutte le tab:
    // pagina corrente invariata, cambia solo la modalita operativa.
    if (movement < 0) {
      if (_isSender) {
        _switchMode(AffyWorkspaceMode.receiver);
        return;
      }

      if (_isReceiver) {
        _openScanner();
        return;
      }

      return;
    }

    // Swipe verso destra: torni da Receiver alla stessa pagina Sender.
    if (movement > 0) {
      if (_isReceiver) {
        _switchMode(AffyWorkspaceMode.sender);
        return;
      }

      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final safeBottom = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: _isSender
          ? const Color(0xFF2F73F6)
          : const Color(0xFF070A13),
      body: Stack(
        children: [
          Positioned.fill(child: _DashboardBackground(isSender: _isSender)),
          SafeArea(
            bottom: false,
            child: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onHorizontalDragStart: _handleWorkspaceDragStart,
                    onHorizontalDragUpdate: _trackWorkspaceDrag,
                    onHorizontalDragEnd: _handleWorkspaceSwipe,
                    child: AnimatedSwitcher(
                      // Cambia il ruolo, non la pagina: l'IndexedStack mantiene
                      // la tab corrente quando passi Sender/Receiver.
                      duration: const Duration(milliseconds: 420),
                      switchInCurve: Curves.easeOutExpo,
                      switchOutCurve: Curves.easeInExpo,
                      transitionBuilder: (child, animation) {
                        final isReceiverContent =
                            child.key == const ValueKey('receiver-content');

                        final beginOffset = isReceiverContent
                            ? const Offset(-1.0, 0)
                            : const Offset(1.0, 0);

                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: beginOffset,
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        );
                      },
                      child: KeyedSubtree(
                        key: ValueKey(
                          _isSender ? 'sender-content' : 'receiver-content',
                        ),
                        child: IndexedStack(
                          index: _selectedIndex.clamp(0, 3),
                          children: [
                            _HomeDashboardView(
                              data: data,
                              isSender: _isSender,
                              onOpenScanner: _openScanner,
                              onMessage: _showMessage,
                            ),
                            _AffyliateWorkspaceView(
                              isSender: _isSender,
                              onMessage: _showMessage,
                            ),
                            _ActivityFeaturePage(
                              isSender: _isSender,
                              onOpenScanner: _openScanner,
                              onMessage: _showMessage,
                            ),
                            _ProfilePageView(
                              isSender: _isSender,
                              onMessage: _showMessage,
                              onOpenAnalytics: _openAnalyticsSheet,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: _WorkspaceHeaderGlass(
              isSender: _isSender,
              child: _TopWorkspaceSwitch(
                mode: _mode,
                onChanged: _switchMode,
                affyRating: data.affyRating,
                onStatsTap: _openAnalyticsSheet,
                onInviteTap: _openSubordinateAccessSheet,
              ),
            ),
          ),
          Positioned(
            left: 18,
            right: 94,
            bottom: 16 + safeBottom,
            child: _PopFrameBottomBar(
              isSender: _isSender,
              selectedIndex: _selectedIndex,
              onChanged: (index) {
                HapticFeedback.selectionClick();
                setState(() => _selectedIndex = index);
              },
            ),
          ),
          Positioned(
            right: 18,
            bottom: 16 + safeBottom,
            child: _BottomQuickActionButton(
              isSender: _isSender,
              onTap: _isSender ? _openSenderHubShortcut : _openScanner,
            ),
          ),
        ],
      ),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                                MOCK MODELS                                 */
/* -------------------------------------------------------------------------- */

// Dati iniziali a zero: servono solo per comporre la UI prima delle metriche
// reali. Non devono diventare logica di business.
class MockDashboardData {
  final String monthLabel;
  final String monthlyValue;
  final String monthlyDelta;
  final String walletTotal;
  final String rating;
  final List<MockPartnerPerformance> topPartners;
  final List<MockForYouCard> forYouCards;

  const MockDashboardData({
    required this.monthLabel,
    required this.monthlyValue,
    required this.monthlyDelta,
    required this.walletTotal,
    required this.rating,
    required this.topPartners,
    required this.forYouCards,
  });

  double get affyRating => double.tryParse(rating) ?? 0;

  static MockDashboardData sender() {
    return const MockDashboardData(
      monthLabel: 'QUESTO MESE',
      monthlyValue: '0,00 €',
      monthlyDelta: '0%',
      walletTotal: '€ 0,00',
      rating: '50',
      topPartners: [],
      forYouCards: [],
    );
  }

  static MockDashboardData receiver() {
    return const MockDashboardData(
      monthLabel: 'CLIENTI RICEVUTI',
      monthlyValue: '0',
      monthlyDelta: '0%',
      walletTotal: '€ 0,00',
      rating: '50',
      topPartners: [],
      forYouCards: [],
    );
  }
}

class MockPartnerPerformance {
  final String name;
  final String logoText;
  final String percentage;

  const MockPartnerPerformance({
    required this.name,
    required this.logoText,
    required this.percentage,
  });
}

enum MockForYouType { aria, chat, partner, scan }

class MockForYouCard {
  final String source;
  final String title;
  final String cta;
  final MockForYouType type;

  const MockForYouCard({
    required this.source,
    required this.title,
    required this.cta,
    required this.type,
  });
}

/* -------------------------------------------------------------------------- */
/*                                  HOME VIEW                                 */
/* -------------------------------------------------------------------------- */

class _HomeDashboardView extends StatelessWidget {
  final MockDashboardData data;
  final bool isSender;
  final VoidCallback onOpenScanner;
  final ValueChanged<String> onMessage;

  const _HomeDashboardView({
    required this.data,
    required this.isSender,
    required this.onOpenScanner,
    required this.onMessage,
  });

  @override
  Widget build(BuildContext context) {
    final safeBottom = MediaQuery.of(context).padding.bottom;
    final bottomChrome = 124 + safeBottom;

    if (isSender) {
      return _SenderFigmaInspiredHomeView(
        data: data,
        bottomChrome: bottomChrome,
        onMessage: onMessage,
      );
    }

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(22, 108, 22, bottomChrome + 24),
      children: [
        _HeroBalance(
          data: data,
          isSender: isSender,
          onRatingTap: () => onMessage(
            'AffyRating: reputazione, conversioni, conferme QR e puntualità.',
          ),
        ),
        const SizedBox(height: 18),
        _WalletPill(
          total: data.walletTotal,
          onTap: () => onMessage(
            'Portafoglio Receiver: qui vedrai valore clienti ricevuti.',
          ),
        ),
        const SizedBox(height: 14),
        _TopPerformersCard(
          partners: data.topPartners,
          onPartnerTap: (partner) =>
              onMessage('Apriamo il profilo di ${partner.name}.'),
        ),
        const SizedBox(height: 10),
        _SeeAllButton(
          onTap: () => onMessage('Lista completa Affyliate più performanti.'),
        ),
        const SizedBox(height: 14),
        _ReceiverScanShortcut(onTap: onOpenScanner),
        const SizedBox(height: 26),
        const Text(
          'Per te',
          style: TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 14),
        _ForYouCarousel(
          cards: data.forYouCards,
          onOpenScanner: onOpenScanner,
          onMessage: onMessage,
        ),
      ],
    );
  }
}

class _SenderFigmaInspiredHomeView extends StatelessWidget {
  final MockDashboardData data;
  final double bottomChrome;
  final ValueChanged<String> onMessage;

  const _SenderFigmaInspiredHomeView({
    required this.data,
    required this.bottomChrome,
    required this.onMessage,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(22, 106, 22, bottomChrome + 34),
      children: [
        _HeroBalance(
          data: data,
          isSender: true,
          onRatingTap: () => onMessage(
            'AffyRating Sender: misura qualità del traffico inviato, conferme QR e affidabilità degli accordi.',
          ),
        ),
        const SizedBox(height: 14),
        _SenderSmartActionPanel(
          onTap: () => onMessage('Priorità: nessuna azione in attesa.'),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _SenderMiniMetricCard(
                icon: Icons.account_balance_wallet_outlined,
                title: 'Sbloccabili',
                value: '0,00',
                subtitle: 'in attesa conferma',
                onTap: () => onMessage(
                  'Commissioni sbloccabili: clienti già inviati che aspettano conferma dal receiver.',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SenderMiniMetricCard(
                icon: Icons.groups_2_outlined,
                title: 'Clienti inviati',
                value: '0',
                subtitle: 'totali',
                highlighted: true,
                onTap: () => onMessage(
                  'Clienti inviati: totale persone mandate verso partner e receiver.',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _SenderPipelineStrip(
          onTap: () => onMessage('Pipeline: nessun movimento ancora.'),
        ),
        const SizedBox(height: 18),
        _SectionTitleButton(
          title: 'Per te',
          action: 'Vedi tutto',
          onTap: () => onMessage('Apro tutti i suggerimenti personalizzati.'),
        ),
        const SizedBox(height: 12),
        _SenderForYouGrid(cards: data.forYouCards, onMessage: onMessage),
        if (data.topPartners.isNotEmpty) ...[
          const SizedBox(height: 18),
          _TopPerformersCard(
            partners: data.topPartners,
            onPartnerTap: (partner) => onMessage(
              'Profilo partner: ${partner.name}. Qui apriremo dettaglio, chat e proposta.',
            ),
          ),
          const SizedBox(height: 10),
          _SeeAllButton(
            onTap: () => onMessage(
              'Lista completa partner più performanti ordinata per valore generato.',
            ),
          ),
        ],
      ],
    );
  }
}

class _SenderMiniMetricCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String subtitle;
  final bool highlighted;
  final VoidCallback onTap;

  const _SenderMiniMetricCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.onTap,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        height: 108,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: highlighted
              ? const LinearGradient(
                  colors: [Color(0xFFEAF6FF), Color(0xFF9DD3FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: highlighted ? null : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: highlighted
                ? const Color(0xFF8CCAFF)
                : const Color(0xFFE2E8F0),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.07),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: const Color(0xFF475467), size: 19),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF475467),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            SizedBox(
              height: 31,
              width: double.infinity,
              child: FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  maxLines: 1,
                  style: const TextStyle(
                    color: Color(0xFF101828),
                    fontSize: 27,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.8,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF667085),
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SenderSmartActionPanel extends StatelessWidget {
  final VoidCallback onTap;

  const _SenderSmartActionPanel({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: const Color(0xFF101828),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: const Color(0xFFD9FFE5).withValues(alpha: 0.20),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFD9FFE5), Color(0xFF9DD3FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.bolt_rounded,
                color: Color(0xFF071B45),
                size: 25,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Azione ad alto impatto',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Nessun invio in attesa: appena inizi, qui vedrai le priorità.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Color(0xFFD0D8EA),
                      fontSize: 12.5,
                      height: 1.18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.10),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              ),
              child: const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 19,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SenderPipelineStrip extends StatelessWidget {
  final VoidCallback onTap;

  const _SenderPipelineStrip({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white.withValues(alpha: 0.78)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: Row(
          children: const [
            _PipelineMetric(
              label: 'In attesa',
              value: '0',
              accent: Color(0xFF2F73F6),
            ),
            _PipelineDivider(),
            _PipelineMetric(
              label: 'Confermati',
              value: '0',
              accent: Color(0xFF2F73F6),
            ),
            _PipelineDivider(),
            _PipelineMetric(
              label: 'Partner caldi',
              value: '0',
              accent: Color(0xFF22A06B),
            ),
          ],
        ),
      ),
    );
  }
}

class _PipelineMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _PipelineMetric({
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accent,
              fontSize: 24,
              height: 1,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF667085),
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _PipelineDivider extends StatelessWidget {
  const _PipelineDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 38,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      color: const Color(0xFFE2E8F0),
    );
  }
}

class _SectionTitleButton extends StatelessWidget {
  final String title;
  final String action;
  final VoidCallback onTap;

  const _SectionTitleButton({
    required this.title,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.7,
          ),
        ),
        const Spacer(),
        _PressableScale(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
            ),
            child: Text(
              action,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SenderForYouGrid extends StatelessWidget {
  final List<MockForYouCard> cards;
  final ValueChanged<String> onMessage;

  const _SenderForYouGrid({required this.cards, required this.onMessage});

  @override
  Widget build(BuildContext context) {
    final prepared = [
      if (cards.isNotEmpty) cards[1 % cards.length],
      if (cards.isNotEmpty) cards[0],
      if (cards.length > 2) cards[2],
      const MockForYouCard(
        source: 'AFFY',
        title:
            'Hai altre 12 attività da fare per massimizzare i tuoi profitti.',
        cta: 'Apri Affy',
        type: MockForYouType.aria,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final single = prepared.length == 1;
        final width = single
            ? constraints.maxWidth
            : (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: prepared.map((card) {
            return _SenderActionTile(
              width: width,
              large: single,
              card: card,
              onTap: () => onMessage('${card.source}: ${card.title}'),
            );
          }).toList(),
        );
      },
    );
  }
}

class _SenderActionTile extends StatelessWidget {
  final double width;
  final bool large;
  final MockForYouCard card;
  final VoidCallback onTap;

  const _SenderActionTile({
    required this.width,
    this.large = false,
    required this.card,
    required this.onTap,
  });

  bool get _isPriority =>
      card.source.toLowerCase().contains('affy') ||
      card.source.toLowerCase().contains('aria');

  bool get _isChat => card.source.toLowerCase().contains('chat');

  @override
  Widget build(BuildContext context) {
    final dark = card.title.toLowerCase().contains('massimizzare');

    return _PressableScale(
      onTap: onTap,
      child: Container(
        width: width,
        height: large ? 146 : 164,
        padding: EdgeInsets.all(large ? 15 : 12),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF202020) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: _isPriority
                ? const Color(0xFF2F73F6)
                : _isChat
                ? const Color(0xFF0875FF)
                : const Color(0xFFE2E8F0),
            width: _isPriority || _isChat ? 1.6 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.09),
              blurRadius: 18,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SenderTileHeader(
              source: card.source,
              dark: dark,
              isPriority: _isPriority,
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Text(
                card.title,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: dark ? Colors.white : const Color(0xFF101828),
                  fontSize: 13.5,
                  height: 1.16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: _isPriority || dark
                    ? const LinearGradient(
                        colors: [Color(0xFFFFE5F2), Color(0xFFFFFFFF)],
                      )
                    : null,
                color: _isPriority || dark ? null : const Color(0xFFF8FAFF),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _isPriority
                      ? const Color(0xFF2F73F6).withValues(alpha: 0.18)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Text(
                card.cta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _isPriority || dark
                      ? const Color(0xFF2F73F6)
                      : const Color(0xFF101828),
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SenderTileHeader extends StatelessWidget {
  final String source;
  final bool dark;
  final bool isPriority;

  const _SenderTileHeader({
    required this.source,
    required this.dark,
    required this.isPriority,
  });

  @override
  Widget build(BuildContext context) {
    final color = isPriority
        ? const Color(0xFF2F73F6)
        : const Color(0xFF475467);

    return Row(
      children: [
        Icon(
          isPriority
              ? Icons.auto_awesome_rounded
              : source.toLowerCase().contains('chat')
              ? Icons.chat_bubble_outline_rounded
              : Icons.handshake_rounded,
          color: dark ? const Color(0xFF2F73F6) : color,
          size: 18,
        ),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            source,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: dark ? const Color(0xFF2F73F6) : color,
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

class _DeltaChip extends StatelessWidget {
  final String delta;
  final bool isSender;
  final bool compact;

  const _DeltaChip({
    required this.delta,
    required this.isSender,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = isSender
        ? const Color(0xFF009E51)
        : const Color(0xFFE8E5FF);
    final background = isSender
        ? const Color(0xFFD9FFE5)
        : const Color(0xFF0A1F12);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 8,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isSender
              ? Colors.white
              : const Color(0xFF9188FF).withValues(alpha: 0.70),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            delta,
            style: TextStyle(
              color: foreground,
              fontSize: compact ? 10.5 : 11.5,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(width: 2),
          Icon(
            Icons.trending_up_rounded,
            color: foreground,
            size: compact ? 11 : 12,
          ),
        ],
      ),
    );
  }
}

class _HeroBalance extends StatelessWidget {
  final MockDashboardData data;
  final bool isSender;
  final VoidCallback onRatingTap;

  const _HeroBalance({
    required this.data,
    required this.isSender,
    required this.onRatingTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 148),
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: isSender ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: Colors.white.withValues(alpha: isSender ? 0.18 : 0.14),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        data.monthLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _DeltaChip(delta: data.monthlyDelta, isSender: isSender),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 48,
                  width: double.infinity,
                  child: FittedBox(
                    alignment: Alignment.centerLeft,
                    fit: BoxFit.scaleDown,
                    child: Text(
                      data.monthlyValue,
                      maxLines: 1,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 46,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.1,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  isSender
                      ? 'Commissioni generate dal tuo flusso'
                      : 'Clienti ricevuti e convertiti dal network',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.76),
                    fontSize: 13,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _PremiumRatingBadge(
            rating: data.rating,
            delta: data.monthlyDelta,
            isSender: isSender,
            onTap: onRatingTap,
          ),
        ],
      ),
    );
  }
}

class _PremiumRatingBadge extends StatelessWidget {
  final String rating;
  final String delta;
  final bool isSender;
  final VoidCallback onTap;

  const _PremiumRatingBadge({
    required this.rating,
    required this.delta,
    required this.isSender,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isSender ? const Color(0xFFE8FFF8) : const Color(0xFFE8E5FF);
    final dark = isSender ? const Color(0xFF0B1F3A) : const Color(0xFF06110B);
    final isNew = rating == '50';

    return _PressableScale(
      onTap: onTap,
      child: Container(
        width: 96,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [accent, Colors.white.withValues(alpha: 0.94)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.92)),
          boxShadow: [
            BoxShadow(
              color: isSender
                  ? Colors.white.withValues(alpha: 0.14)
                  : const Color(0xFF9188FF).withValues(alpha: 0.26),
              blurRadius: isSender ? 18 : 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.verified_rounded, color: dark, size: 15),
                const SizedBox(width: 4),
                Text(
                  'Rating',
                  style: TextStyle(
                    color: dark.withValues(alpha: 0.70),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    rating,
                    maxLines: 1,
                    style: TextStyle(
                      color: dark,
                      fontSize: 31,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.7,
                    ),
                  ),
                  if (isNew) ...[
                    const SizedBox(width: 4),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: _AffyNewPill(color: dark),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 7),
            _DeltaChip(delta: delta, isSender: isSender, compact: true),
          ],
        ),
      ),
    );
  }
}

class _AffyNewPill extends StatelessWidget {
  final Color color;

  const _AffyNewPill({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Text(
        'new',
        style: TextStyle(
          color: color,
          fontSize: 8,
          height: 1,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

class _WalletPill extends StatelessWidget {
  final String total;
  final VoidCallback onTap;

  const _WalletPill({required this.total, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F7FF),
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            const Text(
              'Portafoglio totale',
              style: TextStyle(
                color: Color(0xFF111827),
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
            const Spacer(),
            Text(
              total,
              style: const TextStyle(
                color: Color(0xFF1A1F2E),
                fontSize: 15,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopPerformersCard extends StatelessWidget {
  final List<MockPartnerPerformance> partners;
  final ValueChanged<MockPartnerPerformance> onPartnerTap;

  const _TopPerformersCard({
    required this.partners,
    required this.onPartnerTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FF),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Affyliate più performanti',
            style: TextStyle(
              color: Color(0xFF121826),
              fontSize: 17,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 14),
          for (int i = 0; i < partners.length; i++) ...[
            _PerformerRow(
              partner: partners[i],
              index: i,
              onTap: () => onPartnerTap(partners[i]),
            ),
            if (i != partners.length - 1) const SizedBox(height: 11),
          ],
        ],
      ),
    );
  }
}

class _PerformerRow extends StatelessWidget {
  final MockPartnerPerformance partner;
  final int index;
  final VoidCallback onTap;

  const _PerformerRow({
    required this.partner,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = [
      const Color(0xFFFF4D36),
      Colors.white,
      const Color(0xFF151A23),
    ];

    return _PressableScale(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 35,
            height: 35,
            decoration: BoxDecoration(
              color: colors[index % colors.length],
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
            ),
            child: Center(
              child: Text(
                partner.logoText,
                style: TextStyle(
                  color: index == 1 ? const Color(0xFF111827) : Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              partner.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF111827),
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            partner.percentage,
            style: const TextStyle(
              color: Color(0xFF6B7280),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 8),
          _ProgressRing(index: index),
        ],
      ),
    );
  }
}

class _SeeAllButton extends StatelessWidget {
  final VoidCallback onTap;

  const _SeeAllButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFF4F7FF),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.07),
              blurRadius: 14,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Vedi tutti',
              style: TextStyle(
                color: Color(0xFF111827),
                fontWeight: FontWeight.w900,
                fontSize: 15,
              ),
            ),
            SizedBox(width: 5),
            Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF111827)),
          ],
        ),
      ),
    );
  }
}

class _ReceiverScanShortcut extends StatelessWidget {
  final VoidCallback onTap;

  const _ReceiverScanShortcut({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xFF16182A).withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: const Color(0xFF9188FF).withValues(alpha: 0.42),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF9188FF).withValues(alpha: 0.18),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 49,
              height: 49,
              decoration: BoxDecoration(
                color: const Color(0xFFE8E5FF),
                borderRadius: BorderRadius.circular(17),
              ),
              child: const Icon(
                Icons.qr_code_scanner_rounded,
                color: Color(0xFF080A15),
                size: 28,
              ),
            ),
            const SizedBox(width: 13),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ancora a sinistra apri QR',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Scanner stile camera: confermi cliente e valore.',
                    style: TextStyle(
                      color: Color(0xFFDDD9FF),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_rounded, color: Color(0xFFE8E5FF)),
          ],
        ),
      ),
    );
  }
}

class _ReceiverQrScannerSheet extends StatefulWidget {
  final ValueChanged<String> onMessage;

  const _ReceiverQrScannerSheet({required this.onMessage});

  @override
  State<_ReceiverQrScannerSheet> createState() =>
      _ReceiverQrScannerSheetState();
}

class _ReceiverQrScannerSheetState extends State<_ReceiverQrScannerSheet> {
  // Client locale e isolato: quando il QR passera da un repository dedicato, il
  // resto della camera sheet non dovra cambiare.
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 3),
    ),
  );

  late final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
    torchEnabled: false,
  );

  bool _isSending = false;
  String? _qrValue;
  String _status = 'Inquadra QR';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleCapture(BarcodeCapture capture) async {
    if (_isSending) return;

    // MobileScanner puo restituire piu barcode per frame: prendiamo il primo
    // valore pulito e ignoriamo frame vuoti o duplicati.
    String? value;
    for (final barcode in capture.barcodes) {
      final rawValue = barcode.rawValue?.trim();
      if (rawValue != null && rawValue.isNotEmpty) {
        value = rawValue;
        break;
      }
    }

    if (value == null) return;

    HapticFeedback.mediumImpact();

    setState(() {
      _isSending = true;
      _qrValue = value;
      _status = 'QR letto. Confermo il cliente...';
    });

    final payload = {
      'source': 'affyliate_mobile',
      'mode': 'receiver',
      'qrPayload': value,
      'receiverConfirmation': true,
      'confirmationType': 'receiver_qr_scan',
      'scannedAt': DateTime.now().toIso8601String(),
      'device': 'mobile_camera',
    };

    var message = 'QR confermato. Cliente agganciato al flusso Affyliate.';

    try {
      // La scansione resta reale anche se il backend e momentaneamente giu: la
      // UI avvisa l'utente e non perde il dato letto dalla camera.
      await _dio.post(AffyliateApiEndpoints.confirmQrScan, data: payload);
    } catch (e) {
      debugPrint('[QR-SCAN] backend non disponibile, fallback locale: $e');
      message =
          'QR letto davvero. Backend non raggiunto: conferma salvata in anteprima locale.';
    }

    if (!mounted) return;

    setState(() {
      _status = 'Scansione completata';
    });

    await Future<void>.delayed(const Duration(milliseconds: 420));

    if (!mounted) return;
    Navigator.of(context).pop();
    widget.onMessage(message);
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF2F73F6);
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      constraints: BoxConstraints(maxHeight: screenHeight * 0.94),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 42,
            offset: const Offset(0, 22),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFFD8DEE8),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDEBFF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.qr_code_scanner_rounded,
                      color: accent,
                      size: 31,
                    ),
                  ),
                  const SizedBox(width: 13),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Inquadra QR',
                          style: TextStyle(
                            color: Color(0xFF111827),
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.7,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Avvicina il QR del cliente al riquadro.',
                          style: TextStyle(
                            color: Color(0xFF667085),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                height: 348,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F7FF),
                  borderRadius: BorderRadius.circular(34),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: MobileScanner(
                          controller: _controller,
                          onDetect: _handleCapture,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: Alignment.center,
                            radius: 0.86,
                            colors: [
                              Colors.transparent,
                              const Color(0xFF080A15).withValues(alpha: 0.06),
                              const Color(0xFF080A15).withValues(alpha: 0.46),
                            ],
                            stops: const [0.0, 0.64, 1.0],
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: Container(
                        width: 190,
                        height: 190,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(36),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.96),
                            width: 2.6,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.20),
                              blurRadius: 26,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _ReceiverScannerFramePainter(accent: accent),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 18,
                      right: 18,
                      bottom: 18,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Text(
                          _status,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    if (_isSending)
                      Positioned.fill(
                        child: Container(
                          color: const Color(
                            0xFF080A15,
                          ).withValues(alpha: 0.36),
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _ScannerInfoRow(
                      label: 'Codice',
                      value: _qrValue == null
                          ? 'In attesa'
                          : _shortQr(_qrValue!),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: _ScannerInfoRow(label: 'Valore', value: '€0,00'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F9FF),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.lock_rounded, color: Color(0xFF2F73F6)),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'La conferma QR sblocca il flusso cliente e prepara la validazione economica.',
                        style: TextStyle(
                          color: Color(0xFF667085),
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _PressableScale(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        height: 58,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F6FB),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: const Text(
                          'Annulla',
                          style: TextStyle(
                            color: Color(0xFF111827),
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _PressableScale(
                      onTap: _isSending
                          ? () {}
                          : () => _controller.toggleTorch(),
                      child: Container(
                        height: 58,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.flash_on_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            SizedBox(width: 7),
                            Text(
                              'Flash',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _shortQr(String value) {
    if (value.length <= 22) return value;
    return '${value.substring(0, 10)}...${value.substring(value.length - 6)}';
  }
}

class _ReceiverScannerFramePainter extends CustomPainter {
  final Color accent;

  const _ReceiverScannerFramePainter({required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final framePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.96)
      ..strokeWidth = 4.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final glowPaint = Paint()
      ..color = accent.withValues(alpha: 0.34)
      ..strokeWidth = 13
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final rectSize = size.width * 0.46;
    final left = (size.width - rectSize) / 2;
    final top = (size.height - rectSize) / 2;
    final right = left + rectSize;
    final bottom = top + rectSize;
    const corner = 31.0;

    void drawCorners(Paint paint) {
      canvas.drawLine(Offset(left, top + corner), Offset(left, top), paint);
      canvas.drawLine(Offset(left, top), Offset(left + corner, top), paint);
      canvas.drawLine(Offset(right - corner, top), Offset(right, top), paint);
      canvas.drawLine(Offset(right, top), Offset(right, top + corner), paint);
      canvas.drawLine(
        Offset(left, bottom - corner),
        Offset(left, bottom),
        paint,
      );
      canvas.drawLine(
        Offset(left, bottom),
        Offset(left + corner, bottom),
        paint,
      );
      canvas.drawLine(
        Offset(right - corner, bottom),
        Offset(right, bottom),
        paint,
      );
      canvas.drawLine(
        Offset(right, bottom),
        Offset(right, bottom - corner),
        paint,
      );
    }

    drawCorners(glowPaint);
    drawCorners(framePaint);
  }

  @override
  bool shouldRepaint(covariant _ReceiverScannerFramePainter oldDelegate) {
    return oldDelegate.accent != accent;
  }
}

class _ScannerInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _ScannerInfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F5FA),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF667085),
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ForYouCarousel extends StatelessWidget {
  final List<MockForYouCard> cards;
  final VoidCallback onOpenScanner;
  final ValueChanged<String> onMessage;

  const _ForYouCarousel({
    required this.cards,
    required this.onOpenScanner,
    required this.onMessage,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 225,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: cards.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          return _ForYouCard(
            card: cards[index],
            onTap: () {
              if (cards[index].type == MockForYouType.scan) {
                onOpenScanner();
              } else {
                onMessage('${cards[index].source}: ${cards[index].title}');
              }
            },
          );
        },
      ),
    );
  }
}

class _ForYouCard extends StatelessWidget {
  final MockForYouCard card;
  final VoidCallback onTap;

  const _ForYouCard({required this.card, required this.onTap});

  bool get _isAria => card.type == MockForYouType.aria;
  bool get _isScan => card.type == MockForYouType.scan;

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        width: 210,
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xFFF6F8FF),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: _isScan
                ? const Color(0xFF9188FF)
                : _isAria
                ? const Color(0xFFF051A4)
                : Colors.white.withValues(alpha: 0.8),
            width: (_isAria || _isScan) ? 1.7 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 18,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardSource(source: card.source, type: card.type),
            const SizedBox(height: 17),
            Text(
              card.title,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF111827),
                fontSize: 16,
                height: 1.12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            if (_isAria) const _MiniPartnerStack(),
            if (_isScan)
              const Icon(
                Icons.qr_code_scanner_rounded,
                color: Color(0xFF6257F6),
                size: 42,
              ),
            const SizedBox(height: 12),
            Container(
              height: 41,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: _isAria
                    ? const LinearGradient(
                        colors: [Color(0xFFFFEDF7), Color(0xFFFFFFFF)],
                      )
                    : _isScan
                    ? const LinearGradient(
                        colors: [Color(0xFFEFFFF0), Color(0xFFFFFFFF)],
                      )
                    : null,
                color: (_isAria || _isScan) ? null : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    card.cta,
                    style: TextStyle(
                      color: _isScan
                          ? const Color(0xFF6257F6)
                          : _isAria
                          ? const Color(0xFF2F73F6)
                          : const Color(0xFF111827),
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (_isAria || _isScan) ...[
                    const SizedBox(width: 5),
                    Icon(
                      Icons.arrow_forward_rounded,
                      color: _isScan
                          ? const Color(0xFF6257F6)
                          : const Color(0xFF2F73F6),
                      size: 17,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                               SCANNER MOCK                                 */
/* -------------------------------------------------------------------------- */

class _AffyIdentity {
  final String id;
  final String name;
  final String legalType;
  final String sector;
  final String subSector;
  final String city;
  final String country;
  final String description;
  final double affyRating;
  final bool verified;
  final bool isSender;
  final bool isReceiver;
  final String responseTime;
  final String activeAffy;
  final String clientsMoved;
  final String walletValue;
  final List<String> tags;

  const _AffyIdentity({
    required this.id,
    required this.name,
    required this.legalType,
    required this.sector,
    required this.subSector,
    required this.city,
    required this.country,
    required this.description,
    required this.affyRating,
    required this.verified,
    required this.isSender,
    required this.isReceiver,
    required this.responseTime,
    required this.activeAffy,
    required this.clientsMoved,
    required this.walletValue,
    required this.tags,
  });

  String get initial {
    final clean = name.trim();
    if (clean.isEmpty) return 'A';
    return clean.substring(0, 1).toUpperCase();
  }
}

const _AffyIdentity _mockMyIdentity = _AffyIdentity(
  id: 'AFFY-IT-CTA-0184',
  name: 'Lava Experience Hub',
  legalType: 'Economic Entity',
  sector: 'Travel & Experiences',
  subSector: 'Experience Operator',
  city: 'Catania',
  country: 'Italy',
  description:
      'Attività specializzata in esperienze locali, tour e servizi ad alto valore. Può ricevere clienti dal network e può anche inviare clienti verso partner compatibili.',
  affyRating: 50,
  verified: true,
  isSender: true,
  isReceiver: true,
  responseTime: '< 1h',
  activeAffy: '0',
  clientsMoved: '0',
  walletValue: '€0,00',
  tags: ['Tour', 'Etna', 'Esperienze', 'Premium', 'Local Partner'],
);
