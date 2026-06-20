part of '../dashboard_page.dart';

/// Boundary per inviare segnali del profilo.
///
/// La UI non deve sapere se il segnale finisce su REST, Firebase, Supabase,
/// WebSocket o un DB locale. Domani basta sostituire questa implementazione.
abstract class _ProfileSignalClient {
  Future<void> sendProfileSignal({
    required String event,
    required _AffyIdentity identity,
    required bool isSender,
  });
}

class _DioProfileSignalClient implements _ProfileSignalClient {
  final Dio _dio;

  const _DioProfileSignalClient(this._dio);

  @override
  Future<void> sendProfileSignal({
    required String event,
    required _AffyIdentity identity,
    required bool isSender,
  }) {
    return _dio.post(
      AffyliateApiEndpoints.economicIdentitySignals,
      data: {
        'event': event,
        'affyId': identity.id,
        'mode': isSender ? 'sender' : 'receiver',
        'surface': 'mobile_profile_dashboard',
        'mock': true,
      },
    );
  }
}

/// Boundary per le azioni Affyliate legate al profilo.
///
/// La pagina chiama azioni di business leggibili; il gateway decide endpoint,
/// payload e dipendenze. Cambiare backend non deve toccare i widget.
abstract class _ProfilePromotionActionGateway {
  String labelFor(String action);

  Future<void> run(String action, {required bool isSender});
}

class _ApiProfilePromotionActionGateway
    implements _ProfilePromotionActionGateway {
  final PromotionsApiClient _promotionsApi;

  const _ApiProfilePromotionActionGateway(this._promotionsApi);

  @override
  String labelFor(String action) {
    switch (action) {
      case 'create':
        return 'creazione offerta';
      case 'list':
        return 'lista offerte';
      case 'offers':
        return 'offerte disponibili';
      case 'negotiations':
        return 'accordo tra partner';
      case 'qr':
        return 'lettura QR';
      case 'assign':
        return 'assegnazione offerta';
      default:
        return 'aggiornamento';
    }
  }

  @override
  Future<void> run(String action, {required bool isSender}) async {
    final snapshot = await _promotionsApi.loadWorkspace();

    switch (action) {
      case 'create':
        await _promotionsApi.createPremiumTemplate(isSender: isSender);
        return;
      case 'list':
        await _promotionsApi.listOwnTemplates();
        return;
      case 'offers':
        await _promotionsApi.listOffers();
        return;
      case 'negotiations':
        final template = snapshot.marketplaceTemplate;
        if (template == null) {
          throw StateError('Serve un template marketplace reale.');
        }
        await _promotionsApi.startNegotiation(template);
        return;
      case 'qr':
        final support = snapshot.bookingSupports.first;
        await _promotionsApi.resolveQr(support.scanCode);
        return;
      case 'assign':
        final instance = snapshot.assignableInstance;
        final support = snapshot.assignableSupport;
        if (instance == null || support == null) {
          throw StateError('Serve una instance e un booking support reali.');
        }
        await _promotionsApi.assignOffer(instance: instance, support: support);
        return;
    }
  }
}

/// Repository notifiche.
///
/// Per ora è in memoria; può diventare SQLite, secure storage, Firestore,
/// REST polling o stream server-sent senza cambiare la pagina profilo.
abstract class _ProfileNotificationRepository {
  ValueListenable<List<_ProfileNotificationEvent>> get listenable;

  List<_ProfileNotificationEvent> get current;

  void publish({
    required String title,
    required String body,
    required String source,
  });

  void markAllRead();
}

class _InMemoryProfileNotificationRepository
    implements _ProfileNotificationRepository {
  final ValueNotifier<List<_ProfileNotificationEvent>> _notifier =
      ValueNotifier<List<_ProfileNotificationEvent>>(
        <_ProfileNotificationEvent>[],
      );

  @override
  ValueListenable<List<_ProfileNotificationEvent>> get listenable => _notifier;

  @override
  List<_ProfileNotificationEvent> get current => _notifier.value;

  @override
  void publish({
    required String title,
    required String body,
    required String source,
  }) {
    final next = <_ProfileNotificationEvent>[
      _ProfileNotificationEvent(
        title: title,
        body: body,
        source: source,
        createdAt: DateTime.now(),
      ),
      ..._notifier.value,
    ];

    _notifier.value = next.take(24).toList(growable: false);
  }

  @override
  void markAllRead() {
    for (final event in _notifier.value) {
      event.read = true;
    }

    _notifier.value = List<_ProfileNotificationEvent>.of(_notifier.value);
  }
}

enum _ReceiverPromotionType { walkIn, booking, contactRequest }

enum _ReceiverOfferAnswerMode { single, multiple }

class _ReceiverOfferQuestion {
  final String text;
  final _ReceiverOfferAnswerMode answerMode;

  const _ReceiverOfferQuestion({required this.text, required this.answerMode});

  String get answerLabel {
    return answerMode == _ReceiverOfferAnswerMode.single
        ? 'Risposta singola'
        : 'Risposta multipla';
  }

  Map<String, dynamic> toBackendPayload(int index) {
    return {
      'id': 'q_${index + 1}',
      'label': text,
      'answer_type': answerMode == _ReceiverOfferAnswerMode.single
          ? 'single'
          : 'multiple',
      'required': false,
    };
  }
}

extension _ReceiverPromotionTypeCopy on _ReceiverPromotionType {
  String get code {
    switch (this) {
      case _ReceiverPromotionType.walkIn:
        return 'walk_in';
      case _ReceiverPromotionType.booking:
        return 'booking';
      case _ReceiverPromotionType.contactRequest:
        return 'contact_request';
    }
  }

  String get kindCode {
    return this == _ReceiverPromotionType.walkIn ? 'walk_in' : 'form';
  }

  String get formPreset {
    switch (this) {
      case _ReceiverPromotionType.walkIn:
        return 'none';
      case _ReceiverPromotionType.booking:
        return 'booking';
      case _ReceiverPromotionType.contactRequest:
        return 'contact_request';
    }
  }

  String get label {
    switch (this) {
      case _ReceiverPromotionType.walkIn:
        return 'Walk-in';
      case _ReceiverPromotionType.booking:
        return 'Prenotazione';
      case _ReceiverPromotionType.contactRequest:
        return 'Richiesta contatto';
    }
  }

  IconData get icon {
    switch (this) {
      case _ReceiverPromotionType.walkIn:
        return Icons.qr_code_scanner_rounded;
      case _ReceiverPromotionType.booking:
        return Icons.calendar_month_rounded;
      case _ReceiverPromotionType.contactRequest:
        return Icons.mark_chat_unread_rounded;
    }
  }
}

class _ReceiverPromotionSignal {
  final String id;
  final _ReceiverPromotionType type;
  final String title;
  final String description;
  final String bannerLabel;
  final String partnershipBasePercent;
  final String reward;
  final String target;
  final String minValue;
  final String rules;
  final List<String> bookingDays;
  final List<String> bookingSlots;
  final List<_ReceiverOfferQuestion> formQuestions;
  final String contactChannel;
  final bool requiresConfirmation;
  final String status;
  final DateTime createdAt;

  const _ReceiverPromotionSignal({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.bannerLabel,
    required this.partnershipBasePercent,
    required this.reward,
    required this.target,
    required this.minValue,
    required this.rules,
    required this.bookingDays,
    required this.bookingSlots,
    required this.formQuestions,
    required this.contactChannel,
    required this.requiresConfirmation,
    required this.status,
    required this.createdAt,
  });

  Map<String, dynamic> toBackendPayload() {
    return {
      'client_request_id': id,
      'surface': 'mobile_profile_receiver',
      'kind': type.kindCode,
      'type': type.code,
      'form_preset': type.formPreset,
      'title': title,
      'description': description,
      'banner': {
        'label': bannerLabel,
        'upload_status': bannerLabel.isEmpty ? 'missing' : 'mock_selected',
      },
      'partnership_proposal': {
        'base_percentage': partnershipBasePercent,
        'unit': 'percentage_of_referred_customer_amount',
        'negotiable': true,
        'note':
            'Valore iniziale proposto dal Receiver. La percentuale definitiva viene sovrascritta dall’accordo della partnership.',
      },
      'reward': reward,
      'target': target,
      'min_value': minValue,
      'rules': rules,
      'booking_days': bookingDays,
      'booking_slots': bookingSlots,
      'requires_confirmation': requiresConfirmation,
      'form': {
        'preset': type.formPreset,
        'fields': formQuestions.map((question) => question.text).toList(),
        'questions': [
          for (int i = 0; i < formQuestions.length; i++)
            formQuestions[i].toBackendPayload(i),
        ],
        'receiver_confirmation_required': requiresConfirmation,
      },
      'contact_channel': contactChannel,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'mock': true,
    };
  }
}

final ValueNotifier<List<_ReceiverPromotionSignal>> _receiverPromotionSignals =
    ValueNotifier<List<_ReceiverPromotionSignal>>(<_ReceiverPromotionSignal>[]);

void _publishReceiverPromotionSignal(_ReceiverPromotionSignal signal) {
  _receiverPromotionSignals.value = [
    signal,
    ..._receiverPromotionSignals.value,
  ].take(12).toList(growable: false);
}

class _ProfileMovementCategory {
  final IconData icon;
  final String title;

  const _ProfileMovementCategory({required this.icon, required this.title});
}

class _ProfileMovementEmptyCopy {
  final String title;
  final String body;

  const _ProfileMovementEmptyCopy({required this.title, required this.body});
}

/// Snapshot immutabile delle preferenze profilo mostrate nelle impostazioni.
///
/// Oggi nasce dallo stato locale della pagina; domani può arrivare da repository,
/// cache locale o profilo remoto senza cambiare il widget delle impostazioni.
class _ProfileSettingsSnapshot {
  final bool isSender;
  final Color selectedColor;
  final String roleLabel;
  final String brandName;
  final String email;
  final bool brandLogoUploaded;

  const _ProfileSettingsSnapshot({
    required this.isSender,
    required this.selectedColor,
    required this.roleLabel,
    required this.brandName,
    required this.email,
    required this.brandLogoUploaded,
  });
}

/// Sorgente astratta per la cronologia.
///
/// Quando il backend reale espone movimenti, qui si sostituisce la sorgente:
/// i widget continueranno a ricevere categorie e copy già normalizzati.
abstract class _ProfileMovementSource {
  List<_ProfileMovementCategory> categoriesFor({required bool isSender});

  _ProfileMovementEmptyCopy emptyCopyFor({required bool isSender});
}

class _PreparedProfileMovementSource implements _ProfileMovementSource {
  const _PreparedProfileMovementSource();

  @override
  List<_ProfileMovementCategory> categoriesFor({required bool isSender}) {
    return const [
      _ProfileMovementCategory(
        icon: Icons.payments_rounded,
        title: 'Pagamenti',
      ),
      _ProfileMovementCategory(
        icon: Icons.description_rounded,
        title: 'Contratti',
      ),
      _ProfileMovementCategory(icon: Icons.badge_rounded, title: 'Profilo'),
    ];
  }

  @override
  _ProfileMovementEmptyCopy emptyCopyFor({required bool isSender}) {
    return _ProfileMovementEmptyCopy(
      title: 'Nessun movimento registrato',
      body: isSender
          ? 'Qui appariranno clienti inviati, commissioni, payout e contratti collegati al tuo hub.'
          : 'Qui appariranno clienti ricevuti, pagamenti, offerte e contratti collegati al tuo profilo.',
    );
  }
}

final _ProfileNotificationRepository _profileNotifications =
    _InMemoryProfileNotificationRepository();
const _ProfileMovementSource _profileMovementSource =
    _PreparedProfileMovementSource();

class _ProfileDashboardView extends StatefulWidget {
  final bool isSender;
  final ValueChanged<String> onMessage;

  const _ProfileDashboardView({
    required this.isSender,
    required this.onMessage,
  });

  @override
  State<_ProfileDashboardView> createState() => _ProfileDashboardViewState();
}

class _ProfileDashboardViewState extends State<_ProfileDashboardView> {
  // Adapter e gateway sono creati qui per lasciare la UI libera da dettagli di
  // trasporto. Quando arriveranno provider globali, questi due campi saranno il
  // punto naturale da iniettare.
  late final _ProfileSignalClient _profileSignalClient =
      _DioProfileSignalClient(
        Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 3),
            receiveTimeout: const Duration(seconds: 3),
          ),
        ),
      );
  late final _ProfilePromotionActionGateway _promotionGateway =
      _ApiProfilePromotionActionGateway(PromotionsApiClient());

  String _backendState = 'mock_ready';

  _AffyIdentity get identity => _mockMyIdentity;

  @override
  void initState() {
    super.initState();
    unawaited(_sendProfileSignal('profile_dashboard_opened'));
  }

  Future<void> _sendProfileSignal(String event) async {
    // Il profilo non deve bloccarsi se il segnale fallisce: registra il
    // tentativo, aggiorna lo stato e lascia l'utente continuare.
    try {
      await _profileSignalClient.sendProfileSignal(
        event: event,
        identity: identity,
        isSender: widget.isSender,
      );
      _emitProfileNotification(
        title: 'Profilo aggiornato',
        body: 'La tua identità Affyliate è stata aggiornata correttamente.',
        source: 'Profilo',
      );
      if (mounted) setState(() => _backendState = 'synced');
    } catch (e) {
      debugPrint('[PROFILE-SIGNAL-MOCK] backend non disponibile: $e');
      if (mounted) setState(() => _backendState = 'mock_fallback');
    }
  }

  Future<void> _hitPromoEndpoint(String action) async {
    HapticFeedback.mediumImpact();
    // Il widget ragiona per azioni di prodotto, il gateway traduce in endpoint.
    // Cosi le card restano leggibili anche quando cambiano API o payload.
    final actionLabel = _promotionGateway.labelFor(action);
    try {
      await _promotionGateway.run(action, isSender: widget.isSender);
      _emitProfileNotification(
        title: 'Attività aggiornata',
        body:
            'La sezione Affyliate ha registrato una nuova azione: $actionLabel.',
        source: 'Affyliate',
      );
      widget.onMessage('Azione completata: $actionLabel.');
      setState(() => _backendState = 'synced');
    } catch (e) {
      debugPrint(
        '[PROMO-$action] backend non disponibile o dati reali mancanti: $e',
      );
      widget.onMessage(
        'Azione salvata: $actionLabel sarà completata appena disponibile.',
      );
      setState(() => _backendState = 'mock_fallback');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        22,
        30,
        22,
        154 + MediaQuery.of(context).padding.bottom,
      ),
      children: [
        _ProfileHeroIdentityCard(
          identity: identity,
          isSender: widget.isSender,
          backendState: _backendState,
          onSignal: () => _sendProfileSignal('profile_card_tapped'),
        ),
        const SizedBox(height: 16),
        _ProfileTrustRail(identity: identity, isSender: widget.isSender),
        const SizedBox(height: 18),
        _PromotionOperatingSystemPanel(
          isSender: widget.isSender,
          onAction: _hitPromoEndpoint,
        ),
      ],
    );
  }
}

class _ProfileHeroIdentityCard extends StatelessWidget {
  final _AffyIdentity identity;
  final bool isSender;
  final String backendState;
  final VoidCallback onSignal;

  const _ProfileHeroIdentityCard({
    required this.identity,
    required this.isSender,
    required this.backendState,
    required this.onSignal,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isSender ? const Color(0xFF2F73F6) : const Color(0xFFE8E5FF);
    final hot = isSender ? const Color(0xFF3F7DFF) : const Color(0xFF30D89C);
    final surface = isSender
        ? const Color(0xFFF7F9FF)
        : const Color(0xFF06110B);
    final ink = isSender ? const Color(0xFF111827) : Colors.white;
    final muted = isSender ? const Color(0xFF667085) : Colors.white70;
    final isLight = isSender;

    return _PressableScale(
      onTap: onSignal,
      child: Container(
        constraints: const BoxConstraints(minHeight: 428),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(34),
          border: Border.all(
            color: isLight
                ? Colors.white.withValues(alpha: 0.82)
                : accent.withValues(alpha: 0.34),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: (isSender ? hot : accent).withValues(alpha: 0.18),
              blurRadius: 34,
              offset: const Offset(0, 20),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              right: -80,
              top: -70,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: hot.withValues(alpha: isSender ? 0.14 : 0.12),
                ),
              ),
            ),
            Positioned(
              left: -50,
              bottom: -85,
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: isSender ? 0.13 : 0.10),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: isSender ? Colors.white : accent,
                          borderRadius: BorderRadius.circular(23),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.28),
                              blurRadius: 22,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            identity.initial,
                            style: TextStyle(
                              color: isSender
                                  ? const Color(0xFF3F7DFF)
                                  : const Color(0xFF06110B),
                              fontSize: 31,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AFFYLIATE DIGITAL ID',
                              style: TextStyle(
                                color: muted.withValues(alpha: 0.78),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              identity.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: ink,
                                fontSize: 25,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${identity.sector} · ${identity.city}, ${identity.country}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isSender
                                    ? const Color(0xFF3F7DFF)
                                    : accent.withValues(alpha: 0.78),
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _IdentityVerifiedBadge(
                        accent: accent,
                        foreground: isSender
                            ? Colors.white
                            : const Color(0xFF06110B),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(17),
                    decoration: BoxDecoration(
                      color: isSender
                          ? Colors.white.withValues(alpha: 0.72)
                          : Colors.white.withValues(alpha: 0.055),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: isSender
                            ? const Color(0xFFE6ECF8)
                            : accent.withValues(alpha: 0.24),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            _IdentityMiniLogo(
                              identity: identity,
                              accent: accent,
                              isLight: isLight,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    identity.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: ink,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    identity.subSector,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isSender
                                          ? const Color(0xFF667085)
                                          : accent.withValues(alpha: 0.82),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _RatingOrb(
                              rating: identity.affyRating,
                              accent: accent,
                              isLight: isLight,
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          alignment: WrapAlignment.center,
                          children: [
                            _IdentityPill(
                              icon: Icons.category_rounded,
                              label: identity.sector,
                              accent: accent,
                              isLight: isLight,
                            ),
                            _IdentityPill(
                              icon: Icons.location_on_rounded,
                              label: '${identity.city}, ${identity.country}',
                              accent: accent,
                              isLight: isLight,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _IdentityRoleButton(
                                icon: Icons.north_east_rounded,
                                label: 'Sender',
                                active: isSender,
                                accent: accent,
                                isLight: isLight,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _IdentityRoleButton(
                                icon: Icons.south_east_rounded,
                                label: 'Receiver',
                                active: !isSender,
                                accent: accent,
                                isLight: isLight,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    identity.description,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSender
                          ? const Color(0xFF344054)
                          : Colors.white.withValues(alpha: 0.82),
                      fontSize: 13.5,
                      height: 1.24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _SignalChip(
                        label: backendState == 'synced'
                            ? 'Aggiornato'
                            : 'In attesa',
                        icon: backendState == 'synced'
                            ? Icons.cloud_done_rounded
                            : Icons.cloud_queue_rounded,
                        accent: accent,
                        isLight: isLight,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          identity.id,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: muted.withValues(alpha: 0.62),
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IdentityVerifiedBadge extends StatelessWidget {
  final Color accent;
  final Color foreground;

  const _IdentityVerifiedBadge({
    required this.accent,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: accent,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Icon(Icons.verified_rounded, color: foreground),
    );
  }
}

class _IdentityMiniLogo extends StatelessWidget {
  final _AffyIdentity identity;
  final Color accent;
  final bool isLight;

  const _IdentityMiniLogo({
    required this.identity,
    required this.accent,
    required this.isLight,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        color: isLight ? const Color(0xFFEAF1FF) : accent,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Center(
        child: Text(
          identity.initial,
          style: TextStyle(
            color: isLight ? const Color(0xFF3F7DFF) : const Color(0xFF06110B),
            fontSize: 27,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _RatingOrb extends StatelessWidget {
  final double rating;
  final Color accent;
  final bool isLight;

  const _RatingOrb({
    required this.rating,
    required this.accent,
    required this.isLight,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 74,
      height: 74,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: accent, width: 2),
        color: isLight
            ? Colors.white
            : const Color(0xFF080A15).withValues(alpha: 0.82),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                rating.toStringAsFixed(0),
                style: TextStyle(
                  color: isLight ? const Color(0xFF111827) : Colors.white,
                  fontSize: 21,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (rating == 50) ...[
                const SizedBox(width: 3),
                Padding(
                  padding: const EdgeInsets.only(bottom: 1),
                  child: _AffyNewPill(
                    color: isLight ? const Color(0xFF111827) : Colors.white,
                  ),
                ),
              ],
            ],
          ),
          Text(
            'AFFY',
            style: TextStyle(
              color: accent,
              fontSize: 8.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _IdentityPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final bool isLight;

  const _IdentityPill({
    required this.icon,
    required this.label,
    required this.accent,
    required this.isLight,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 162),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: isLight ? const Color(0xFFF2F6FF) : const Color(0xFF102416),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accent.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: accent, size: 16),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isLight ? const Color(0xFF172033) : Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IdentityRoleButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color accent;
  final bool isLight;

  const _IdentityRoleButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.accent,
    required this.isLight,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: active
            ? accent
            : isLight
            ? Colors.white
            : Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: active
              ? accent
              : isLight
              ? const Color(0xFFE6ECF8)
              : Colors.white12,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: active
                ? Colors.white
                : isLight
                ? const Color(0xFF667085)
                : Colors.white70,
            size: 18,
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
              color: active
                  ? Colors.white
                  : isLight
                  ? const Color(0xFF667085)
                  : Colors.white70,
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _SignalChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color accent;
  final bool isLight;

  const _SignalChip({
    required this.label,
    required this.icon,
    required this.accent,
    required this.isLight,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: isLight ? Colors.white : accent.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accent.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: accent, size: 15),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: accent,
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTrustRail extends StatelessWidget {
  final _AffyIdentity identity;
  final bool isSender;

  const _ProfileTrustRail({required this.identity, required this.isSender});

  @override
  Widget build(BuildContext context) {
    final accent = isSender ? const Color(0xFF2F73F6) : const Color(0xFF30D89C);
    return Row(
      children: [
        Expanded(
          child: _TrustRailTile(
            label: 'Affy attivi',
            value: identity.activeAffy,
            icon: Icons.hub_rounded,
            accent: accent,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _TrustRailTile(
            label: 'Clienti mossi',
            value: identity.clientsMoved,
            icon: Icons.trending_up_rounded,
            accent: accent,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _TrustRailTile(
            label: 'Wallet',
            value: identity.walletValue,
            icon: Icons.account_balance_wallet_rounded,
            accent: accent,
          ),
        ),
      ],
    );
  }
}

class _TrustRailTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  const _TrustRailTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 96,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.78)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 19),
          const Spacer(),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF101828),
              fontSize: 17,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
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
    );
  }
}

class _PromotionOperatingSystemPanel extends StatelessWidget {
  final bool isSender;
  final ValueChanged<String> onAction;

  const _PromotionOperatingSystemPanel({
    required this.isSender,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final steps = [
      _PromoOpsStep(
        'Crea offerta',
        'Base, banner, tipo e visibilità',
        Icons.add_business_rounded,
        'create',
      ),
      _PromoOpsStep(
        'Offerte create',
        'Lista offerte own + marketplace',
        Icons.view_list_rounded,
        'list',
      ),
      _PromoOpsStep(
        'Modifica offerta',
        'Patch template e lifecycle istanze',
        Icons.edit_note_rounded,
        'offers',
      ),
      _PromoOpsStep(
        'Accordi fra parti',
        'Negoziazione, counter, accept/reject',
        Icons.forum_rounded,
        'negotiations',
      ),
      _PromoOpsStep(
        'QR + assegnazione',
        'Genera codici e collega offerte ai QR',
        Icons.qr_code_2_rounded,
        'assign',
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFFE6EDFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF071B45),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Icon(
                  Icons.local_offer_rounded,
                  color: Color(0xFFD9FFE5),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Promotion OS',
                      style: TextStyle(
                        color: Color(0xFF101828),
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Offerte, accordi, QR e assegnazioni in un solo flusso.',
                      style: TextStyle(
                        color: Color(0xFF667085),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (int i = 0; i < steps.length; i++) ...[
            _PromoOpsRow(
              index: i + 1,
              step: steps[i],
              onTap: () => onAction(steps[i].action),
            ),
            if (i != steps.length - 1) const SizedBox(height: 10),
          ],
          const SizedBox(height: 14),
          _QrAssignmentPreview(onTap: () => onAction('qr')),
        ],
      ),
    );
  }
}

class _PromoOpsStep {
  final String title;
  final String subtitle;
  final IconData icon;
  final String action;

  const _PromoOpsStep(this.title, this.subtitle, this.icon, this.action);
}

class _PromoOpsRow extends StatelessWidget {
  final int index;
  final _PromoOpsStep step;
  final VoidCallback onTap;

  const _PromoOpsRow({
    required this.index,
    required this.step,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF7FAFF),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFE3EAF7)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF3FF),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(step.icon, color: const Color(0xFF0875FF), size: 20),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$index. ${step.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF101828),
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    step.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF667085),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.arrow_forward_rounded, color: Color(0xFF98A2B3)),
          ],
        ),
      ),
    );
  }
}

class _QrAssignmentPreview extends StatelessWidget {
  final VoidCallback onTap;

  const _QrAssignmentPreview({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF101828), Color(0xFF071B45)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.qr_code_2_rounded,
                color: Color(0xFF101828),
                size: 34,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'QR non assegnato',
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
                    'QR pubblico pronto per resolve /v1/q/:code e assegnazione offerta.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Color(0xFFD0D8EA),
                      fontSize: 12,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfilePageView extends StatefulWidget {
  final bool isSender;
  final ValueChanged<String> onMessage;
  final VoidCallback onOpenAnalytics;

  const _ProfilePageView({
    required this.isSender,
    required this.onMessage,
    required this.onOpenAnalytics,
  });

  @override
  State<_ProfilePageView> createState() => _ProfilePageViewState();
}

class _ProfileNotificationEvent {
  final String title;
  final String body;
  final String source;
  final DateTime createdAt;
  bool read;

  _ProfileNotificationEvent({
    required this.title,
    required this.body,
    required this.source,
    required this.createdAt,
  }) : read = false;
}

void _emitProfileNotification({
  required String title,
  required String body,
  required String source,
}) {
  _profileNotifications.publish(title: title, body: body, source: source);
}

class _ProfilePageViewState extends State<_ProfilePageView> {
  late final TextEditingController _nameController;
  late final TextEditingController _sectorController;
  late final TextEditingController _cityController;
  late final TextEditingController _countryController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _vatController;
  late final TextEditingController _ibanController;
  final Set<String> _hiddenProfileFields = <String>{};
  bool _editMode = false;
  bool _brandLogoUploaded = false;
  int _profilePanelIndex = 0;
  final List<_ReceiverPromotionMock> _receiverPromotions =
      _initialReceiverPromotions.toList();

  // I controller restano nello state della pagina per non perdere input mentre
  // si aprono e chiudono i fogli modali del profilo.
  _AffyIdentity get identity => _mockMyIdentity;

  bool get isSender => widget.isSender;

  Color get accent =>
      isSender ? const Color(0xFF2F73F6) : const Color(0xFF6257F6);

  Color get ink => isSender ? const Color(0xFF0B1220) : const Color(0xFF080A15);

  Color get soft =>
      isSender ? const Color(0xFFEAF2FF) : const Color(0xFFEDEBFF);

  Color _badgeAccent = const Color(0xFF2F73F6);
  String? _badgeRoleOverride;

  Color get badgeAccent => _badgeAccent;

  String get roleLabel =>
      _badgeRoleOverride ?? (isSender ? 'Sender' : 'Receiver');

  _ProfileSettingsSnapshot get settingsSnapshot => _ProfileSettingsSnapshot(
    isSender: isSender,
    selectedColor: badgeAccent,
    roleLabel: roleLabel,
    brandName: _nameController.text,
    email: _emailController.text,
    brandLogoUploaded: _brandLogoUploaded,
  );

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(text: identity.name);
    _sectorController = TextEditingController(text: identity.sector);
    _cityController = TextEditingController(text: identity.city);
    _countryController = TextEditingController(text: identity.country);
    _descriptionController = TextEditingController(text: identity.description);
    _emailController = TextEditingController(text: 'team@affyliate.local');
    _phoneController = TextEditingController(text: '+39 000 000 0000');
    _vatController = TextEditingController(text: 'IT00000000000');
    _ibanController = TextEditingController(
      text: 'IT00 X000 0000 0000 0000 0000 000',
    );
    _badgeAccent = accent;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _sectorController.dispose();
    _cityController.dispose();
    _countryController.dispose();
    _descriptionController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _vatController.dispose();
    _ibanController.dispose();
    super.dispose();
  }

  void _saveProfile() {
    // Salvataggio locale di preview: oggi aggiorna UI e notifiche, domani puo
    // chiamare un repository senza cambiare i widget del badge.
    HapticFeedback.mediumImpact();
    setState(() => _editMode = false);
    _emitProfileNotification(
      title: 'Profilo sincronizzato',
      body:
          'Le modifiche alla tua Digital ID sono state salvate e saranno visibili nel profilo.',
      source: 'Profilo',
    );
    widget.onMessage('Profilo aggiornato.');
  }

  void _openMovementHistory() {
    HapticFeedback.selectionClick();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.40),
      builder: (context) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Padding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, _sheetBottomInset(context)),
            child: _ProfileMovementHistorySheet(isSender: isSender),
          ),
        );
      },
    );
  }

  void _openSettings() {
    HapticFeedback.selectionClick();

    // Il foglio reagisce a colori, ruolo e logo senza rimontare tutta la pagina
    // profilo sotto.
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  14,
                  0,
                  14,
                  _sheetBottomInset(context),
                ),
                child: _ProfileSettingsSheet(
                  settings: settingsSnapshot,
                  onColorChanged: (color) {
                    HapticFeedback.selectionClick();
                    setState(() => _badgeAccent = color);
                    setSheetState(() {});
                  },
                  onRoleChanged: (role) {
                    HapticFeedback.selectionClick();
                    setState(() => _badgeRoleOverride = role);
                    setSheetState(() {});
                  },
                  onLogoChanged: () {
                    HapticFeedback.mediumImpact();
                    setState(() => _brandLogoUploaded = !_brandLogoUploaded);
                    setSheetState(() {});
                    _emitProfileNotification(
                      title: _brandLogoUploaded
                          ? 'Logo brand aggiornato'
                          : 'Logo brand rimosso',
                      body: _brandLogoUploaded
                          ? 'Il logo verrà usato nella scheda pubblica appena confermato.'
                          : 'La scheda userà di nuovo l’iniziale del brand.',
                      source: 'Brand',
                    );
                  },
                  onChangeName: _openNameChangeSheet,
                  onChangeEmail: _openEmailChangeSheet,
                  onContactStaff: _openStaffContact,
                  onMessage: widget.onMessage,
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openStaffContact() {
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
            child: _ProfileStaffContactSheet(
              accent: badgeAccent,
              onMessage: widget.onMessage,
            ),
          ),
        );
      },
    );
  }

  void _openNameChangeSheet() {
    _openProfileTextEditor(
      title: 'Nome brand',
      subtitle: 'Puoi modificare il nome pubblico una volta ogni 90 giorni.',
      initialValue: _nameController.text,
      icon: Icons.drive_file_rename_outline_rounded,
      onSave: (value) {
        if (value.trim().isEmpty) return;
        setState(() => _nameController.text = value.trim());
        _emitProfileNotification(
          title: 'Nome brand aggiornato',
          body: 'La modifica del nome è stata registrata.',
          source: 'Brand',
        );
        widget.onMessage('Nome brand aggiornato.');
      },
    );
  }

  void _openEmailChangeSheet() {
    _openProfileTextEditor(
      title: 'Email account',
      subtitle: 'Usala per accessi, ricevute e comunicazioni importanti.',
      initialValue: _emailController.text,
      icon: Icons.alternate_email_rounded,
      keyboardType: TextInputType.emailAddress,
      onSave: (value) {
        if (value.trim().isEmpty) return;
        setState(() => _emailController.text = value.trim());
        _emitProfileNotification(
          title: 'Email aggiornata',
          body: 'La nuova email è stata salvata nel profilo.',
          source: 'Account',
        );
        widget.onMessage('Email aggiornata.');
      },
    );
  }

  void _openProfileTextEditor({
    required String title,
    required String subtitle,
    required String initialValue,
    required IconData icon,
    required ValueChanged<String> onSave,
    TextInputType keyboardType = TextInputType.text,
  }) {
    HapticFeedback.selectionClick();
    // Editor piccolo e riusabile: nome brand, email e campi futuri passano da
    // qui, evitando bottom sheet quasi identici.
    final controller = TextEditingController(text: initialValue);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      builder: (context) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Padding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, _sheetBottomInset(context)),
            child: _ProfileTextEditSheet(
              accent: badgeAccent,
              title: title,
              subtitle: subtitle,
              icon: icon,
              controller: controller,
              keyboardType: keyboardType,
              onSave: () {
                onSave(controller.text);
                Navigator.of(context).maybePop();
              },
            ),
          ),
        );
      },
    ).whenComplete(controller.dispose);
  }

  void _openNotifications() {
    HapticFeedback.selectionClick();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.40),
      builder: (context) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Padding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, _sheetBottomInset(context)),
            child: _ProfileNotificationsSheet(
              isSender: isSender,
              notifications: _profileNotifications.current,
            ),
          ),
        );
      },
    ).whenComplete(() {
      if (!mounted) return;
      _profileNotifications.markAllRead();
      setState(() {});
    });
  }

  void _openCreateReceiverPromotion() {
    HapticFeedback.mediumImpact();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      builder: (context) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Padding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, _sheetBottomInset(context)),
            child: _ReceiverPromotionWizardSheet(
              accent: accent,
              onCreated: (signal) async {
                Navigator.of(context).maybePop();
                _publishReceiverPromotionSignal(signal);
                setState(() {
                  _receiverPromotions.insert(
                    0,
                    _ReceiverPromotionMock(
                      title: signal.title,
                      description: signal.description,
                      bannerLabel: signal.bannerLabel,
                      subtitle: '0 clienti',
                      status: '${signal.type.label} · bozza',
                      color: const Color(0xFF6257F6),
                      type: signal.type,
                    ),
                  );
                });
                _emitProfileNotification(
                  title: 'Offerta creata',
                  body:
                      '${signal.title} è pronta in bozza nel tuo hub Receiver.',
                  source: 'Offerte',
                );
                widget.onMessage('Offerta creata: ${signal.title}.');

                try {
                  await Dio(
                    BaseOptions(
                      connectTimeout: const Duration(seconds: 3),
                      receiveTimeout: const Duration(seconds: 3),
                    ),
                  ).post(
                    AffyliateApiEndpoints.promotionTemplates,
                    data: signal.toBackendPayload(),
                  );
                } catch (e) {
                  debugPrint('[PROMO-CREATE-SIGNAL] fallback locale: $e');
                }
              },
            ),
          ),
        );
      },
    );
  }

  void _openReceiverPromotionDetails(_ReceiverPromotionMock promotion) {
    HapticFeedback.mediumImpact();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.40),
      builder: (context) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Padding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, _sheetBottomInset(context)),
            child: _ReceiverPromotionDetailsSheet(
              promotion: promotion,
              accent: accent,
              onMessage: widget.onMessage,
            ),
          ),
        );
      },
    );
  }

  void _toggleHiddenProfileField(String field) {
    setState(() {
      if (_hiddenProfileFields.contains(field)) {
        _hiddenProfileFields.remove(field);
      } else {
        _hiddenProfileFields.add(field);
      }
    });
  }

  void _openBadgeDetails() {
    HapticFeedback.mediumImpact();
    var sheetEditMode = _editMode;

    // Il badge apre un overlay indipendente: non spinge giu pagamenti o hub e
    // mantiene stabile la composizione della profile page.
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  14,
                  0,
                  14,
                  _sheetBottomInset(context),
                ),
                child: _SwipeDownToDismiss(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.88,
                    ),
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: _ProfileBadgeExtension(
                        key: const ValueKey('profile-badge-overlay-card'),
                        identity: identity,
                        isSender: isSender,
                        accent: badgeAccent,
                        ink: ink,
                        soft: soft,
                        roleLabel: roleLabel,
                        editMode: sheetEditMode,
                        hiddenFields: _hiddenProfileFields,
                        nameController: _nameController,
                        sectorController: _sectorController,
                        cityController: _cityController,
                        countryController: _countryController,
                        descriptionController: _descriptionController,
                        emailController: _emailController,
                        phoneController: _phoneController,
                        vatController: _vatController,
                        onClose: () => Navigator.of(context).pop(),
                        onToggleEdit: () {
                          HapticFeedback.selectionClick();
                          setSheetState(() => sheetEditMode = !sheetEditMode);
                          setState(() => _editMode = sheetEditMode);
                        },
                        onToggleHiddenField: (field) {
                          HapticFeedback.selectionClick();
                          setSheetState(() => _toggleHiddenProfileField(field));
                        },
                        onShare: () => widget.onMessage(
                          'Badge $roleLabel pronto per condivisione.',
                        ),
                        onShowMore: () {
                          Navigator.of(context).pop();
                          Future<void>.delayed(
                            const Duration(milliseconds: 140),
                            () {
                              if (mounted) widget.onOpenAnalytics();
                            },
                          );
                        },
                        onSave: () {
                          setSheetState(() => sheetEditMode = false);
                          _saveProfile();
                        },
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      if (mounted) setState(() => _editMode = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 108, 22, 138),
      children: [
        _IconicAffyBadge(
          identity: identity,
          isSender: isSender,
          displayName: _nameController.text,
          sector: _sectorController.text,
          city: _cityController.text,
          roleLabel: roleLabel,
          accentOverride: badgeAccent,
          onTap: _openBadgeDetails,
        ),
        const SizedBox(height: 16),
        _ProfileControlTabs(
          selectedIndex: _profilePanelIndex,
          accent: accent,
          onChanged: (index) {
            HapticFeedback.selectionClick();
            setState(() => _profilePanelIndex = index);
          },
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _profilePanelIndex == 0
              ? ValueListenableBuilder<List<_ProfileNotificationEvent>>(
                  valueListenable: _profileNotifications.listenable,
                  builder: (context, notifications, _) {
                    return _ProfileSnapshotPanel(
                      identity: identity,
                      isSender: isSender,
                      accent: accent,
                      soft: soft,
                      hiddenFields: _hiddenProfileFields,
                      notificationCount: notifications
                          .where((event) => !event.read)
                          .length,
                      onOpenNotifications: _openNotifications,
                      onOpenMovementHistory: _openMovementHistory,
                      onOpenSettings: _openSettings,
                    );
                  },
                )
              : _ProfileEmployeesControlPanel(
                  isSender: isSender,
                  onMessage: widget.onMessage,
                ),
        ),
        const SizedBox(height: 12),
        if (isSender)
          _SenderHubControlCard(onMessage: widget.onMessage)
        else ...[
          _ReceiverCreatePromotionCard(onTap: _openCreateReceiverPromotion),
          const SizedBox(height: 12),
          _ReceiverPromotionShelf(
            promotions: _receiverPromotions,
            onOpenPromotion: _openReceiverPromotionDetails,
          ),
        ],
      ],
    );
  }
}

class _IconicAffyBadge extends StatelessWidget {
  final _AffyIdentity identity;
  final bool isSender;
  final String displayName;
  final String sector;
  final String city;
  final String roleLabel;
  final Color accentOverride;
  final VoidCallback onTap;

  const _IconicAffyBadge({
    required this.identity,
    required this.isSender,
    required this.displayName,
    required this.sector,
    required this.city,
    required this.roleLabel,
    required this.accentOverride,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = accentOverride;
    final dark = isSender ? const Color(0xFF071B45) : const Color(0xFF080A15);

    return _PressableScale(
      onTap: onTap,
      child: Container(
        height: 286,
        decoration: BoxDecoration(
          color: dark,
          borderRadius: BorderRadius.circular(38),
          border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.34),
              blurRadius: 34,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              right: -48,
              top: -42,
              child: _GlowCircle(
                size: 190,
                color: accent.withValues(alpha: 0.48),
              ),
            ),
            Positioned(
              left: -70,
              bottom: -72,
              child: _GlowCircle(
                size: 210,
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.14),
                            ),
                          ),
                          child: const Text(
                            'AFFYLIATE DIGITAL ID',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            roleLabel.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.verified_rounded, color: accent, size: 30),
                      ],
                    ),
                    const Spacer(),
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Center(
                        child: Text(
                          displayName.trim().isEmpty
                              ? identity.initial
                              : displayName
                                    .trim()
                                    .substring(0, 1)
                                    .toUpperCase(),
                          style: TextStyle(
                            color: accent,
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      displayName.trim().isEmpty ? identity.name : displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '$roleLabel verified · $sector · $city',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          Icons.touch_app_rounded,
                          color: Colors.white.withValues(alpha: 0.62),
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Scheda completa',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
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
      ),
    );
  }
}

class _SwipeDownToDismiss extends StatefulWidget {
  final Widget child;

  const _SwipeDownToDismiss({required this.child});

  @override
  State<_SwipeDownToDismiss> createState() => _SwipeDownToDismissState();
}

class _SwipeDownToDismissState extends State<_SwipeDownToDismiss> {
  double _downDrag = 0;

  void _trackDrag(DragUpdateDetails details) {
    if (details.delta.dy <= 0) {
      _downDrag = 0;
      return;
    }

    _downDrag += details.delta.dy;
    if (_downDrag > 90) {
      _downDrag = 0;
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragUpdate: _trackDrag,
      onVerticalDragEnd: (_) => _downDrag = 0,
      child: widget.child,
    );
  }
}

class _ProfileControlTabs extends StatelessWidget {
  final int selectedIndex;
  final Color accent;
  final ValueChanged<int> onChanged;

  const _ProfileControlTabs({
    required this.selectedIndex,
    required this.accent,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    const tabs = [
      (Icons.badge_rounded, 'Scheda'),
      (Icons.groups_2_rounded, 'Dipendenti'),
    ];

    return Container(
      height: 58,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.46)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Row(
        children: [
          for (int i = 0; i < tabs.length; i++) ...[
            Expanded(
              child: _PressableScale(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selectedIndex == i
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: selectedIndex == i
                        ? [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.16),
                              blurRadius: 14,
                              offset: const Offset(0, 7),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        tabs[i].$1,
                        color: selectedIndex == i
                            ? accent
                            : Colors.white.withValues(alpha: 0.72),
                        size: 20,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        tabs[i].$2,
                        style: TextStyle(
                          color: selectedIndex == i
                              ? const Color(0xFF111827)
                              : Colors.white.withValues(alpha: 0.78),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (i == 0) const SizedBox(width: 7),
          ],
        ],
      ),
    );
  }
}

class _ProfileSnapshotPanel extends StatelessWidget {
  final _AffyIdentity identity;
  final bool isSender;
  final Color accent;
  final Color soft;
  final Set<String> hiddenFields;
  final int notificationCount;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenMovementHistory;
  final VoidCallback onOpenSettings;

  const _ProfileSnapshotPanel({
    required this.identity,
    required this.isSender,
    required this.accent,
    required this.soft,
    required this.hiddenFields,
    required this.notificationCount,
    required this.onOpenNotifications,
    required this.onOpenMovementHistory,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: Colors.white.withValues(alpha: 0.74)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.13),
            blurRadius: 28,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(Icons.badge_rounded, color: accent, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isSender ? 'Scheda Sender' : 'Scheda Receiver',
                      style: const TextStyle(
                        color: Color(0xFF111827),
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hiddenFields.isEmpty
                          ? 'Tocca il badge per aprire dettaglio e privacy.'
                          : '${hiddenFields.length} elementi oscurati.',
                      style: const TextStyle(
                        color: Color(0xFF667085),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _ProfileNotificationBell(
                accent: accent,
                count: notificationCount,
                onTap: onOpenNotifications,
              ),
            ],
          ),
          const SizedBox(height: 14),
          _ProfileRoleMetrics(
            identity: identity,
            isSender: isSender,
            accent: accent,
            soft: soft,
            hiddenFields: hiddenFields,
          ),
          const SizedBox(height: 12),
          _ProfileUtilityRail(
            accent: accent,
            onOpenMovementHistory: onOpenMovementHistory,
            onOpenSettings: onOpenSettings,
          ),
        ],
      ),
    );
  }
}

class _ProfileNotificationBell extends StatelessWidget {
  final Color accent;
  final int notificationCount;
  final VoidCallback onTap;

  const _ProfileNotificationBell({
    required this.accent,
    required int count,
    required this.onTap,
  }) : notificationCount = count;

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: accent.withValues(alpha: 0.16)),
            ),
            child: Icon(Icons.notifications_rounded, color: accent, size: 24),
          ),
          if (notificationCount > 0)
            Positioned(
              right: -3,
              top: -3,
              child: Container(
                constraints: const BoxConstraints(minWidth: 19),
                height: 19,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF3B6B),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Center(
                  child: Text(
                    notificationCount > 9 ? '9+' : '$notificationCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      height: 1,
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

class _ProfileUtilityRail extends StatelessWidget {
  final Color accent;
  final VoidCallback onOpenMovementHistory;
  final VoidCallback onOpenSettings;

  const _ProfileUtilityRail({
    required this.accent,
    required this.onOpenMovementHistory,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ProfileActionTile(
            label: 'Cronologia movimenti',
            icon: Icons.receipt_long_rounded,
            accent: accent,
            onTap: onOpenMovementHistory,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _ProfileActionTile(
            label: 'Impostazioni',
            icon: Icons.tune_rounded,
            accent: accent,
            onTap: onOpenSettings,
          ),
        ),
      ],
    );
  }
}

class _ProfileActionTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const _ProfileActionTile({
    required this.label,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F7FF),
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: accent.withValues(alpha: 0.15)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: accent, size: 21),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF111827),
                  fontSize: 12.5,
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

class _ProfileNotificationsSheet extends StatelessWidget {
  final bool isSender;
  final List<_ProfileNotificationEvent> notifications;

  const _ProfileNotificationsSheet({
    required this.isSender,
    required this.notifications,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isSender ? const Color(0xFF2F73F6) : const Color(0xFF6257F6);

    return _SwipeDownToDismiss(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.76,
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.98),
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: Colors.white.withValues(alpha: 0.80)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 32,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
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
              const SizedBox(height: 15),
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(
                      Icons.notifications_active_rounded,
                      color: accent,
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Notifiche',
                          style: TextStyle(
                            color: Color(0xFF111827),
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Aggiornamenti importanti del tuo profilo.',
                          style: TextStyle(
                            color: Color(0xFF667085),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _PressableScale(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F5FA),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: Color(0xFF667085),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Flexible(
                child: notifications.isEmpty
                    ? _ProfileNotificationsEmpty(accent: accent)
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const BouncingScrollPhysics(),
                        itemCount: notifications.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final event = notifications[index];
                          return _ProfileNotificationTile(
                            event: event,
                            accent: accent,
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileNotificationsEmpty extends StatelessWidget {
  final Color accent;

  const _ProfileNotificationsEmpty({required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Icon(Icons.mark_email_read_rounded, color: accent, size: 30),
          const SizedBox(height: 10),
          const Text(
            'Tutto pulito',
            style: TextStyle(
              color: Color(0xFF111827),
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Quando arrivano aggiornamenti importanti, li vedrai qui.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF667085),
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileNotificationTile extends StatelessWidget {
  final _ProfileNotificationEvent event;
  final Color accent;

  const _ProfileNotificationTile({required this.event, required this.accent});

  @override
  Widget build(BuildContext context) {
    final time = TimeOfDay.fromDateTime(event.createdAt).format(context);

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: event.read
            ? const Color(0xFFF4F7FF)
            : accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: event.read
              ? const Color(0xFFE2E8F0)
              : accent.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.bolt_rounded, color: accent, size: 21),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        event.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF111827),
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      time,
                      style: const TextStyle(
                        color: Color(0xFF98A2B3),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  event.body,
                  style: const TextStyle(
                    color: Color(0xFF667085),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    height: 1.22,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    event.source,
                    style: TextStyle(
                      color: accent,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                    ),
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

class _ProfileMovementHistorySheet extends StatelessWidget {
  final bool isSender;

  const _ProfileMovementHistorySheet({required this.isSender});

  @override
  Widget build(BuildContext context) {
    final accent = isSender ? const Color(0xFF2F73F6) : const Color(0xFF6257F6);
    // La sorgente normalizza categorie e empty state: quando arriveranno dati
    // reali, questo foglio continuera a disegnare la stessa UI.
    final categories = _profileMovementSource.categoriesFor(isSender: isSender);
    final emptyCopy = _profileMovementSource.emptyCopyFor(isSender: isSender);

    return _SwipeDownToDismiss(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.98),
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: Colors.white.withValues(alpha: 0.80)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 32,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ProfileSheetHeader(
                accent: accent,
                icon: Icons.receipt_long_rounded,
                title: 'Cronologia movimenti',
                subtitle: isSender
                    ? 'Tutto ciò che hai inviato, guadagnato o sbloccato.'
                    : 'Tutto ciò che hai ricevuto, validato o pagato.',
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  children: [
                    Row(
                      children: [
                        for (int i = 0; i < categories.length; i++) ...[
                          Expanded(
                            child: _ProfileMovementSourceTile(
                              accent: accent,
                              icon: categories[i].icon,
                              title: categories[i].title,
                            ),
                          ),
                          if (i != categories.length - 1)
                            const SizedBox(width: 9),
                        ],
                      ],
                    ),
                    const SizedBox(height: 14),
                    _ProfileEmptyMovementState(accent: accent, copy: emptyCopy),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileSettingsSheet extends StatelessWidget {
  final _ProfileSettingsSnapshot settings;
  final ValueChanged<Color> onColorChanged;
  final ValueChanged<String> onRoleChanged;
  final VoidCallback onLogoChanged;
  final VoidCallback onChangeName;
  final VoidCallback onChangeEmail;
  final VoidCallback onContactStaff;
  final ValueChanged<String> onMessage;

  const _ProfileSettingsSheet({
    required this.settings,
    required this.onColorChanged,
    required this.onRoleChanged,
    required this.onLogoChanged,
    required this.onChangeName,
    required this.onChangeEmail,
    required this.onContactStaff,
    required this.onMessage,
  });

  void _openSettingsGroup({
    required BuildContext context,
    required Color accent,
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    HapticFeedback.selectionClick();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.34),
      builder: (context) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Padding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, _sheetBottomInset(context)),
            child: _ProfileNestedSettingsSheet(
              accent: accent,
              icon: icon,
              title: title,
              subtitle: subtitle,
              child: child,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Snapshot in ingresso, callback in uscita: il foglio non possiede stato
    // persistente e resta facile da testare o spostare.
    final accent = settings.isSender
        ? const Color(0xFF2F73F6)
        : const Color(0xFF6257F6);
    final roles = settings.isSender
        ? const ['Sender', 'Owner', 'Founder', 'Partner']
        : const ['Receiver', 'Owner', 'Manager', 'Partner'];
    const colors = [
      Color(0xFF2F73F6),
      Color(0xFF6257F6),
      Color(0xFF0EA5E9),
      Color(0xFF111827),
      Color(0xFF17B26A),
      Color(0xFFE5488C),
    ];

    return _SwipeDownToDismiss(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.98),
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: Colors.white.withValues(alpha: 0.80)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.20),
              blurRadius: 34,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ProfileSheetHeader(
                accent: accent,
                icon: Icons.tune_rounded,
                title: 'Impostazioni profilo',
                subtitle: 'Badge, ruolo, staff e contratti in un solo posto.',
              ),
              const SizedBox(height: 14),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _ProfileSettingsHubTile(
                      accent: settings.selectedColor,
                      icon: Icons.storefront_rounded,
                      title: 'Identità brand',
                      subtitle: 'Logo, nome pubblico e regola 90 giorni',
                      trailing: settings.brandLogoUploaded ? 'Logo' : 'Base',
                      onTap: () => _openSettingsGroup(
                        context: context,
                        accent: settings.selectedColor,
                        icon: Icons.storefront_rounded,
                        title: 'Identità brand',
                        subtitle: 'Tutto ciò che definisce il tuo profilo.',
                        child: _ProfileSettingsSection(
                          title: 'Brand',
                          subtitle:
                              'Logo, nome pubblico e regola di modifica ogni 90 giorni.',
                          child: Column(
                            children: [
                              _ProfileLogoControl(
                                accent: settings.selectedColor,
                                brandName: settings.brandName,
                                uploaded: settings.brandLogoUploaded,
                                onTap: onLogoChanged,
                              ),
                              const SizedBox(height: 10),
                              _ProfileSettingsActionRow(
                                accent: settings.selectedColor,
                                icon: Icons.drive_file_rename_outline_rounded,
                                title: 'Nome pubblico',
                                value: settings.brandName,
                                helper: 'Modificabile una volta ogni 90 giorni',
                                actionLabel: 'Modifica',
                                onTap: onChangeName,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ProfileSettingsHubTile(
                      accent: settings.selectedColor,
                      icon: Icons.manage_accounts_rounded,
                      title: 'Account',
                      subtitle: 'Email, sicurezza, lingua e area',
                      trailing: '3',
                      onTap: () => _openSettingsGroup(
                        context: context,
                        accent: settings.selectedColor,
                        icon: Icons.manage_accounts_rounded,
                        title: 'Account',
                        subtitle: 'Accesso e preferenze amministrative.',
                        child: _ProfileSettingsSection(
                          title: 'Account',
                          subtitle:
                              'Contatti, accesso e informazioni amministrative.',
                          child: Column(
                            children: [
                              _ProfileSettingsActionRow(
                                accent: settings.selectedColor,
                                icon: Icons.alternate_email_rounded,
                                title: 'Email',
                                value: settings.email,
                                helper: 'Usata per ricevute e comunicazioni',
                                actionLabel: 'Cambia',
                                onTap: onChangeEmail,
                              ),
                              const SizedBox(height: 9),
                              _ProfileSettingsActionRow(
                                accent: settings.selectedColor,
                                icon: Icons.lock_rounded,
                                title: 'Sicurezza',
                                value: 'Accesso protetto',
                                helper: 'Password, sessioni e dispositivi',
                                actionLabel: 'Apri',
                                onTap: () => onMessage(
                                  'Sicurezza pronta: sessioni e dispositivi saranno gestiti qui.',
                                ),
                              ),
                              const SizedBox(height: 9),
                              _ProfileSettingsActionRow(
                                accent: settings.selectedColor,
                                icon: Icons.translate_rounded,
                                title: 'Lingua e area',
                                value: 'Italiano · Europa',
                                helper: 'Valuta, lingua e formato date',
                                actionLabel: 'Gestisci',
                                onTap: () =>
                                    onMessage('Preferenze lingua pronte.'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ProfileSettingsHubTile(
                      accent: settings.selectedColor,
                      icon: Icons.badge_rounded,
                      title: 'Badge pubblico',
                      subtitle: 'Colore, ruolo e segno visivo',
                      trailing: settings.roleLabel,
                      onTap: () => _openSettingsGroup(
                        context: context,
                        accent: settings.selectedColor,
                        icon: Icons.badge_rounded,
                        title: 'Badge pubblico',
                        subtitle: 'Personalizza senza cambiare layout.',
                        child: _ProfileSettingsSection(
                          title: 'Badge',
                          subtitle:
                              'Personalizza solo il segno visivo, senza cambiare layout.',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  for (final color in colors)
                                    _ProfileColorSwatch(
                                      color: color,
                                      selected:
                                          color.toARGB32() ==
                                          settings.selectedColor.toARGB32(),
                                      onTap: () => onColorChanged(color),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final role in roles)
                                    _ProfileRoleChoiceChip(
                                      label: role,
                                      selected: role == settings.roleLabel,
                                      accent: settings.selectedColor,
                                      onTap: () => onRoleChanged(role),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ProfileSettingsHubTile(
                      accent: settings.selectedColor,
                      icon: Icons.visibility_rounded,
                      title: 'Privacy e visibilità',
                      subtitle: 'Profilo pubblico e dati oscurati',
                      trailing: settings.isSender ? 'Sender' : 'Receiver',
                      onTap: () => _openSettingsGroup(
                        context: context,
                        accent: settings.selectedColor,
                        icon: Icons.visibility_rounded,
                        title: 'Privacy',
                        subtitle: 'Cosa mostri e cosa tieni interno.',
                        child: _ProfileSettingsSection(
                          title: 'Visibilità',
                          subtitle:
                              'Decidi cosa vede il pubblico e cosa rimane interno.',
                          child: Column(
                            children: [
                              _ProfileSettingsActionRow(
                                accent: settings.selectedColor,
                                icon: Icons.visibility_off_rounded,
                                title: 'Dati oscurati',
                                value: 'Gestione dalla scheda',
                                helper: 'Fatturato, rating e dati sensibili',
                                actionLabel: 'Apri',
                                onTap: () => onMessage(
                                  'Apri il badge e attiva modifica per oscurare i dati.',
                                ),
                              ),
                              const SizedBox(height: 9),
                              _ProfileSettingsActionRow(
                                accent: settings.selectedColor,
                                icon: Icons.public_rounded,
                                title: 'Profilo pubblico',
                                value: settings.isSender
                                    ? 'Hub Sender'
                                    : 'Hub Receiver',
                                helper: 'Anteprima e visibilità del profilo',
                                actionLabel: 'Vedi',
                                onTap: () => onMessage(
                                  'Anteprima profilo pubblico pronta.',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ProfileSettingsHubTile(
                      accent: settings.selectedColor,
                      icon: Icons.folder_special_rounded,
                      title: 'Contratti e pagamenti',
                      subtitle: 'Accordi, metodo, ricevute e split',
                      trailing: 'Hub',
                      onTap: () => _openSettingsGroup(
                        context: context,
                        accent: settings.selectedColor,
                        icon: Icons.folder_special_rounded,
                        title: 'Contratti e pagamenti',
                        subtitle: 'Tutto ciò che riguarda accordi e soldi.',
                        child: Column(
                          children: [
                            _ProfileSettingsSection(
                              title: 'Contratti',
                              subtitle:
                                  'Attivi e scaduti sempre separati e leggibili.',
                              child: Column(
                                children: [
                                  _ProfileContractTile(
                                    title: 'Contratto Affyliate Hub',
                                    status: 'Attivo',
                                    detail:
                                        'Rinnovo automatico · nessuna scadenza critica',
                                    color: const Color(0xFF17B26A),
                                  ),
                                  const SizedBox(height: 9),
                                  _ProfileContractTile(
                                    title: 'Contratti scaduti',
                                    status: '0',
                                    detail:
                                        'Gli accordi conclusi appariranno in questa sezione',
                                    color: const Color(0xFF98A2B3),
                                  ),
                                  const SizedBox(height: 10),
                                  _ProfileSettingsButton(
                                    label: 'Vedi tutti i contratti',
                                    icon: Icons.folder_open_rounded,
                                    accent: settings.selectedColor,
                                    onTap: () =>
                                        onMessage('Archivio contratti pronto.'),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            _ProfileSettingsSection(
                              title: 'Pagamenti',
                              subtitle:
                                  'Metodo, ricevute, split e dati fiscali collegati.',
                              child: Column(
                                children: [
                                  _ProfileSettingsActionRow(
                                    accent: settings.selectedColor,
                                    icon: Icons.credit_card_rounded,
                                    title: 'Metodo pagamento',
                                    value: 'Non configurato',
                                    helper: 'Carte, wallet e checkout',
                                    actionLabel: 'Aggiungi',
                                    onTap: () => onMessage(
                                      'Metodo pagamento pronto per configurazione.',
                                    ),
                                  ),
                                  const SizedBox(height: 9),
                                  _ProfileSettingsActionRow(
                                    accent: settings.selectedColor,
                                    icon: Icons.receipt_long_rounded,
                                    title: 'Ricevute',
                                    value: 'Archivio',
                                    helper: 'Documenti fiscali e riepiloghi',
                                    actionLabel: 'Apri',
                                    onTap: () =>
                                        onMessage('Archivio ricevute pronto.'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _ProfileSettingsButton(
                      label: 'Salva preferenze',
                      icon: Icons.check_rounded,
                      accent: settings.selectedColor,
                      filled: true,
                      onTap: () {
                        Navigator.of(context).maybePop();
                        onMessage('Impostazioni profilo salvate.');
                      },
                    ),
                    const SizedBox(height: 18),
                    _ProfileSettingsSection(
                      title: 'Assistenza',
                      subtitle:
                          'Per dubbi su account, pagamenti, contratti o hub.',
                      child: _ProfileSettingsButton(
                        label: 'Contatta lo staff',
                        icon: Icons.support_agent_rounded,
                        accent: settings.selectedColor,
                        onTap: onContactStaff,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileNestedSettingsSheet extends StatelessWidget {
  final Color accent;
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;

  const _ProfileNestedSettingsSheet({
    required this.accent,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return _SwipeDownToDismiss(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.84,
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.98),
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: Colors.white.withValues(alpha: 0.82)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 34,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ProfileSheetHeader(
                accent: accent,
                icon: icon,
                title: title,
                subtitle: subtitle,
              ),
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileSettingsHubTile extends StatelessWidget {
  final Color accent;
  final IconData icon;
  final String title;
  final String subtitle;
  final String trailing;
  final VoidCallback onTap;

  const _ProfileSettingsHubTile({
    required this.accent,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F9FE),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, color: accent, size: 25),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF111827),
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF667085),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                trailing,
                style: TextStyle(
                  color: accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF98A2B3)),
          ],
        ),
      ),
    );
  }
}

class _ProfileStaffContactSheet extends StatelessWidget {
  final Color accent;
  final ValueChanged<String> onMessage;

  const _ProfileStaffContactSheet({
    required this.accent,
    required this.onMessage,
  });

  @override
  Widget build(BuildContext context) {
    return _SwipeDownToDismiss(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.98),
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: Colors.white.withValues(alpha: 0.80)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.20),
              blurRadius: 34,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ProfileSheetHeader(
                accent: accent,
                icon: Icons.support_agent_rounded,
                title: 'Staff Affyliate',
                subtitle: 'Scegli il motivo e invia una richiesta ordinata.',
              ),
              const SizedBox(height: 14),
              _ProfileContactReasonTile(
                accent: accent,
                icon: Icons.payments_rounded,
                title: 'Pagamenti o payout',
                subtitle: 'Controllo saldi, scadenze, split e fatture.',
              ),
              const SizedBox(height: 9),
              _ProfileContactReasonTile(
                accent: accent,
                icon: Icons.badge_rounded,
                title: 'Profilo o verifica',
                subtitle: 'Badge, dati aziendali e permessi dipendenti.',
              ),
              const SizedBox(height: 9),
              _ProfileContactReasonTile(
                accent: accent,
                icon: Icons.description_rounded,
                title: 'Contratti',
                subtitle: 'Accordi attivi, scaduti o da rinnovare.',
              ),
              const SizedBox(height: 14),
              _ProfileSettingsButton(
                label: 'Invia richiesta',
                icon: Icons.send_rounded,
                accent: accent,
                filled: true,
                onTap: () {
                  Navigator.of(context).maybePop();
                  onMessage('Richiesta inviata allo staff.');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileSheetHeader extends StatelessWidget {
  final Color accent;
  final IconData icon;
  final String title;
  final String subtitle;

  const _ProfileSheetHeader({
    required this.accent,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 48,
          height: 5,
          decoration: BoxDecoration(
            color: const Color(0xFFD8DEE8),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, color: accent, size: 27),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Color(0xFF111827),
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF667085),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      height: 1.18,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            _PressableScale(
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F5FA),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.close_rounded,
                  color: Color(0xFF667085),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProfileTextEditSheet extends StatelessWidget {
  final Color accent;
  final String title;
  final String subtitle;
  final IconData icon;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final VoidCallback onSave;

  const _ProfileTextEditSheet({
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.controller,
    required this.keyboardType,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return _SwipeDownToDismiss(
      child: Container(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.98),
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: Colors.white.withValues(alpha: 0.80)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.20),
              blurRadius: 34,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ProfileSheetHeader(
                accent: accent,
                icon: icon,
                title: title,
                subtitle: subtitle,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                keyboardType: keyboardType,
                scrollPadding: const EdgeInsets.only(bottom: 180),
                autofocus: true,
                style: const TextStyle(
                  color: Color(0xFF111827),
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFFF4F7FF),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide(color: accent, width: 1.4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _ProfileSettingsButton(
                label: 'Salva modifica',
                icon: Icons.check_rounded,
                accent: accent,
                filled: true,
                onTap: onSave,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileMovementSourceTile extends StatelessWidget {
  final Color accent;
  final String title;
  final IconData icon;

  const _ProfileMovementSourceTile({
    required this.accent,
    required this.title,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 78,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FF),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: accent, size: 24),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileEmptyMovementState extends StatelessWidget {
  final Color accent;
  final _ProfileMovementEmptyCopy copy;

  const _ProfileEmptyMovementState({required this.accent, required this.copy});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(Icons.timeline_rounded, color: accent, size: 29),
          ),
          const SizedBox(height: 12),
          Text(
            copy.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            copy.body,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF667085),
              fontSize: 13,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileLogoControl extends StatelessWidget {
  final Color accent;
  final String brandName;
  final bool uploaded;
  final VoidCallback onTap;

  const _ProfileLogoControl({
    required this.accent,
    required this.brandName,
    required this.uploaded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final initial = brandName.trim().isEmpty
        ? 'A'
        : brandName.trim().substring(0, 1).toUpperCase();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              gradient: uploaded
                  ? LinearGradient(
                      colors: [accent, accent.withValues(alpha: 0.68)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: uploaded ? null : accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Center(
              child: uploaded
                  ? const Icon(
                      Icons.image_rounded,
                      color: Colors.white,
                      size: 28,
                    )
                  : Text(
                      initial,
                      style: TextStyle(
                        color: accent,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  uploaded ? 'Logo brand inserito' : 'Logo brand',
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  uploaded
                      ? 'Tocca per sostituire o rimuovere.'
                      : 'Aggiungi il logo che apparirà nel profilo.',
                  style: const TextStyle(
                    color: Color(0xFF667085),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _ProfileMiniActionButton(
            label: uploaded ? 'Cambia' : 'Carica',
            accent: accent,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}

class _ProfileSettingsActionRow extends StatelessWidget {
  final Color accent;
  final IconData icon;
  final String title;
  final String value;
  final String helper;
  final String actionLabel;
  final VoidCallback onTap;

  const _ProfileSettingsActionRow({
    required this.accent,
    required this.icon,
    required this.title,
    required this.value,
    required this.helper,
    required this.actionLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: accent, size: 21),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF344054),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  helper,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF98A2B3),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _ProfileMiniActionButton(
            label: actionLabel,
            accent: accent,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}

class _ProfileMiniActionButton extends StatelessWidget {
  final String label;
  final Color accent;
  final VoidCallback onTap;

  const _ProfileMiniActionButton({
    required this.label,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: accent,
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.20),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _ProfileSettingsSection extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _ProfileSettingsSection({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: Color(0xFF667085),
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              height: 1.22,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _ProfileColorSwatch extends StatelessWidget {
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _ProfileColorSwatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 46,
        height: 46,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? color : const Color(0xFFE2E8F0),
            width: selected ? 2.4 : 1.2,
          ),
        ),
        child: Container(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: selected
              ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
              : null,
        ),
      ),
    );
  }
}

class _ProfileRoleChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _ProfileRoleChoiceChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? accent : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? accent : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : const Color(0xFF667085),
            fontSize: 12.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _ProfileSettingsButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color accent;
  final bool filled;
  final VoidCallback onTap;

  const _ProfileSettingsButton({
    required this.label,
    required this.icon,
    required this.accent,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: filled ? accent : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: filled ? accent : const Color(0xFFE2E8F0)),
          boxShadow: filled
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.22),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: filled ? Colors.white : accent, size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: filled ? Colors.white : const Color(0xFF111827),
                  fontSize: 14,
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

class _ProfileContractTile extends StatelessWidget {
  final String title;
  final String status;
  final String detail;
  final Color color;

  const _ProfileContractTile({
    required this.title,
    required this.status,
    required this.detail,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(Icons.description_rounded, color: color, size: 21),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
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
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              status,
              style: TextStyle(
                color: color,
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileContactReasonTile extends StatelessWidget {
  final Color accent;
  final IconData icon;
  final String title;
  final String subtitle;

  const _ProfileContactReasonTile({
    required this.accent,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FF),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: accent, size: 21),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF667085),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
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

class _ProfileEmployeesControlPanel extends ConsumerWidget {
  final bool isSender;
  final ValueChanged<String> onMessage;

  const _ProfileEmployeesControlPanel({
    super.key,
    required this.isSender,
    required this.onMessage,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(hostControllerProvider);
    final staff = state.data?.subordinates ?? const <HostSubordinate>[];
    final accent = isSender ? const Color(0xFF2F73F6) : const Color(0xFF6257F6);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: Colors.white.withValues(alpha: 0.74)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.13),
            blurRadius: 28,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(Icons.groups_2_rounded, color: accent, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pannello dipendenti',
                      style: TextStyle(
                        color: Color(0xFF111827),
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Creati dal + con ruoli e permessi ridotti.',
                      style: TextStyle(
                        color: const Color(0xFF667085).withValues(alpha: 0.95),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${staff.length}',
                  style: TextStyle(
                    color: accent,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (state.isLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            )
          else if (staff.isEmpty)
            const _SubordinateEmptyState()
          else
            for (final member in staff) ...[
              _SubordinateMemberRow(
                member: member,
                accent: accent,
                onRemove: () {
                  ref
                      .read(hostControllerProvider.notifier)
                      .removeSubordinate(member.id);
                  onMessage('Dipendente rimosso dal pannello profilo.');
                },
              ),
              const SizedBox(height: 9),
            ],
        ],
      ),
    );
  }
}

class _SenderHubControlCard extends StatelessWidget {
  final ValueChanged<String> onMessage;

  const _SenderHubControlCard({required this.onMessage});

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF2F73F6);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFEAF2FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: Colors.white.withValues(alpha: 0.82)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.13),
            blurRadius: 28,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFF071B45),
                  borderRadius: BorderRadius.circular(21),
                ),
                child: const Icon(
                  Icons.travel_explore_rounded,
                  color: Colors.white,
                  size: 29,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hub Sender',
                      style: TextStyle(
                        color: Color(0xFF111827),
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'La vetrina dove i Receiver ti scoprono.',
                      style: TextStyle(
                        color: Color(0xFF667085),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Row(
            children: [
              Expanded(
                child: _HubMetricTile(
                  icon: Icons.visibility_rounded,
                  value: '0',
                  label: 'Visite hub',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _HubMetricTile(
                  icon: Icons.local_offer_rounded,
                  value: '0',
                  label: 'Offerte attive',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _ProfileActionPill(
                  label: 'Modifica hub',
                  icon: Icons.tune_rounded,
                  color: const Color(0xFF111827),
                  onTap: () => onMessage(
                    'Editor Hub mock: qui modificherai contenuti, servizi e visibilità.',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ProfileActionPill(
                  label: 'Visualizza hub',
                  icon: Icons.open_in_new_rounded,
                  color: accent,
                  onTap: () => onMessage(
                    'Anteprima Hub mock pronta: vista pubblica del profilo Sender.',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HubMetricTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _HubMetricTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 94,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF2F73F6), size: 22),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF667085),
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiverCreatePromotionCard extends StatelessWidget {
  final VoidCallback onTap;

  const _ReceiverCreatePromotionCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFFFFF), Color(0xFFEDEBFF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: Colors.white.withValues(alpha: 0.82)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6257F6).withValues(alpha: 0.20),
              blurRadius: 30,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: const Color(0xFF6257F6),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: 34,
              ),
            ),
            const SizedBox(width: 13),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Crea la tua offerta',
                    style: TextStyle(
                      color: Color(0xFF111827),
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.45,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Step guidati, campi facoltativi e bozza pronta per l’hub.',
                    style: TextStyle(
                      color: Color(0xFF667085),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      height: 1.18,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.82),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_forward_rounded,
                color: Color(0xFF6257F6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReceiverPromotionWizardSheet extends StatefulWidget {
  final Color accent;
  final ValueChanged<_ReceiverPromotionSignal> onCreated;

  const _ReceiverPromotionWizardSheet({
    required this.accent,
    required this.onCreated,
  });

  @override
  State<_ReceiverPromotionWizardSheet> createState() =>
      _ReceiverPromotionWizardSheetState();
}

class _ReceiverPromotionWizardSheetState
    extends State<_ReceiverPromotionWizardSheet> {
  final TextEditingController _titleController = TextEditingController(
    text: 'Esperienza premium',
  );
  final TextEditingController _descriptionController = TextEditingController(
    text: 'Offerta dedicata ai clienti Affyliate con esperienza curata.',
  );
  final TextEditingController _bannerController = TextEditingController(
    text: 'Banner esperienza premium',
  );
  final TextEditingController _partnershipBasePercentController =
      TextEditingController(text: '12');
  final TextEditingController _rulesController = TextEditingController();
  final TextEditingController _questionController = TextEditingController();
  _ReceiverPromotionType _type = _ReceiverPromotionType.walkIn;
  List<_ReceiverOfferQuestion> _formQuestions =
      const <_ReceiverOfferQuestion>[];
  List<String> _bookingDays = const <String>[];
  List<String> _bookingSlots = const <String>[];
  _ReceiverOfferAnswerMode _newQuestionMode = _ReceiverOfferAnswerMode.single;
  bool _requiresConfirmation = true;
  int _step = 0;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _bannerController.dispose();
    _partnershipBasePercentController.dispose();
    _rulesController.dispose();
    _questionController.dispose();
    super.dispose();
  }

  void _next() {
    HapticFeedback.selectionClick();
    if (_step == 2 && !_hasRequiredOfferContent()) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Inserisci titolo, descrizione e banner offerta.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_step < 4) {
      setState(() => _step += 1);
      return;
    }

    final title = _titleController.text.trim().isEmpty
        ? 'Offerta Receiver'
        : _titleController.text.trim();
    final now = DateTime.now();
    widget.onCreated(
      _ReceiverPromotionSignal(
        id: 'promo-${now.microsecondsSinceEpoch}',
        type: _type,
        title: title,
        description: _descriptionController.text.trim().isEmpty
            ? 'Offerta dedicata ai clienti Affyliate.'
            : _descriptionController.text.trim(),
        bannerLabel: _bannerController.text.trim().isEmpty
            ? 'Banner da caricare'
            : _bannerController.text.trim(),
        partnershipBasePercent: _partnershipBasePercentController.text.trim(),
        reward: _partnershipBasePercentController.text.trim().isEmpty
            ? ''
            : '${_partnershipBasePercentController.text.trim()}%',
        target: '',
        minValue: '',
        rules: _rulesController.text.trim(),
        bookingDays: _type == _ReceiverPromotionType.booking
            ? _bookingDays
            : const <String>[],
        bookingSlots: _type == _ReceiverPromotionType.booking
            ? _bookingSlots
            : const <String>[],
        formQuestions: _offerFormQuestions,
        contactChannel: '',
        requiresConfirmation: _requiresConfirmation,
        status: 'draft',
        createdAt: now,
      ),
    );
  }

  bool _hasRequiredOfferContent() {
    return _titleController.text.trim().isNotEmpty &&
        _descriptionController.text.trim().isNotEmpty &&
        _bannerController.text.trim().isNotEmpty;
  }

  List<_ReceiverOfferQuestion> get _offerFormQuestions {
    if (_type == _ReceiverPromotionType.walkIn) {
      return const <_ReceiverOfferQuestion>[];
    }

    return _formQuestions;
  }

  List<_ReceiverOfferQuestion> _defaultQuestionsFor(
    _ReceiverPromotionType type,
  ) {
    switch (type) {
      case _ReceiverPromotionType.walkIn:
        return const <_ReceiverOfferQuestion>[];
      case _ReceiverPromotionType.booking:
        return const [
          _ReceiverOfferQuestion(
            text: 'Quali preferenze vuoi lasciare al cliente?',
            answerMode: _ReceiverOfferAnswerMode.multiple,
          ),
          _ReceiverOfferQuestion(
            text: 'Quali extra possono interessarti?',
            answerMode: _ReceiverOfferAnswerMode.multiple,
          ),
        ];
      case _ReceiverPromotionType.contactRequest:
        return const [
          _ReceiverOfferQuestion(
            text: 'Di cosa hai bisogno?',
            answerMode: _ReceiverOfferAnswerMode.single,
          ),
          _ReceiverOfferQuestion(
            text: 'Quali servizi ti interessano?',
            answerMode: _ReceiverOfferAnswerMode.multiple,
          ),
          _ReceiverOfferQuestion(
            text: 'Quando preferisci essere ricontattato?',
            answerMode: _ReceiverOfferAnswerMode.single,
          ),
        ];
    }
  }

  void _addFormQuestion() {
    final text = _questionController.text.trim();
    if (text.isEmpty) return;

    HapticFeedback.selectionClick();
    setState(() {
      _formQuestions = [
        ..._formQuestions,
        _ReceiverOfferQuestion(text: text, answerMode: _newQuestionMode),
      ];
      _questionController.clear();
      _newQuestionMode = _type == _ReceiverPromotionType.booking
          ? _ReceiverOfferAnswerMode.multiple
          : _ReceiverOfferAnswerMode.single;
    });
  }

  void _toggleBookingDay(String day) {
    HapticFeedback.selectionClick();

    setState(() {
      _bookingDays = _bookingDays.contains(day)
          ? [
              for (final value in _bookingDays)
                if (value != day) value,
            ]
          : [..._bookingDays, day];
    });
  }

  Future<void> _addCustomBookingSlot() async {
    HapticFeedback.selectionClick();
    final start = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
      helpText: 'Da che ora?',
      cancelText: 'Annulla',
      confirmText: 'Avanti',
    );

    if (start == null) return;
    if (!mounted) return;

    final end = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (start.hour + 2).clamp(0, 23), minute: 0),
      helpText: 'Fino a che ora?',
      cancelText: 'Annulla',
      confirmText: 'Aggiungi',
    );

    if (end == null) return;

    final label = '${_formatBookingTime(start)}-${_formatBookingTime(end)}';
    if (_bookingSlots.contains(label)) return;

    setState(() => _bookingSlots = [..._bookingSlots, label]);
  }

  void _toggleBookingSlot(String slot) {
    HapticFeedback.selectionClick();
    setState(() {
      _bookingSlots = _bookingSlots.contains(slot)
          ? [
              for (final value in _bookingSlots)
                if (value != slot) value,
            ]
          : [..._bookingSlots, slot];
    });
  }

  String _formatBookingTime(TimeOfDay value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  void _removeFormQuestion(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _formQuestions = [
        for (int i = 0; i < _formQuestions.length; i++)
          if (i != index) _formQuestions[i],
      ];
    });
  }

  void _toggleFormQuestionMode(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _formQuestions = [
        for (int i = 0; i < _formQuestions.length; i++)
          if (i == index)
            _ReceiverOfferQuestion(
              text: _formQuestions[i].text,
              answerMode:
                  _formQuestions[i].answerMode ==
                      _ReceiverOfferAnswerMode.single
                  ? _ReceiverOfferAnswerMode.multiple
                  : _ReceiverOfferAnswerMode.single,
            )
          else
            _formQuestions[i],
      ];
    });
  }

  void _back() {
    HapticFeedback.selectionClick();
    if (_step == 0) return;
    setState(() => _step -= 1);
  }

  @override
  Widget build(BuildContext context) {
    // Wizard piccolo: ogni step chiede solo le informazioni utili in quel
    // momento, cosi la creazione offerta non diventa un form infinito.
    final titles = ['Partner', 'Tipo', 'Base', 'Form', 'Review'];

    return _SwipeDownToDismiss(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.98),
          borderRadius: BorderRadius.circular(36),
          border: Border.all(color: Colors.white.withValues(alpha: 0.86)),
          boxShadow: [
            BoxShadow(
              color: widget.accent.withValues(alpha: 0.24),
              blurRadius: 36,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ProfileSheetHeader(
                accent: widget.accent,
                icon: Icons.add_business_rounded,
                title: 'Nuova offerta',
                subtitle: 'Crea una bozza pulita per il tuo hub Receiver.',
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (int i = 0; i < titles.length; i++) ...[
                    Expanded(
                      child: _ReceiverPromoStepPill(
                        label: titles[i],
                        active: i == _step,
                        done: i < _step,
                        accent: widget.accent,
                      ),
                    ),
                    if (i != titles.length - 1) const SizedBox(width: 8),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: KeyedSubtree(
                      key: ValueKey('receiver-promo-step-$_step'),
                      child: switch (_step) {
                        0 => _ReceiverPartnershipProposalStep(
                          controller: _partnershipBasePercentController,
                          accent: widget.accent,
                        ),
                        1 => _ReceiverPromoTypeStep(
                          selected: _type,
                          accent: widget.accent,
                          onChanged: (type) {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _type = type;
                              _formQuestions = _defaultQuestionsFor(type);
                              _bookingDays = const <String>[];
                              _bookingSlots = const <String>[];
                              _questionController.clear();
                              _newQuestionMode =
                                  type == _ReceiverPromotionType.booking
                                  ? _ReceiverOfferAnswerMode.multiple
                                  : _ReceiverOfferAnswerMode.single;
                            });
                          },
                        ),
                        2 => _ReceiverPromoFormStep(
                          fields: [
                            _ReceiverPromoFieldSpec(
                              'Titolo offerta',
                              'Es. Etna Sunset Experience',
                              _titleController,
                              Icons.local_offer_rounded,
                            ),
                            _ReceiverPromoFieldSpec(
                              'Descrizione',
                              'Cosa riceve il cliente?',
                              _descriptionController,
                              Icons.subject_rounded,
                              maxLines: 3,
                            ),
                            _ReceiverPromoFieldSpec(
                              'Banner immagine',
                              'Nome o URL immagine banner',
                              _bannerController,
                              Icons.image_rounded,
                            ),
                          ],
                        ),
                        3 => _ReceiverOfferFormStep(
                          type: _type,
                          accent: widget.accent,
                          questions: _formQuestions,
                          bookingDays: _bookingDays,
                          bookingSlots: _bookingSlots,
                          questionController: _questionController,
                          newQuestionMode: _newQuestionMode,
                          rulesController: _rulesController,
                          requiresConfirmation: _requiresConfirmation,
                          onToggleBookingDay: _toggleBookingDay,
                          onAddCustomBookingSlot: _addCustomBookingSlot,
                          onToggleBookingSlot: _toggleBookingSlot,
                          onAddQuestion: _addFormQuestion,
                          onRemoveQuestion: _removeFormQuestion,
                          onToggleQuestionMode: _toggleFormQuestionMode,
                          onNewQuestionModeChanged: (mode) {
                            HapticFeedback.selectionClick();
                            setState(() => _newQuestionMode = mode);
                          },
                          onToggleConfirmation: (value) {
                            HapticFeedback.selectionClick();
                            setState(() => _requiresConfirmation = value);
                          },
                        ),
                        _ => _ReceiverPromoReviewStep(
                          type: _type,
                          title: _titleController.text,
                          description: _descriptionController.text,
                          bannerLabel: _bannerController.text,
                          partnershipBasePercent:
                              _partnershipBasePercentController.text,
                          bookingDays: _bookingDays,
                          bookingSlots: _bookingSlots,
                          formQuestions: _offerFormQuestions,
                          requiresConfirmation: _requiresConfirmation,
                          rules: _rulesController.text,
                          accent: widget.accent,
                        ),
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _ProfileSettingsButton(
                      label: _step == 0 ? 'Annulla' : 'Indietro',
                      icon: _step == 0
                          ? Icons.close_rounded
                          : Icons.arrow_back_rounded,
                      accent: widget.accent,
                      onTap: _step == 0
                          ? () => Navigator.of(context).maybePop()
                          : _back,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ProfileSettingsButton(
                      label: _step == 4 ? 'Crea offerta' : 'Continua',
                      icon: _step == 4
                          ? Icons.check_rounded
                          : Icons.arrow_forward_rounded,
                      accent: widget.accent,
                      filled: true,
                      onTap: _next,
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
}

class _ReceiverPromoStepPill extends StatelessWidget {
  final String label;
  final bool active;
  final bool done;
  final Color accent;

  const _ReceiverPromoStepPill({
    required this.label,
    required this.active,
    required this.done,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: active || done ? accent : const Color(0xFFF3F5FA),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: active || done ? Colors.white : const Color(0xFF667085),
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _ReceiverPartnershipProposalStep extends StatelessWidget {
  final TextEditingController controller;
  final Color accent;

  const _ReceiverPartnershipProposalStep({
    required this.controller,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: const Color(0xFF0B1220),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(19),
                ),
                child: Icon(Icons.handshake_rounded, color: accent, size: 28),
              ),
              const SizedBox(height: 14),
              const Text(
                'Create your promo',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.7,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'per le tue partnership',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.68),
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Questa e la base che il Sender vede quando scopre la tua offerta su Affy.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.56),
                  fontSize: 12.5,
                  height: 1.18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _ReceiverPromoInput(
          spec: _ReceiverPromoFieldSpec(
            'Base trattativa in %',
            'Es. 12',
            controller,
            Icons.percent_rounded,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ),
        const SizedBox(height: 12),
        _ReceiverPromoHelperText(
          text:
              'Nota bene: questa percentuale è solo una proposta iniziale per chi scopre la tua offerta. Verrà sovrascritta dall’accordo scelto nella partnership: quando verrai pagato, conterà la percentuale finale concordata con chi ti invia i clienti.',
        ),
      ],
    );
  }
}

class _ReceiverPromoTypeStep extends StatelessWidget {
  final _ReceiverPromotionType selected;
  final Color accent;
  final ValueChanged<_ReceiverPromotionType> onChanged;

  const _ReceiverPromoTypeStep({
    required this.selected,
    required this.accent,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ReceiverPromoTypeCard(
          type: _ReceiverPromotionType.walkIn,
          selected: selected == _ReceiverPromotionType.walkIn,
          accent: accent,
          title: 'Tipologia: walk-in',
          body:
              'Il cliente arriva, paga e viene validato dal QR al momento giusto.',
          onTap: () => onChanged(_ReceiverPromotionType.walkIn),
        ),
        const SizedBox(height: 10),
        _ReceiverPromoTypeCard(
          type: _ReceiverPromotionType.booking,
          selected: selected == _ReceiverPromotionType.booking,
          accent: accent,
          title: 'Tipologia: form · preset booking',
          body:
              'Imposti giorni, orari e posti disponibili. Il Sender manda clienti prenotabili.',
          onTap: () => onChanged(_ReceiverPromotionType.booking),
        ),
        const SizedBox(height: 10),
        _ReceiverPromoTypeCard(
          type: _ReceiverPromotionType.contactRequest,
          selected: selected == _ReceiverPromotionType.contactRequest,
          accent: accent,
          title: 'Tipologia: form · preset contatto',
          body:
              'Il cliente lascia richiesta, tu confermi e poi il flusso continua.',
          onTap: () => onChanged(_ReceiverPromotionType.contactRequest),
        ),
      ],
    );
  }
}

class _ReceiverPromoTypeCard extends StatelessWidget {
  final _ReceiverPromotionType type;
  final bool selected;
  final Color accent;
  final String title;
  final String body;
  final VoidCallback onTap;

  const _ReceiverPromoTypeCard({
    required this.type,
    required this.selected,
    required this.accent,
    required this.title,
    required this.body,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.10)
              : const Color(0xFFF7F9FE),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? accent : const Color(0xFFE2E8F0),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: selected ? accent : Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                type.icon,
                color: selected ? Colors.white : accent,
                size: 25,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Color(0xFF111827),
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: const TextStyle(
                      color: Color(0xFF667085),
                      fontSize: 12,
                      height: 1.22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: selected ? accent : const Color(0xFFCBD5E1),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReceiverOfferFormStep extends StatelessWidget {
  final _ReceiverPromotionType type;
  final Color accent;
  final List<_ReceiverOfferQuestion> questions;
  final List<String> bookingDays;
  final List<String> bookingSlots;
  final TextEditingController questionController;
  final _ReceiverOfferAnswerMode newQuestionMode;
  final TextEditingController rulesController;
  final bool requiresConfirmation;
  final ValueChanged<String> onToggleBookingDay;
  final VoidCallback onAddCustomBookingSlot;
  final ValueChanged<String> onToggleBookingSlot;
  final VoidCallback onAddQuestion;
  final ValueChanged<int> onRemoveQuestion;
  final ValueChanged<int> onToggleQuestionMode;
  final ValueChanged<_ReceiverOfferAnswerMode> onNewQuestionModeChanged;
  final ValueChanged<bool> onToggleConfirmation;

  const _ReceiverOfferFormStep({
    required this.type,
    required this.accent,
    required this.questions,
    required this.bookingDays,
    required this.bookingSlots,
    required this.questionController,
    required this.newQuestionMode,
    required this.rulesController,
    required this.requiresConfirmation,
    required this.onToggleBookingDay,
    required this.onAddCustomBookingSlot,
    required this.onToggleBookingSlot,
    required this.onAddQuestion,
    required this.onRemoveQuestion,
    required this.onToggleQuestionMode,
    required this.onNewQuestionModeChanged,
    required this.onToggleConfirmation,
  });

  @override
  Widget build(BuildContext context) {
    final isWalkIn = type == _ReceiverPromotionType.walkIn;
    final isBooking = type == _ReceiverPromotionType.booking;

    return Column(
      children: [
        _ReceiverPromoHelperText(
          text: isWalkIn
              ? 'Walk-in: il cliente arriva dall’hub, mostra il QR e viene validato al pagamento.'
              : isBooking
              ? 'Booking: prima scegli giorni e fasce orarie prenotabili, poi aggiungi solo se vuoi domande opzionali per rifinire la richiesta.'
              : 'Form: questi campi vengono mostrati al cliente nell’hub. Le domande sono opzionali e puoi partire dal preset.',
        ),
        const SizedBox(height: 12),
        if (isBooking) ...[
          _ReceiverBookingAvailabilityPicker(
            days: bookingDays,
            slots: bookingSlots,
            accent: accent,
            onToggleDay: onToggleBookingDay,
            onAddCustomSlot: onAddCustomBookingSlot,
            onToggleSlot: onToggleBookingSlot,
          ),
          const SizedBox(height: 10),
        ],
        if (!isWalkIn)
          _ReceiverOfferQuestionBuilder(
            questions: questions,
            controller: questionController,
            newQuestionMode: newQuestionMode,
            accent: accent,
            onAddQuestion: onAddQuestion,
            onRemoveQuestion: onRemoveQuestion,
            onToggleQuestionMode: onToggleQuestionMode,
            onNewQuestionModeChanged: onNewQuestionModeChanged,
          ),
        if (!isWalkIn) const SizedBox(height: 10),
        _ReceiverPromoInput(
          spec: _ReceiverPromoFieldSpec(
            'Regole offerta facoltative',
            'Es. giorni validi, limitazioni, note pubbliche...',
            rulesController,
            Icons.rule_rounded,
            maxLines: 3,
          ),
        ),
        const SizedBox(height: 12),
        _ReceiverConfirmationSwitch(
          value: requiresConfirmation,
          accent: accent,
          onChanged: onToggleConfirmation,
        ),
      ],
    );
  }
}

class _ReceiverBookingAvailabilityPicker extends StatelessWidget {
  final List<String> days;
  final List<String> slots;
  final Color accent;
  final ValueChanged<String> onToggleDay;
  final VoidCallback onAddCustomSlot;
  final ValueChanged<String> onToggleSlot;

  const _ReceiverBookingAvailabilityPicker({
    required this.days,
    required this.slots,
    required this.accent,
    required this.onToggleDay,
    required this.onAddCustomSlot,
    required this.onToggleSlot,
  });

  static const List<String> _dayOptions = [
    'Lun',
    'Mar',
    'Mer',
    'Gio',
    'Ven',
    'Sab',
    'Dom',
  ];

  static const List<String> _slotOptions = [
    '09:00-13:00',
    '15:00-19:00',
    '19:00-23:00',
  ];

  @override
  Widget build(BuildContext context) {
    final visibleSlots = <String>[
      ..._slotOptions,
      for (final slot in slots)
        if (!_slotOptions.contains(slot)) slot,
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FE),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(Icons.calendar_month_rounded, color: accent),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Calendario booking',
                      style: TextStyle(
                        color: Color(0xFF111827),
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Giorni e fasce orarie prenotabili.',
                      style: TextStyle(
                        color: Color(0xFF667085),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const _ReceiverPromoHelperText(
            text:
                'Seleziona i giorni di apertura, tipo Lun-Ven. Le date specifiche restano fuori dal preset e arrivano dal cliente quando prenota.',
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final day in _dayOptions)
                _ReceiverBookingChip(
                  label: day,
                  active: days.contains(day),
                  accent: accent,
                  icon: days.contains(day)
                      ? Icons.check_rounded
                      : Icons.calendar_today_rounded,
                  onTap: () => onToggleDay(day),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Fasce orarie',
                  style: TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              _PressableScale(
                onTap: onAddCustomSlot,
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: accent.withValues(alpha: 0.18)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_rounded, color: accent, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        'Personalizza',
                        style: TextStyle(
                          color: accent,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final slot in visibleSlots)
                _ReceiverBookingChip(
                  label: slot,
                  active: slots.contains(slot),
                  accent: accent,
                  icon: slots.contains(slot)
                      ? Icons.check_rounded
                      : Icons.schedule_rounded,
                  onTap: () => onToggleSlot(slot),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReceiverBookingChip extends StatelessWidget {
  final String label;
  final bool active;
  final Color accent;
  final IconData icon;
  final VoidCallback onTap;

  const _ReceiverBookingChip({
    required this.label,
    required this.active,
    required this.accent,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: active ? accent : Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: active ? accent : const Color(0xFFE2E8F0)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: active ? Colors.white : accent, size: 16),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : const Color(0xFF111827),
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReceiverOfferQuestionBuilder extends StatelessWidget {
  final List<_ReceiverOfferQuestion> questions;
  final TextEditingController controller;
  final _ReceiverOfferAnswerMode newQuestionMode;
  final Color accent;
  final VoidCallback onAddQuestion;
  final ValueChanged<int> onRemoveQuestion;
  final ValueChanged<int> onToggleQuestionMode;
  final ValueChanged<_ReceiverOfferAnswerMode> onNewQuestionModeChanged;

  const _ReceiverOfferQuestionBuilder({
    required this.questions,
    required this.controller,
    required this.newQuestionMode,
    required this.accent,
    required this.onAddQuestion,
    required this.onRemoveQuestion,
    required this.onToggleQuestionMode,
    required this.onNewQuestionModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FE),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.dynamic_form_rounded, color: accent, size: 22),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Domande opzionali',
                  style: TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'facoltative',
                  style: TextStyle(
                    color: accent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (questions.isEmpty)
            const _ReceiverPromoHelperText(
              text:
                  'Aggiungi solo le domande utili: sono facoltative e il cliente le vedrà nell’hub dopo la scelta dell’offerta.',
            )
          else
            for (int i = 0; i < questions.length; i++) ...[
              _ReceiverOfferQuestionTile(
                index: i,
                question: questions[i],
                accent: accent,
                onRemove: () => onRemoveQuestion(i),
                onToggleMode: () => onToggleQuestionMode(i),
              ),
              if (i != questions.length - 1) const SizedBox(height: 8),
            ],
          const SizedBox(height: 12),
          _ReceiverPromoInput(
            spec: _ReceiverPromoFieldSpec(
              'Nuova domanda',
              'Es. Che giorno preferisci?',
              controller,
              Icons.help_rounded,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ReceiverAnswerModePill(
                  label: 'Singola',
                  active: newQuestionMode == _ReceiverOfferAnswerMode.single,
                  accent: accent,
                  onTap: () =>
                      onNewQuestionModeChanged(_ReceiverOfferAnswerMode.single),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ReceiverAnswerModePill(
                  label: 'Multipla',
                  active: newQuestionMode == _ReceiverOfferAnswerMode.multiple,
                  accent: accent,
                  onTap: () => onNewQuestionModeChanged(
                    _ReceiverOfferAnswerMode.multiple,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _PressableScale(
                onTap: onAddQuestion,
                child: Container(
                  width: 52,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: const Icon(Icons.add_rounded, color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReceiverOfferQuestionTile extends StatelessWidget {
  final int index;
  final _ReceiverOfferQuestion question;
  final Color accent;
  final VoidCallback onRemove;
  final VoidCallback onToggleMode;

  const _ReceiverOfferQuestionTile({
    required this.index,
    required this.question,
    required this.accent,
    required this.onRemove,
    required this.onToggleMode,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${index + 1}',
              style: TextStyle(
                color: accent,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question.text,
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 13.2,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                _ReceiverAnswerModeChip(
                  label: question.answerLabel,
                  accent: accent,
                  onTap: onToggleMode,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _PressableScale(
            onTap: onRemove,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFFF3F5FA),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.close_rounded,
                color: Color(0xFF667085),
                size: 19,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiverAnswerModePill extends StatelessWidget {
  final String label;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  const _ReceiverAnswerModePill({
    required this.label,
    required this.active,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? accent : Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: active ? accent : const Color(0xFFE2E8F0)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : const Color(0xFF667085),
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _ReceiverAnswerModeChip extends StatelessWidget {
  final String label;
  final Color accent;
  final VoidCallback onTap;

  const _ReceiverAnswerModeChip({
    required this.label,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: accent,
            fontSize: 10.8,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _ReceiverConfirmationSwitch extends StatelessWidget {
  final bool value;
  final Color accent;
  final ValueChanged<bool> onChanged;

  const _ReceiverConfirmationSwitch({
    required this.value,
    required this.accent,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: value
              ? accent.withValues(alpha: 0.10)
              : const Color(0xFFF7F9FE),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: value
                ? accent.withValues(alpha: 0.24)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: value ? accent : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: value ? accent : const Color(0xFFCBD5E1),
                ),
              ),
              child: value
                  ? const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 19,
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Richiede conferma Receiver',
                    style: TextStyle(
                      color: Color(0xFF111827),
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Se disattivo, il cliente può prenotarsi/usufruire direttamente dall’hub.',
                    style: TextStyle(
                      color: Color(0xFF667085),
                      fontSize: 11.5,
                      height: 1.18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReceiverPromoReviewStep extends StatelessWidget {
  final _ReceiverPromotionType type;
  final String title;
  final String description;
  final String bannerLabel;
  final String partnershipBasePercent;
  final List<String> bookingDays;
  final List<String> bookingSlots;
  final List<_ReceiverOfferQuestion> formQuestions;
  final bool requiresConfirmation;
  final String rules;
  final Color accent;

  const _ReceiverPromoReviewStep({
    required this.type,
    required this.title,
    required this.description,
    required this.bannerLabel,
    required this.partnershipBasePercent,
    required this.bookingDays,
    required this.bookingSlots,
    required this.formQuestions,
    required this.requiresConfirmation,
    required this.rules,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      ('Tipologia', type.kindCode == 'walk_in' ? 'Walk-in' : 'Form'),
      if (type.kindCode == 'form') ('Preset form', type.label),
      ('Nome', title.trim().isEmpty ? 'Offerta Receiver' : title.trim()),
      (
        'Descrizione',
        description.trim().isEmpty
            ? 'Offerta dedicata ai clienti Affyliate.'
            : description.trim(),
      ),
      (
        'Banner',
        bannerLabel.trim().isEmpty ? 'Banner da caricare' : bannerLabel.trim(),
      ),
      (
        'Base trattativa',
        partnershipBasePercent.trim().isEmpty
            ? 'Da proporre in partnership'
            : '${partnershipBasePercent.trim()}% proposta iniziale',
      ),
      if (type == _ReceiverPromotionType.booking)
        (
          'Giorni booking',
          bookingDays.isEmpty ? 'Da definire' : bookingDays.join(' · '),
        ),
      if (type == _ReceiverPromotionType.booking)
        (
          'Fasce orarie',
          bookingSlots.isEmpty ? 'Da definire' : bookingSlots.join(' · '),
        ),
      if (type.kindCode == 'form')
        (
          'Domande opzionali',
          formQuestions.isEmpty
              ? 'Da definire'
              : formQuestions
                    .map(
                      (question) =>
                          '${question.text} (${question.answerLabel})',
                    )
                    .join(' · '),
        ),
      ('Conferma', requiresConfirmation ? 'Richiesta' : 'Non richiesta'),
      if (rules.trim().isNotEmpty) ('Regole', rules.trim()),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FE),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Icon(type.icon, color: accent, size: 30),
          const SizedBox(height: 10),
          for (final row in rows) ...[
            _ReceiverPromoReviewRow(label: row.$1, value: row.$2),
            if (row != rows.last) const Divider(height: 18),
          ],
          const SizedBox(height: 12),
          const _ReceiverPromoHelperText(
            text:
                'Creando l’offerta parte un signal predisposto verso backend, profile page e Affy.',
          ),
        ],
      ),
    );
  }
}

class _ReceiverPromoReviewRow extends StatelessWidget {
  final String label;
  final String value;

  const _ReceiverPromoReviewRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 82,
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF667085),
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value.isEmpty ? 'Da definire' : value,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 13,
              height: 1.22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

class _ReceiverPromoHelperText extends StatelessWidget {
  final String text;

  const _ReceiverPromoHelperText({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F5FA),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF667085),
          fontSize: 12,
          height: 1.25,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _ReceiverPromoFieldSpec {
  final String label;
  final String hint;
  final TextEditingController controller;
  final IconData icon;
  final int maxLines;
  final TextInputType keyboardType;

  const _ReceiverPromoFieldSpec(
    this.label,
    this.hint,
    this.controller,
    this.icon, {
    this.maxLines = 1,
    this.keyboardType = TextInputType.text,
  });
}

class _ReceiverPromoFormStep extends StatelessWidget {
  final List<_ReceiverPromoFieldSpec> fields;

  const _ReceiverPromoFormStep({required this.fields});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (int i = 0; i < fields.length; i++) ...[
          _ReceiverPromoInput(spec: fields[i]),
          if (i != fields.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _ReceiverPromoInput extends StatelessWidget {
  final _ReceiverPromoFieldSpec spec;

  const _ReceiverPromoInput({required this.spec});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FE),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        crossAxisAlignment: spec.maxLines > 1
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Icon(spec.icon, color: const Color(0xFF6257F6), size: 23),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: spec.controller,
              maxLines: spec.maxLines,
              keyboardType: spec.keyboardType,
              scrollPadding: const EdgeInsets.only(bottom: 180),
              decoration: InputDecoration(
                labelText: spec.label,
                hintText: spec.hint,
                border: InputBorder.none,
                isDense: true,
              ),
              style: const TextStyle(
                color: Color(0xFF111827),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiverPromotionMock {
  final String title;
  final String description;
  final String bannerLabel;
  final String subtitle;
  final String status;
  final Color color;
  final _ReceiverPromotionType type;

  const _ReceiverPromotionMock({
    required this.title,
    required this.description,
    required this.bannerLabel,
    required this.subtitle,
    required this.status,
    required this.color,
    required this.type,
  });
}

const List<_ReceiverPromotionMock> _initialReceiverPromotions = [
  _ReceiverPromotionMock(
    title: 'Etna Sunset',
    description: 'Esperienza serale per clienti premium in arrivo da partner.',
    bannerLabel: 'etna-sunset-banner.jpg',
    subtitle: '0 clienti',
    status: 'Bozza mock',
    color: Color(0xFF6257F6),
    type: _ReceiverPromotionType.walkIn,
  ),
  _ReceiverPromotionMock(
    title: 'Transfer Aeroporto',
    description: 'Prenotazione transfer con orari gestiti dal Receiver.',
    bannerLabel: 'transfer-airport-cover.jpg',
    subtitle: '0 clienti',
    status: 'Pronta',
    color: Color(0xFF17B26A),
    type: _ReceiverPromotionType.booking,
  ),
  _ReceiverPromotionMock(
    title: 'Experience Pack',
    description: 'Form contatto per pacchetti locali su richiesta.',
    bannerLabel: 'experience-pack-cover.jpg',
    subtitle: '0 clienti',
    status: 'Da collegare QR',
    color: Color(0xFF2F73F6),
    type: _ReceiverPromotionType.contactRequest,
  ),
];

class _ReceiverPromotionShelf extends StatelessWidget {
  final List<_ReceiverPromotionMock> promotions;
  final ValueChanged<_ReceiverPromotionMock> onOpenPromotion;

  const _ReceiverPromotionShelf({
    required this.promotions,
    required this.onOpenPromotion,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: Colors.white.withValues(alpha: 0.74)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.13),
            blurRadius: 28,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFF6257F6).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.local_offer_rounded,
                  color: Color(0xFF6257F6),
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Offerte Receiver',
                      style: TextStyle(
                        color: Color(0xFF111827),
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Scorri e gestisci le offerte del tuo hub.',
                      style: TextStyle(
                        color: Color(0xFF667085),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 156,
            child: ListView.separated(
              physics: const BouncingScrollPhysics(),
              scrollDirection: Axis.horizontal,
              itemCount: promotions.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final promo = promotions[index];
                return _ReceiverPromoPreviewCard(
                  title: promo.title,
                  subtitle: promo.subtitle,
                  status: promo.status,
                  color: promo.color,
                  type: promo.type,
                  onTap: () => onOpenPromotion(promo),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiverPromoPreviewCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String status;
  final Color color;
  final _ReceiverPromotionType type;
  final VoidCallback onTap;

  const _ReceiverPromoPreviewCard({
    required this.title,
    required this.subtitle,
    required this.status,
    required this.color,
    required this.type,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        width: 224,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: 0.16),
              Colors.white.withValues(alpha: 0.96),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(type.icon, color: Colors.white, size: 22),
                ),
                const Spacer(),
                Icon(Icons.swipe_rounded, color: color, size: 21),
              ],
            ),
            const Spacer(),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF111827),
                fontSize: 17,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                color: Color(0xFF667085),
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                status,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 11.5,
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

class _ReceiverPromotionDetailsSheet extends StatelessWidget {
  final _ReceiverPromotionMock promotion;
  final Color accent;
  final ValueChanged<String> onMessage;

  const _ReceiverPromotionDetailsSheet({
    required this.promotion,
    required this.accent,
    required this.onMessage,
  });

  @override
  Widget build(BuildContext context) {
    return _SwipeDownToDismiss(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.86,
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.98),
          borderRadius: BorderRadius.circular(36),
          border: Border.all(color: Colors.white.withValues(alpha: 0.84)),
          boxShadow: [
            BoxShadow(
              color: promotion.color.withValues(alpha: 0.22),
              blurRadius: 34,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 5,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD8DEE8),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const Spacer(),
                    _PressableScale(
                      onTap: () => Navigator.of(context).maybePop(),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F5FA),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: Color(0xFF667085),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  height: 142,
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        promotion.color.withValues(alpha: 0.95),
                        const Color(0xFF0B1220),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Icon(
                              promotion.type.icon,
                              color: Colors.white,
                              size: 25,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              promotion.type.kindCode == 'walk_in'
                                  ? 'WALK-IN'
                                  : 'FORM',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        promotion.bannerLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.74),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  promotion.title,
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.9,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  promotion.description,
                  style: const TextStyle(
                    color: Color(0xFF475467),
                    fontSize: 15,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _AffyInfoTile(
                        icon: promotion.type.icon,
                        label: 'Tipologia',
                        value: promotion.type.kindCode == 'walk_in'
                            ? 'Walk-in'
                            : promotion.type.label,
                        accent: promotion.color,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _AffyInfoTile(
                        icon: Icons.timeline_rounded,
                        label: 'Stato',
                        value: promotion.status,
                        accent: promotion.color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _ProfileSettingsButton(
                        label: 'Modifica',
                        icon: Icons.tune_rounded,
                        accent: const Color(0xFF111827),
                        onTap: () => onMessage(
                          'Modifica offerta pronta: ${promotion.title}.',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ProfileSettingsButton(
                        label: 'Apri hub',
                        icon: Icons.open_in_new_rounded,
                        accent: accent,
                        filled: true,
                        onTap: () => onMessage(
                          'Apro hub con offerta ${promotion.title}.',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileBadgeExtension extends StatelessWidget {
  final _AffyIdentity identity;
  final bool isSender;
  final Color accent;
  final Color ink;
  final Color soft;
  final String roleLabel;
  final bool editMode;
  final Set<String> hiddenFields;
  final TextEditingController nameController;
  final TextEditingController sectorController;
  final TextEditingController cityController;
  final TextEditingController countryController;
  final TextEditingController descriptionController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController vatController;
  final VoidCallback onClose;
  final VoidCallback onToggleEdit;
  final ValueChanged<String> onToggleHiddenField;
  final VoidCallback onShare;
  final VoidCallback onShowMore;
  final VoidCallback onSave;

  const _ProfileBadgeExtension({
    super.key,
    required this.identity,
    required this.isSender,
    required this.accent,
    required this.ink,
    required this.soft,
    required this.roleLabel,
    required this.editMode,
    required this.hiddenFields,
    required this.nameController,
    required this.sectorController,
    required this.cityController,
    required this.countryController,
    required this.descriptionController,
    required this.emailController,
    required this.phoneController,
    required this.vatController,
    required this.onClose,
    required this.onToggleEdit,
    required this.onToggleHiddenField,
    required this.onShare,
    required this.onShowMore,
    required this.onSave,
  });

  bool _hidden(String field) => hiddenFields.contains(field);

  String _value(String field, String value) {
    return _hidden(field) ? 'Oscurato' : value;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.97),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
          bottomLeft: Radius.circular(36),
          bottomRight: Radius.circular(36),
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.72)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 30,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 54,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFD8DEE8),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              _IdentityLetterMark(identity: identity, isSender: isSender),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _value('name', nameController.text),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: ink,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.7,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_value('sector', sectorController.text)} · ${_value('city', cityController.text)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF667085),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              _ProfileRoundAction(
                icon: editMode ? Icons.close_rounded : Icons.edit_rounded,
                color: accent,
                onTap: onToggleEdit,
              ),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: _hidden('description')
                ? Container(
                    key: const ValueKey('description-hidden'),
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F5FA),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.visibility_off_rounded, color: accent),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Descrizione oscurata dal proprietario.',
                            style: TextStyle(
                              color: Color(0xFF475467),
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Text(
                    key: const ValueKey('description-visible'),
                    descriptionController.text,
                    maxLines: 8,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF475467),
                      fontSize: 14.5,
                      height: 1.28,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          const SizedBox(height: 16),
          _ProfileRoleMetrics(
            identity: identity,
            isSender: isSender,
            accent: accent,
            soft: soft,
            hiddenFields: hiddenFields,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ProfileActionPill(
                  label: 'Condividi',
                  icon: Icons.ios_share_rounded,
                  color: ink,
                  onTap: onShare,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ProfileActionPill(
                  label: 'Mostra di più',
                  icon: Icons.unfold_more_rounded,
                  color: accent,
                  onTap: onShowMore,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _ProfileActionPill(
            label: 'Chiudi scheda',
            icon: Icons.keyboard_arrow_down_rounded,
            color: const Color(0xFF111827),
            onTap: onClose,
          ),
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: editMode
                  ? _ProfileEditDeck(
                      key: const ValueKey('profile-edit-deck'),
                      isSender: isSender,
                      accent: accent,
                      nameController: nameController,
                      sectorController: sectorController,
                      cityController: cityController,
                      countryController: countryController,
                      descriptionController: descriptionController,
                      emailController: emailController,
                      phoneController: phoneController,
                      vatController: vatController,
                      hiddenFields: hiddenFields,
                      onToggleHiddenField: onToggleHiddenField,
                      onSave: onSave,
                    )
                  : _ProfileReadDeck(
                      key: const ValueKey('profile-read-deck'),
                      isSender: isSender,
                      accent: accent,
                      roleLabel: roleLabel,
                      email: emailController.text,
                      phone: phoneController.text,
                      vat: vatController.text,
                      country: countryController.text,
                      hiddenFields: hiddenFields,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileReadDeck extends StatelessWidget {
  final bool isSender;
  final Color accent;
  final String roleLabel;
  final String email;
  final String phone;
  final String vat;
  final String country;
  final Set<String> hiddenFields;

  const _ProfileReadDeck({
    super.key,
    required this.isSender,
    required this.accent,
    required this.roleLabel,
    required this.email,
    required this.phone,
    required this.vat,
    required this.country,
    required this.hiddenFields,
  });

  String _value(String field, String value) {
    return hiddenFields.contains(field) ? 'Oscurato' : value;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ProfileEmbeddedSection(
          title: 'Identità operativa',
          icon: Icons.storefront_rounded,
          accent: accent,
          children: [
            _ProfileInfoLine(label: 'Ruolo', value: roleLabel),
            _ProfileInfoLine(label: 'Paese', value: _value('country', country)),
            _ProfileInfoLine(label: 'Email', value: _value('email', email)),
            _ProfileInfoLine(label: 'Telefono', value: _value('phone', phone)),
            _ProfileInfoLine(label: 'Tax ID', value: _value('vat', vat)),
          ],
        ),
        const SizedBox(height: 12),
        _ProfileEmbeddedSection(
          title: isSender ? 'Affy Sender' : 'Centro Receiver',
          icon: isSender ? Icons.north_east_rounded : Icons.south_west_rounded,
          accent: accent,
          children: isSender
              ? [
                  _ProfileInfoLine(
                    label: 'Affy attive',
                    value: _value('activeAffy', '0'),
                  ),
                  _ProfileInfoLine(
                    label: 'Clienti inviati',
                    value: _value('clientsMoved', '0'),
                  ),
                  _ProfileInfoLine(
                    label: 'Commissioni maturate',
                    value: _value('wallet', '€0,00'),
                  ),
                  _ProfileInfoLine(
                    label: 'Offerte salvate',
                    value: _value('promotions', '0'),
                  ),
                ]
              : [
                  _ProfileInfoLine(
                    label: 'Collaborazioni attive',
                    value: _value('activeAffy', '0'),
                  ),
                  _ProfileInfoLine(
                    label: 'QR attivi',
                    value: _value('qr', '0'),
                  ),
                  _ProfileInfoLine(
                    label: 'Clienti ricevuti',
                    value: _value('clientsMoved', '0'),
                  ),
                  _ProfileInfoLine(
                    label: 'Valore generato',
                    value: _value('wallet', '€0,00'),
                  ),
                ],
        ),
        const SizedBox(height: 12),
        _ProfileEmbeddedSection(
          title: 'Trust',
          icon: Icons.shield_rounded,
          accent: accent,
          children: [_ProfileTrustChecklist(accent: accent)],
        ),
      ],
    );
  }
}

class _ProfileRoleMetrics extends StatelessWidget {
  final _AffyIdentity identity;
  final bool isSender;
  final Color accent;
  final Color soft;
  final Set<String> hiddenFields;

  const _ProfileRoleMetrics({
    required this.identity,
    required this.isSender,
    required this.accent,
    required this.soft,
    this.hiddenFields = const <String>{},
  });

  String _value(String field, String value) {
    return hiddenFields.contains(field) ? '•••' : value;
  }

  @override
  Widget build(BuildContext context) {
    final metrics = isSender
        ? [
            (
              'Affy attive',
              _value('activeAffy', identity.activeAffy),
              Icons.hub_rounded,
              soft,
            ),
            (
              'Clienti mossi',
              _value('clientsMoved', identity.clientsMoved),
              Icons.trending_up_rounded,
              soft,
            ),
            (
              'Commissioni',
              _value('wallet', identity.walletValue),
              Icons.account_balance_wallet_rounded,
              const Color(0xFFEDEBFF),
            ),
            (
              'AffyRating',
              _value('rating', identity.affyRating.toStringAsFixed(0)),
              Icons.verified_rounded,
              const Color(0xFFEAF2FF),
            ),
          ]
        : [
            (
              'Valore generato',
              _value('wallet', identity.walletValue),
              Icons.payments_rounded,
              const Color(0xFFEDEBFF),
            ),
            (
              'Collaborazioni',
              _value('activeAffy', identity.activeAffy),
              Icons.handshake_rounded,
              soft,
            ),
            (
              'QR attivi',
              _value('qr', '0'),
              Icons.qr_code_2_rounded,
              const Color(0xFFEAF2FF),
            ),
            (
              'Trust',
              _value('trust', 'OK'),
              Icons.shield_rounded,
              const Color(0xFFF3F5FA),
            ),
          ];

    return Column(
      children: [
        for (var row = 0; row < 2; row++) ...[
          Row(
            children: [
              for (var col = 0; col < 2; col++) ...[
                Expanded(
                  child: _ProfileWidgetMetric(
                    label: metrics[row * 2 + col].$1,
                    value: metrics[row * 2 + col].$2,
                    icon: metrics[row * 2 + col].$3,
                    accent: accent,
                    soft: metrics[row * 2 + col].$4,
                  ),
                ),
                if (col == 0) const SizedBox(width: 10),
              ],
            ],
          ),
          if (row == 0) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _ProfileEditDeck extends StatelessWidget {
  final bool isSender;
  final Color accent;
  final TextEditingController nameController;
  final TextEditingController sectorController;
  final TextEditingController cityController;
  final TextEditingController countryController;
  final TextEditingController descriptionController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController vatController;
  final Set<String> hiddenFields;
  final ValueChanged<String> onToggleHiddenField;
  final VoidCallback onSave;

  const _ProfileEditDeck({
    super.key,
    required this.isSender,
    required this.accent,
    required this.nameController,
    required this.sectorController,
    required this.cityController,
    required this.countryController,
    required this.descriptionController,
    required this.emailController,
    required this.phoneController,
    required this.vatController,
    required this.hiddenFields,
    required this.onToggleHiddenField,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ProfileEmbeddedSection(
          title: 'Modifica badge',
          icon: Icons.tune_rounded,
          accent: accent,
          children: [
            _ProfileInputField(
              controller: nameController,
              label: 'Nome attività',
              icon: Icons.badge_rounded,
            ),
            _ProfileInputField(
              controller: sectorController,
              label: 'Categoria',
              icon: Icons.category_rounded,
            ),
            Row(
              children: [
                Expanded(
                  child: _ProfileInputField(
                    controller: cityController,
                    label: 'Città',
                    icon: Icons.location_on_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ProfileInputField(
                    controller: countryController,
                    label: 'Paese',
                    icon: Icons.public_rounded,
                  ),
                ),
              ],
            ),
            _ProfileInputField(
              controller: descriptionController,
              label: 'Descrizione pubblica',
              icon: Icons.notes_rounded,
              maxLines: 4,
            ),
          ],
        ),
        const SizedBox(height: 12),
        _ProfilePrivacyDeck(
          accent: accent,
          hiddenFields: hiddenFields,
          onToggleField: onToggleHiddenField,
        ),
        const SizedBox(height: 12),
        _ProfileEmbeddedSection(
          title: 'Operatività',
          icon: Icons.manage_accounts_rounded,
          accent: accent,
          children: [
            _ProfileRoleStrip(isSender: isSender, accent: accent),
            _ProfileInputField(
              controller: emailController,
              label: 'Email operativa',
              icon: Icons.alternate_email_rounded,
              keyboardType: TextInputType.emailAddress,
            ),
            _ProfileInputField(
              controller: phoneController,
              label: 'Telefono',
              icon: Icons.phone_rounded,
              keyboardType: TextInputType.phone,
            ),
            _ProfileInputField(
              controller: vatController,
              label: 'Partita IVA / Tax ID',
              icon: Icons.receipt_long_rounded,
            ),
          ],
        ),
        const SizedBox(height: 14),
        _ProfileActionPill(
          label: 'Salva modifiche profilo',
          icon: Icons.check_rounded,
          color: const Color(0xFF0B1220),
          onTap: onSave,
        ),
      ],
    );
  }
}

class _ProfilePrivacyDeck extends StatelessWidget {
  final Color accent;
  final Set<String> hiddenFields;
  final ValueChanged<String> onToggleField;

  const _ProfilePrivacyDeck({
    required this.accent,
    required this.hiddenFields,
    required this.onToggleField,
  });

  @override
  Widget build(BuildContext context) {
    const fields = [
      ('name', 'Nome attività', Icons.badge_rounded),
      ('sector', 'Categoria', Icons.category_rounded),
      ('city', 'Città', Icons.location_on_rounded),
      ('description', 'Descrizione', Icons.notes_rounded),
      ('activeAffy', 'Affy attive', Icons.hub_rounded),
      ('clientsMoved', 'Clienti mossi', Icons.trending_up_rounded),
      ('wallet', 'Valore economico', Icons.payments_rounded),
      ('rating', 'AffyRating', Icons.verified_rounded),
      ('email', 'Email', Icons.alternate_email_rounded),
      ('phone', 'Telefono', Icons.phone_rounded),
      ('vat', 'Tax ID', Icons.receipt_long_rounded),
    ];

    return _ProfileEmbeddedSection(
      title: 'Privacy pubblica',
      icon: Icons.visibility_off_rounded,
      accent: accent,
      children: [
        const Text(
          'Oscura singolarmente ciò che non vuoi mostrare fuori dalla tua azienda.',
          style: TextStyle(
            color: Color(0xFF667085),
            fontSize: 12.5,
            height: 1.28,
            fontWeight: FontWeight.w800,
          ),
        ),
        for (final field in fields)
          _ProfilePrivacyToggleRow(
            label: field.$2,
            icon: field.$3,
            hidden: hiddenFields.contains(field.$1),
            accent: accent,
            onChanged: () => onToggleField(field.$1),
          ),
      ],
    );
  }
}

class _ProfilePrivacyToggleRow extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool hidden;
  final Color accent;
  final VoidCallback onChanged;

  const _ProfilePrivacyToggleRow({
    required this.label,
    required this.icon,
    required this.hidden,
    required this.accent,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 54),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hidden ? 'Oscurato fuori dal tuo account' : 'Visibile',
                  style: TextStyle(
                    color: hidden ? accent : const Color(0xFF667085),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: hidden,
            activeThumbColor: accent,
            onChanged: (_) => onChanged(),
          ),
        ],
      ),
    );
  }
}

class _ProfileEmbeddedSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accent;
  final List<Widget> children;

  const _ProfileEmbeddedSection({
    required this.title,
    required this.icon,
    required this.accent,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F5FA),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 21),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF111827),
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _ProfileInfoLine extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileInfoLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 50),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF667085),
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF111827),
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileRoundAction extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ProfileRoundAction({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }
}

class _ProfileActionPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ProfileActionPill({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        height: 58,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.20),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 21),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14.5,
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

class _ProfileWidgetMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  final Color soft;

  const _ProfileWidgetMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    required this.soft,
  });

  @override
  Widget build(BuildContext context) {
    final isNewRating = label == 'AffyRating' && value == '50';

    return Container(
      height: 94,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 22),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 20,
                    height: 1,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (isNewRating) ...[
                const SizedBox(width: 5),
                const Padding(
                  padding: EdgeInsets.only(bottom: 1),
                  child: _AffyNewPill(color: Color(0xFF111827)),
                ),
              ],
            ],
          ),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF667085),
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileInputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final int maxLines;
  final TextInputType? keyboardType;

  const _ProfileInputField({
    required this.controller,
    required this.label,
    required this.icon,
    this.maxLines = 1,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      scrollPadding: const EdgeInsets.only(bottom: 180),
      style: const TextStyle(
        color: Color(0xFF111827),
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF6257F6)),
        filled: true,
        fillColor: const Color(0xFFF3F5FA),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: Color(0xFF6257F6), width: 1.4),
        ),
        labelStyle: const TextStyle(
          color: Color(0xFF667085),
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _ProfileRoleStrip extends StatelessWidget {
  final bool isSender;
  final Color accent;

  const _ProfileRoleStrip({required this.isSender, required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F5FA),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ProfileRolePill(
              label: 'Sender',
              icon: Icons.north_east_rounded,
              active: isSender,
              accent: accent,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _ProfileRolePill(
              label: 'Receiver',
              icon: Icons.south_west_rounded,
              active: !isSender,
              accent: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileRolePill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final Color accent;

  const _ProfileRolePill({
    required this.label,
    required this.icon,
    required this.active,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      height: 48,
      decoration: BoxDecoration(
        color: active ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        boxShadow: active
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: 0.16),
                  blurRadius: 14,
                  offset: const Offset(0, 7),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: active ? accent : const Color(0xFF98A2B3),
            size: 19,
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
              color: active ? const Color(0xFF111827) : const Color(0xFF98A2B3),
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnalyticsPaymentPanel extends StatelessWidget {
  final bool isSender;
  final Color accent;
  final String iban;
  final int receiverDueCents;
  final int senderCreditCents;
  final int generatedCents;

  const _AnalyticsPaymentPanel({
    super.key,
    required this.isSender,
    required this.accent,
    required this.iban,
    this.receiverDueCents = 0,
    this.senderCreditCents = 0,
    this.generatedCents = 0,
  });

  @override
  Widget build(BuildContext context) {
    final hasReceiverDue = receiverDueCents > 0;
    final amount = _formatEuroCents(
      isSender ? senderCreditCents : receiverDueCents,
    );
    final generatedAmount = _formatEuroCents(generatedCents);
    const dueDate = '25 giugno 2026';
    const green = Color(0xFF17B26A);
    final textColor = isSender ? const Color(0xFF111827) : Colors.white;
    final mutedColor = isSender
        ? const Color(0xFF667085)
        : const Color(0xFFDDD9FF);
    final panelColor = isSender ? Colors.white : const Color(0xFF16182A);
    final innerColor = isSender
        ? const Color(0xFFF4F7FF)
        : const Color(0xFF0E1020);
    final borderColor = isSender
        ? const Color(0xFFE2E8F0)
        : const Color(0xFF9188FF).withValues(alpha: 0.28);
    final title = isSender
        ? 'Da incassare'
        : hasReceiverDue
        ? 'Da pagare'
        : 'Non hai nulla da pagare';
    final subtitle = isSender
        ? 'Prossimo payout: $dueDate'
        : hasReceiverDue
        ? 'Scadenza: $dueDate'
        : 'Quando avrai importi in sospeso appariranno qui.';
    final paymentColor = isSender ? accent : green;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: panelColor,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isSender ? 0.08 : 0.16),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Pagamenti',
                style: TextStyle(
                  color: textColor,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
              const Spacer(),
              _ProfilePaymentInfoButton(
                accent: paymentColor,
                onTap: () => _showPaymentSplitInfo(context),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: innerColor,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: paymentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        isSender
                            ? Icons.account_balance_wallet_rounded
                            : hasReceiverDue
                            ? Icons.payments_rounded
                            : Icons.check_rounded,
                        color: paymentColor,
                        size: 25,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: mutedColor,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              height: 1.18,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 88),
                      child: FittedBox(
                        alignment: Alignment.centerRight,
                        fit: BoxFit.scaleDown,
                        child: Text(
                          amount,
                          maxLines: 1,
                          style: TextStyle(
                            color: textColor,
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _ProfilePaymentImpactTile(
                        label: isSender ? 'Da incassare' : 'Da pagare',
                        value: amount,
                        icon: isSender
                            ? Icons.account_balance_wallet_rounded
                            : Icons.payments_rounded,
                        color: paymentColor,
                        textColor: textColor,
                        mutedColor: mutedColor,
                        isDark: !isSender,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ProfilePaymentImpactTile(
                        label: isSender ? 'Valore mosso' : 'Generato',
                        value: generatedAmount,
                        icon: Icons.trending_up_rounded,
                        color: accent,
                        textColor: textColor,
                        mutedColor: mutedColor,
                        isDark: !isSender,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                isSender
                    ? _ProfilePaymentStatusPill(
                        label: 'Payout',
                        value: _compactIban(iban),
                        color: paymentColor,
                        textColor: textColor,
                        mutedColor: mutedColor,
                        isDark: !isSender,
                      )
                    : hasReceiverDue
                    ? SizedBox(
                        width: double.infinity,
                        child: _ProfilePayButton(
                          color: green,
                          onTap: () => _openReceiverBillingPage(
                            context,
                            amount: amount,
                            generatedAmount: generatedAmount,
                            dueDate: dueDate,
                            color: green,
                          ),
                        ),
                      )
                    : _ProfileNoDuePill(color: green),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _compactIban(String value) {
    if (value.length <= 10) return value;
    return '${value.substring(0, 4)} ••• ${value.substring(value.length - 4)}';
  }

  String _formatEuroCents(int cents) {
    final euros = cents ~/ 100;
    final decimals = (cents % 100).abs().toString().padLeft(2, '0');
    return '€$euros,$decimals';
  }

  void _openReceiverBillingPage(
    BuildContext context, {
    required String amount,
    required String generatedAmount,
    required String dueDate,
    required Color color,
  }) {
    HapticFeedback.mediumImpact();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _ReceiverBillingMockPage(
          amount: amount,
          generatedAmount: generatedAmount,
          dueDate: dueDate,
          accent: color,
        ),
      ),
    );
  }

  void _showPaymentSplitInfo(BuildContext context) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.34),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            _sheetBottomInset(context, 16),
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 30,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Icon(Icons.info_rounded, color: accent),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Come funziona lo split',
                        style: TextStyle(
                          color: Color(0xFF111827),
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  isSender
                      ? 'Quando un Receiver valida clienti, QR o accordi, Affyliate aggrega i crediti e prepara il payout nella data prevista.'
                      : 'Tu fai un solo pagamento. Affyliate divide automaticamente l’importo tra Sender, QR validati e accordi collegati.',
                  style: TextStyle(
                    color: Color(0xFF667085),
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    height: 1.28,
                  ),
                ),
                const SizedBox(height: 18),
                _ProfileActionPill(
                  label: 'Ho capito',
                  icon: Icons.check_rounded,
                  color: const Color(0xFF0B1220),
                  onTap: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ReceiverBillingMockPage extends StatelessWidget {
  final String amount;
  final String generatedAmount;
  final String dueDate;
  final Color accent;

  const _ReceiverBillingMockPage({
    required this.amount,
    required this.generatedAmount,
    required this.dueDate,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
          children: [
            Row(
              children: [
                _PressableScale(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      color: Color(0xFF111827),
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'MOCK',
                    style: TextStyle(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(34),
                border: Border.all(color: Colors.white),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 28,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(23),
                    ),
                    child: Icon(Icons.receipt_long_rounded, color: accent),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Fatturazione Receiver',
                    style: TextStyle(
                      color: Color(0xFF111827),
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.9,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Riepilogo pulito prima del pagamento.',
                    style: TextStyle(
                      color: Color(0xFF667085),
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _BillingSummaryRow(label: 'Da pagare', value: amount),
                  _BillingSummaryRow(label: 'Scadenza', value: dueDate),
                  _BillingSummaryRow(
                    label: 'Generato da Affyliate',
                    value: generatedAmount,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0B1220),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Split automatico',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _BillingSplitTile(
                    icon: Icons.handshake_rounded,
                    title: 'Sender collegati',
                    value: '0,00 €',
                    accent: accent,
                  ),
                  const SizedBox(height: 8),
                  _BillingSplitTile(
                    icon: Icons.qr_code_2_rounded,
                    title: 'QR validati',
                    value: '0,00 €',
                    accent: accent,
                  ),
                  const SizedBox(height: 8),
                  _BillingSplitTile(
                    icon: Icons.verified_rounded,
                    title: 'Accordi attivi',
                    value: '0,00 €',
                    accent: accent,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _PressableScale(
              onTap: () {
                HapticFeedback.mediumImpact();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: const Color(0xFF0B1220),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    content: const Text(
                      'Pagamento mock completato.',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                );
              },
              child: Container(
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.28),
                      blurRadius: 22,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: const Text(
                  'Paga mock',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BillingSummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _BillingSummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 9),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FF),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF667085),
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _BillingSplitTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color accent;

  const _BillingSplitTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Icon(icon, color: accent, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfilePaymentImpactTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color textColor;
  final Color mutedColor;
  final bool isDark;

  const _ProfilePaymentImpactTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.textColor,
    required this.mutedColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 88,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.24 : 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: textColor,
              fontSize: 19,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: mutedColor,
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfilePaymentInfoButton extends StatelessWidget {
  final Color accent;
  final VoidCallback onTap;

  const _ProfilePaymentInfoButton({required this.accent, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.12),
          shape: BoxShape.circle,
          border: Border.all(color: accent.withValues(alpha: 0.18)),
        ),
        child: Icon(Icons.info_outline_rounded, color: accent, size: 19),
      ),
    );
  }
}

class _ProfilePaymentStatusPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color textColor;
  final Color mutedColor;
  final bool isDark;

  const _ProfilePaymentStatusPill({
    required this.label,
    required this.value,
    required this.color,
    required this.textColor,
    required this.mutedColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.28 : 0.16),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.sync_alt_rounded, color: color, size: 19),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: mutedColor,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor,
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfilePayButton extends StatelessWidget {
  final Color color;
  final VoidCallback onTap;

  const _ProfilePayButton({required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.24),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: const Center(
          child: Text(
            'Paga',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileNoDuePill extends StatelessWidget {
  final Color color;

  const _ProfileNoDuePill({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 13),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_rounded, color: color, size: 18),
          const SizedBox(width: 6),
          Text(
            'Zero da pagare',
            style: TextStyle(
              color: color,
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTrustChecklist extends StatelessWidget {
  final Color accent;

  const _ProfileTrustChecklist({required this.accent});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ProfileTrustItem(
          title: 'Identità aziendale',
          subtitle: 'Documento e dati fiscali pronti per verifica',
          active: true,
          accent: accent,
        ),
        const SizedBox(height: 9),
        _ProfileTrustItem(
          title: 'Pagamenti sicuri',
          subtitle: 'Wallet e payout predisposti',
          active: true,
          accent: accent,
        ),
        const SizedBox(height: 9),
        _ProfileTrustItem(
          title: 'Reputazione Affy',
          subtitle: 'Rating iniziale a 0 finché non arrivano eventi reali',
          active: false,
          accent: accent,
        ),
      ],
    );
  }
}

class _ProfileTrustItem extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool active;
  final Color accent;

  const _ProfileTrustItem({
    required this.title,
    required this.subtitle,
    required this.active,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F5FA),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: active
                  ? accent.withValues(alpha: 0.12)
                  : const Color(0xFFE4E7EC),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              active ? Icons.check_rounded : Icons.hourglass_top_rounded,
              color: active ? accent : const Color(0xFF98A2B3),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF667085),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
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

class _ProfileIdentitySheet extends StatefulWidget {
  final bool isSender;
  final ValueChanged<String> onMessage;

  const _ProfileIdentitySheet({
    required this.isSender,
    required this.onMessage,
  });

  @override
  State<_ProfileIdentitySheet> createState() => _ProfileIdentitySheetState();
}

class _ProfileIdentitySheetState extends State<_ProfileIdentitySheet> {
  int _section = 0;

  _AffyIdentity get identity => _mockMyIdentity;

  bool get isReceiverMode => !widget.isSender;

  Color get accent =>
      widget.isSender ? const Color(0xFF0875FF) : const Color(0xFFE8E5FF);

  Color get dark =>
      widget.isSender ? const Color(0xFF0B1220) : const Color(0xFF06110B);

  Color get soft =>
      widget.isSender ? const Color(0xFFF4F7FF) : const Color(0xFF16182A);

  Color get textColor =>
      widget.isSender ? const Color(0xFF101828) : Colors.white;

  Color get muted =>
      widget.isSender ? const Color(0xFF667085) : const Color(0xFFDDD9FF);

  void _openPromotionManager() {
    HapticFeedback.mediumImpact();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (context) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Padding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, _sheetBottomInset(context)),
            child: _PromotionManagerSheet(onMessage: widget.onMessage),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      decoration: BoxDecoration(
        color: widget.isSender
            ? Colors.white.withValues(alpha: 0.98)
            : const Color(0xFF080A15).withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(
          color: widget.isSender
              ? Colors.white.withValues(alpha: 0.86)
              : const Color(0xFF9188FF).withValues(alpha: 0.36),
        ),
        boxShadow: [
          BoxShadow(
            color: widget.isSender
                ? Colors.black.withValues(alpha: 0.18)
                : const Color(0xFF9188FF).withValues(alpha: 0.18),
            blurRadius: 34,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 46,
              height: 5,
              decoration: BoxDecoration(
                color: widget.isSender
                    ? const Color(0xFFD8DEE8)
                    : const Color(0xFF9188FF).withValues(alpha: 0.48),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                children: [
                  _ProfileHeader(identity: identity, isSender: widget.isSender),
                  const SizedBox(height: 16),
                  _AffyDigitalIdCard(
                    identity: identity,
                    isSender: widget.isSender,
                  ),
                  const SizedBox(height: 16),
                  _ProfileSectionTabs(
                    selected: _section,
                    isSender: widget.isSender,
                    onChanged: (index) {
                      HapticFeedback.selectionClick();
                      setState(() => _section = index);
                    },
                  ),
                  const SizedBox(height: 16),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: _buildSection(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection() {
    if (_section == 1) {
      return _ProfileEmployeesControlPanel(
        key: const ValueKey('profile-staff'),
        isSender: widget.isSender,
        onMessage: widget.onMessage,
      );
    }

    if (_section == 2) {
      return _ProfileTrustSection(
        key: const ValueKey('profile-trust'),
        identity: identity,
        isSender: widget.isSender,
      );
    }

    return _ProfileOverviewSection(
      key: const ValueKey('profile-overview'),
      identity: identity,
      isSender: widget.isSender,
      onOpenPromotions: _openPromotionManager,
      onMessage: widget.onMessage,
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final _AffyIdentity identity;
  final bool isSender;

  const _ProfileHeader({required this.identity, required this.isSender});

  @override
  Widget build(BuildContext context) {
    final textColor = isSender ? const Color(0xFF101828) : Colors.white;
    final muted = isSender ? const Color(0xFF667085) : const Color(0xFFDDD9FF);
    final accent = isSender ? const Color(0xFF0875FF) : const Color(0xFFE8E5FF);

    return Row(
      children: [
        Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              colors: isSender
                  ? const [Color(0xFFEAF3FF), Color(0xFFFFFFFF)]
                  : const [Color(0xFFE8E5FF), Color(0xFFB8B1FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: isSender
                  ? const Color(0xFFE2E8F0)
                  : const Color(0xFFD9FFC8),
            ),
          ),
          child: Center(
            child: Text(
              identity.initial,
              style: TextStyle(
                color: isSender
                    ? const Color(0xFF0875FF)
                    : const Color(0xFF080A15),
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: -1,
              ),
            ),
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _ProfileMicroLabel(text: 'AFFYLIATE DIGITAL ID'),
              const SizedBox(height: 5),
              Text(
                identity.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: textColor,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${identity.sector} · ${identity.city}, ${identity.country}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: isSender ? 0.12 : 1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            identity.verified ? Icons.verified_rounded : Icons.pending_rounded,
            color: isSender ? accent : const Color(0xFF080A15),
          ),
        ),
      ],
    );
  }
}

class _ProfileMicroLabel extends StatelessWidget {
  final String text;

  const _ProfileMicroLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: const Color(0xFF98A2B3).withValues(alpha: 0.95),
        fontSize: 10.5,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.4,
      ),
    );
  }
}

class _AffyDigitalIdCard extends StatelessWidget {
  final _AffyIdentity identity;
  final bool isSender;

  const _AffyDigitalIdCard({required this.identity, required this.isSender});

  @override
  Widget build(BuildContext context) {
    final accent = isSender ? const Color(0xFF0875FF) : const Color(0xFFE8E5FF);
    final dark = isSender ? const Color(0xFF0B1220) : const Color(0xFF06110B);
    final roleText = identity.isSender && identity.isReceiver
        ? 'Sender + Receiver'
        : identity.isSender
        ? 'Sender'
        : 'Receiver';

    return Container(
      height: 305,
      decoration: BoxDecoration(
        color: isSender ? const Color(0xFFF8FAFF) : const Color(0xFF16182A),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: accent.withValues(alpha: 0.42), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: isSender
                ? Colors.black.withValues(alpha: 0.10)
                : accent.withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, 13),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: Column(
              children: [
                Container(
                  height: 86,
                  width: double.infinity,
                  color: dark,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -30,
                        top: -46,
                        child: Container(
                          width: 150,
                          height: 150,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withValues(alpha: 0.14),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        top: 0,
                        child: _IdPill(
                          icon: Icons.badge_outlined,
                          label: identity.id,
                          dark: true,
                          isSender: isSender,
                        ),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            roleText,
                            style: TextStyle(
                              color: isSender
                                  ? Colors.white
                                  : const Color(0xFF080A15),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        bottom: 0,
                        right: 80,
                        child: Text(
                          identity.name.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSender
                                ? Colors.white
                                : const Color(0xFFE8E5FF),
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 3.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 36, 16, 14),
                    child: Column(
                      children: [
                        Text(
                          identity.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSender
                                ? const Color(0xFF101828)
                                : Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.8,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          identity.subSector,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSender
                                ? const Color(0xFF667085)
                                : const Color(0xFFDDD9FF),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _IdPill(
                                icon: Icons.category_rounded,
                                label: identity.sector,
                                dark: false,
                                isSender: isSender,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _IdPill(
                                icon: Icons.location_on_rounded,
                                label: '${identity.city}, ${identity.country}',
                                dark: false,
                                isSender: isSender,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _RoleChip(
                                label: 'Sender',
                                active: identity.isSender,
                                isSenderTheme: isSender,
                                icon: Icons.north_east_rounded,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _RoleChip(
                                label: 'Receiver',
                                active: identity.isReceiver,
                                isSenderTheme: isSender,
                                icon: Icons.south_east_rounded,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _MiniVerifiedChip(
                              verified: identity.verified,
                              isSender: isSender,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 16,
            top: 66,
            child: _IdentityLetterMark(identity: identity, isSender: isSender),
          ),
          Positioned(
            right: 16,
            top: 62,
            child: _RatingCoin(rating: identity.affyRating, isSender: isSender),
          ),
        ],
      ),
    );
  }
}

class _IdentityLetterMark extends StatelessWidget {
  final _AffyIdentity identity;
  final bool isSender;

  const _IdentityLetterMark({required this.identity, required this.isSender});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        color: isSender ? Colors.white : const Color(0xFFE8E5FF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSender ? const Color(0xFFE2E8F0) : const Color(0xFFD9FFC8),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: Text(
          identity.initial,
          style: TextStyle(
            color: isSender ? const Color(0xFF0875FF) : const Color(0xFF080A15),
            fontSize: 28,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _RatingCoin extends StatelessWidget {
  final double rating;
  final bool isSender;

  const _RatingCoin({required this.rating, required this.isSender});

  @override
  Widget build(BuildContext context) {
    final accent = isSender ? const Color(0xFF0875FF) : const Color(0xFFE8E5FF);

    return Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isSender ? Colors.white : const Color(0xFF102616),
        border: Border.all(color: accent.withValues(alpha: 0.75), width: 2),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'AFFY',
            style: TextStyle(
              color: accent,
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                rating.toStringAsFixed(0),
                style: TextStyle(
                  color: isSender ? const Color(0xFF101828) : Colors.white,
                  fontSize: 24,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
              if (rating == 50) ...[
                const SizedBox(width: 3),
                Padding(
                  padding: const EdgeInsets.only(bottom: 1),
                  child: _AffyNewPill(
                    color: isSender ? const Color(0xFF101828) : Colors.white,
                  ),
                ),
              ],
            ],
          ),
          Text(
            'RATING',
            style: TextStyle(
              color: accent,
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _IdPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool dark;
  final bool isSender;

  const _IdPill({
    required this.icon,
    required this.label,
    required this.dark,
    required this.isSender,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isSender ? const Color(0xFF0875FF) : const Color(0xFFE8E5FF);

    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        color: dark
            ? Colors.white.withValues(alpha: 0.10)
            : isSender
            ? Colors.white
            : const Color(0xFF102616),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: dark
              ? Colors.white.withValues(alpha: 0.16)
              : isSender
              ? const Color(0xFFE2E8F0)
              : accent.withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 14,
            color: dark
                ? Colors.white.withValues(alpha: 0.82)
                : isSender
                ? const Color(0xFF667085)
                : accent,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: dark
                    ? Colors.white.withValues(alpha: 0.88)
                    : isSender
                    ? const Color(0xFF334155)
                    : Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  final String label;
  final bool active;
  final bool isSenderTheme;
  final IconData icon;

  const _RoleChip({
    required this.label,
    required this.active,
    required this.isSenderTheme,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isSenderTheme
        ? const Color(0xFF0875FF)
        : const Color(0xFFE8E5FF);

    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: active
            ? accent.withValues(alpha: isSenderTheme ? 0.14 : 1)
            : isSenderTheme
            ? const Color(0xFFF1F5F9)
            : const Color(0xFF102616),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active
              ? accent.withValues(alpha: 0.55)
              : isSenderTheme
              ? const Color(0xFFE2E8F0)
              : Colors.white.withValues(alpha: 0.10),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: active
                ? isSenderTheme
                      ? accent
                      : const Color(0xFF080A15)
                : const Color(0xFF94A3B8),
            size: 15,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: active
                  ? isSenderTheme
                        ? accent
                        : const Color(0xFF080A15)
                  : const Color(0xFF94A3B8),
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniVerifiedChip extends StatelessWidget {
  final bool verified;
  final bool isSender;

  const _MiniVerifiedChip({required this.verified, required this.isSender});

  @override
  Widget build(BuildContext context) {
    final accent = isSender ? const Color(0xFF0875FF) : const Color(0xFFE8E5FF);

    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: verified
            ? accent.withValues(alpha: isSender ? 0.12 : 1)
            : const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: verified
              ? accent.withValues(alpha: 0.45)
              : const Color(0xFFFEC84B),
        ),
      ),
      child: Icon(
        verified ? Icons.verified_rounded : Icons.pending_rounded,
        color: verified
            ? isSender
                  ? accent
                  : const Color(0xFF080A15)
            : const Color(0xFFF79009),
        size: 22,
      ),
    );
  }
}

class _ProfileSectionTabs extends StatelessWidget {
  final int selected;
  final bool isSender;
  final ValueChanged<int> onChanged;

  const _ProfileSectionTabs({
    required this.selected,
    required this.isSender,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tabs = isSender
        ? ['Profilo', 'Dipendenti', 'Trust']
        : ['Profilo', 'Dipendenti', 'Trust'];

    return Container(
      height: 50,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: isSender ? const Color(0xFFF4F7FF) : const Color(0xFF16182A),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isSender
              ? const Color(0xFFE2E8F0)
              : const Color(0xFF9188FF).withValues(alpha: 0.20),
        ),
      ),
      child: Row(
        children: [
          for (int i = 0; i < tabs.length; i++)
            Expanded(
              child: _PressableScale(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected == i
                        ? isSender
                              ? const Color(0xFF101828)
                              : const Color(0xFFE8E5FF)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    tabs[i],
                    style: TextStyle(
                      color: selected == i
                          ? isSender
                                ? Colors.white
                                : const Color(0xFF080A15)
                          : isSender
                          ? const Color(0xFF667085)
                          : const Color(0xFFDDD9FF),
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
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

class _ProfileOverviewSection extends StatelessWidget {
  final _AffyIdentity identity;
  final bool isSender;
  final VoidCallback onOpenPromotions;
  final ValueChanged<String> onMessage;

  const _ProfileOverviewSection({
    super.key,
    required this.identity,
    required this.isSender,
    required this.onOpenPromotions,
    required this.onMessage,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isSender ? const Color(0xFF101828) : Colors.white;
    final muted = isSender ? const Color(0xFF667085) : const Color(0xFFDDD9FF);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ProfileInfoPanel(
          isSender: isSender,
          title: 'Descrizione pubblica',
          icon: Icons.description_rounded,
          child: Text(
            identity.description,
            style: TextStyle(
              color: muted,
              fontSize: 14,
              height: 1.35,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _ProfileGrid(identity: identity, isSender: isSender),
        const SizedBox(height: 12),
        _ProfileInfoPanel(
          isSender: isSender,
          title: 'Tag globali',
          icon: Icons.sell_rounded,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: identity.tags.map((tag) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSender
                      ? const Color(0xFFF8FAFF)
                      : const Color(0xFF102616),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isSender
                        ? const Color(0xFFE2E8F0)
                        : const Color(0xFF9188FF).withValues(alpha: 0.20),
                  ),
                ),
                child: Text(
                  tag,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        if (!isSender && identity.isReceiver) ...[
          _ReceiverPromoShortcut(onTap: onOpenPromotions),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            Expanded(
              child: _ProfileActionButton(
                isPrimary: false,
                isSender: isSender,
                label: 'Apri Affy',
                icon: Icons.handshake_rounded,
                onTap: () => onMessage(
                  'Affy mostrerà aziende compatibili e trattative attive.',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ProfileActionButton(
                isPrimary: true,
                isSender: isSender,
                label: 'Modifica profilo',
                icon: Icons.edit_rounded,
                onTap: () => onMessage('Editor profilo pronto.'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProfileTrustSection extends StatelessWidget {
  final _AffyIdentity identity;
  final bool isSender;

  const _ProfileTrustSection({
    super.key,
    required this.identity,
    required this.isSender,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ProfileInfoPanel(
          isSender: isSender,
          title: 'AffyRating',
          icon: Icons.shield_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    identity.affyRating.toStringAsFixed(0),
                    style: TextStyle(
                      color: isSender ? const Color(0xFF101828) : Colors.white,
                      fontSize: 38,
                      height: 1,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (identity.affyRating == 50) ...[
                    const SizedBox(width: 7),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: _AffyNewPill(
                        color: isSender
                            ? const Color(0xFF101828)
                            : Colors.white,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Il rating sintetizza affidabilità, conferme QR, puntualità nei pagamenti, risposta ai partner e qualità dei flussi generati.',
                style: TextStyle(
                  color: isSender
                      ? const Color(0xFF667085)
                      : const Color(0xFFDDD9FF),
                  fontSize: 13.5,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _TrustRow(
          isSender: isSender,
          icon: Icons.verified_user_rounded,
          title: 'Identità verificata',
          subtitle: 'Documenti e dati aziendali controllati.',
        ),
        const SizedBox(height: 10),
        _TrustRow(
          isSender: isSender,
          icon: Icons.qr_code_scanner_rounded,
          title: 'QR tracking attivo',
          subtitle: 'Le conversioni vengono validate con scansione.',
        ),
        const SizedBox(height: 10),
        _TrustRow(
          isSender: isSender,
          icon: Icons.payments_rounded,
          title: 'Pagamenti tracciati',
          subtitle: 'Commissioni e storico predisposti per Stripe.',
        ),
      ],
    );
  }
}

class _ProfileGrid extends StatelessWidget {
  final _AffyIdentity identity;
  final bool isSender;

  const _ProfileGrid({required this.identity, required this.isSender});

  @override
  Widget build(BuildContext context) {
    final items = [
      _ProfileGridItem('Settore', identity.sector, Icons.category_rounded),
      _ProfileGridItem(
        'Ruolo',
        identity.subSector,
        Icons.business_center_rounded,
      ),
      _ProfileGridItem(
        'Città',
        '${identity.city}, ${identity.country}',
        Icons.location_on_rounded,
      ),
      _ProfileGridItem('Risposta', identity.responseTime, Icons.bolt_rounded),
      _ProfileGridItem(
        'Affy attivi',
        identity.activeAffy,
        Icons.handshake_rounded,
      ),
      _ProfileGridItem(
        'Clienti mossi',
        identity.clientsMoved,
        Icons.groups_rounded,
      ),
      _ProfileGridItem(
        'Wallet',
        identity.walletValue,
        Icons.account_balance_wallet_rounded,
      ),
      _ProfileGridItem(
        'Status',
        identity.verified ? 'Verificato' : 'In verifica',
        Icons.verified_rounded,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 10) / 2;

        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: items.map((item) {
            return Container(
              width: width,
              constraints: const BoxConstraints(minHeight: 90),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: isSender
                    ? const Color(0xFFF8FAFF)
                    : const Color(0xFF102616),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: isSender
                      ? const Color(0xFFE2E8F0)
                      : const Color(0xFF9188FF).withValues(alpha: 0.20),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    item.icon,
                    color: isSender
                        ? const Color(0xFF667085)
                        : const Color(0xFFE8E5FF),
                    size: 20,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    item.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSender ? const Color(0xFF101828) : Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.label,
                    style: TextStyle(
                      color: isSender
                          ? const Color(0xFF98A2B3)
                          : const Color(0xFFDDD9FF),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _ProfileGridItem {
  final String label;
  final String value;
  final IconData icon;

  const _ProfileGridItem(this.label, this.value, this.icon);
}

class _ProfileInfoPanel extends StatelessWidget {
  final bool isSender;
  final String title;
  final IconData icon;
  final Widget child;

  const _ProfileInfoPanel({
    required this.isSender,
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: isSender ? const Color(0xFFF4F7FF) : const Color(0xFF16182A),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: isSender
              ? const Color(0xFFE2E8F0)
              : const Color(0xFF9188FF).withValues(alpha: 0.22),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: isSender
                    ? const Color(0xFF0875FF)
                    : const Color(0xFFE8E5FF),
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: isSender ? const Color(0xFF101828) : Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _ReceiverPromoShortcut extends StatelessWidget {
  final VoidCallback onTap;

  const _ReceiverPromoShortcut({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xFF16182A),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: const Color(0xFF9188FF).withValues(alpha: 0.30),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFE8E5FF),
                borderRadius: BorderRadius.circular(19),
              ),
              child: const Icon(
                Icons.local_offer_rounded,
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
                    'Gestisci offerte',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Crea offerte che i Sender potranno vedere e proporre ai clienti.',
                    style: TextStyle(
                      color: Color(0xFFDDD9FF),
                      fontSize: 12.5,
                      height: 1.25,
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

class _PromoPreviewCard extends StatelessWidget {
  final String title;
  final String reward;
  final String target;
  final String status;

  const _PromoPreviewCard({
    required this.title,
    required this.reward,
    required this.target,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final active = status == 'Attiva';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF16182A),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: active
              ? const Color(0xFF9188FF).withValues(alpha: 0.30)
              : Colors.white.withValues(alpha: 0.10),
        ),
      ),
      child: Row(
        children: [
          Icon(
            active ? Icons.campaign_rounded : Icons.edit_note_rounded,
            color: active ? const Color(0xFFE8E5FF) : Colors.white,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  reward,
                  style: const TextStyle(
                    color: Color(0xFFE8E5FF),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  target,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.58),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Text(
            status,
            style: TextStyle(
              color: active ? const Color(0xFFE8E5FF) : Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrustRow extends StatelessWidget {
  final bool isSender;
  final IconData icon;
  final String title;
  final String subtitle;

  const _TrustRow({
    required this.isSender,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isSender ? const Color(0xFFF4F7FF) : const Color(0xFF16182A),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isSender
              ? const Color(0xFFE2E8F0)
              : const Color(0xFF9188FF).withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: isSender ? const Color(0xFF0875FF) : const Color(0xFFE8E5FF),
            size: 26,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: isSender ? const Color(0xFF101828) : Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: isSender
                        ? const Color(0xFF667085)
                        : const Color(0xFFDDD9FF),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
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

class _ProfileActionButton extends StatelessWidget {
  final bool isPrimary;
  final bool isSender;
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _ProfileActionButton({
    required this.isPrimary,
    required this.isSender,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isSender ? const Color(0xFF0875FF) : const Color(0xFFE8E5FF);

    return _PressableScale(
      onTap: onTap,
      child: Container(
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isPrimary
              ? isSender
                    ? const Color(0xFF101828)
                    : const Color(0xFFE8E5FF)
              : isSender
              ? const Color(0xFFF4F7FF)
              : const Color(0xFF16182A),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isPrimary
                ? Colors.transparent
                : isSender
                ? const Color(0xFFE2E8F0)
                : const Color(0xFF9188FF).withValues(alpha: 0.22),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isPrimary
                  ? isSender
                        ? Colors.white
                        : const Color(0xFF080A15)
                  : accent,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: isPrimary
                    ? isSender
                          ? Colors.white
                          : const Color(0xFF080A15)
                    : isSender
                    ? const Color(0xFF101828)
                    : Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PromotionManagerSheet extends StatefulWidget {
  final ValueChanged<String> onMessage;

  const _PromotionManagerSheet({required this.onMessage});

  @override
  State<_PromotionManagerSheet> createState() => _PromotionManagerSheetState();
}

class _PromotionManagerSheetState extends State<_PromotionManagerSheet> {
  final TextEditingController _titleController = TextEditingController(
    text: 'Esperienza Etna Premium',
  );
  final TextEditingController _rewardController = TextEditingController(
    text: '15% per cliente confermato',
  );
  final TextEditingController _targetController = TextEditingController(
    text: 'Sender travel, hotel e transfer in Sicilia',
  );

  @override
  void dispose() {
    _titleController.dispose();
    _rewardController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  void _createPromotion() {
    HapticFeedback.heavyImpact();
    Navigator.of(context).pop();
    widget.onMessage(
      'Offerta mock creata: ${_titleController.text}. Sarà visibile ai Sender compatibili.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: const Color(0xFF080A15).withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(
          color: const Color(0xFF9188FF).withValues(alpha: 0.38),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF9188FF).withValues(alpha: 0.18),
            blurRadius: 34,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          shrinkWrap: true,
          children: [
            Center(
              child: Container(
                width: 46,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFF9188FF).withValues(alpha: 0.48),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8E5FF),
                    borderRadius: BorderRadius.circular(21),
                  ),
                  child: const Icon(
                    Icons.local_offer_rounded,
                    color: Color(0xFF080A15),
                    size: 31,
                  ),
                ),
                const SizedBox(width: 13),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Gestisci offerte',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.7,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Offerte visibili ai Sender compatibili.',
                        style: TextStyle(
                          color: Color(0xFFE8E5FF),
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _PromoPreviewCard(
              title: 'Tour Etna Sunset',
              reward: '15% sul valore cliente',
              target: 'Hotel, B&B, transfer',
              status: 'Attiva',
            ),
            const SizedBox(height: 10),
            _PromoPreviewCard(
              title: 'Pacchetto Lava Experience',
              reward: '€10 quota fissa',
              target: 'Sender locali',
              status: 'Bozza',
            ),
            const SizedBox(height: 18),
            const Text(
              'Crea nuova offerta',
              style: TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            _PromoTextField(
              controller: _titleController,
              label: 'Nome offerta',
              icon: Icons.sell_rounded,
            ),
            const SizedBox(height: 10),
            _PromoTextField(
              controller: _rewardController,
              label: 'Descrizione breve',
              icon: Icons.subject_rounded,
            ),
            const SizedBox(height: 10),
            _PromoTextField(
              controller: _targetController,
              label: 'Banner o asset',
              icon: Icons.image_rounded,
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF16182A),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: const Color(0xFF9188FF).withValues(alpha: 0.24),
                ),
              ),
              child: const Text(
                'Il Receiver crea un’offerta. Affy la mostra ai Sender più compatibili. Il Sender manda clienti. La conferma avviene quando il Receiver valida il flusso previsto.',
                style: TextStyle(
                  color: Color(0xFFDDD9FF),
                  fontSize: 13,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 14),
            _PressableScale(
              onTap: _createPromotion,
              child: Container(
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8E5FF),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Text(
                  'Crea offerta mock',
                  style: TextStyle(
                    color: Color(0xFF080A15),
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PromoTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;

  const _PromoTextField({
    required this.controller,
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      scrollPadding: const EdgeInsets.only(bottom: 180),
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          color: Color(0xFFE8E5FF),
          fontWeight: FontWeight.w800,
        ),
        prefixIcon: Icon(icon, color: const Color(0xFFE8E5FF)),
        filled: true,
        fillColor: const Color(0xFF16182A),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: BorderSide(
            color: const Color(0xFF9188FF).withValues(alpha: 0.24),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: BorderSide(
            color: const Color(0xFF9188FF).withValues(alpha: 0.24),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: const BorderSide(color: Color(0xFFE8E5FF), width: 1.4),
        ),
      ),
    );
  }
}
