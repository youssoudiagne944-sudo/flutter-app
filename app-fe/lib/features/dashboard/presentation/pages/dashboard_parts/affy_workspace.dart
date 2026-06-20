part of '../dashboard_page.dart';

enum _AffyNegotiationFilter { pending, closed }

class _AffyliateWorkspaceView extends StatefulWidget {
  final bool isSender;
  final ValueChanged<String> onMessage;

  const _AffyliateWorkspaceView({
    required this.isSender,
    required this.onMessage,
  });

  @override
  State<_AffyliateWorkspaceView> createState() =>
      _AffyliateWorkspaceViewState();
}

class _AffyliateWorkspaceViewState extends State<_AffyliateWorkspaceView> {
  late final PageController _badgeController;
  late final PageController _promoController;
  late final PageController _searchPagerController;
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  Timer? _hintTimer;
  int _selectedBadge = 0;
  int _selectedPromo = 0;
  _AffyNegotiationFilter _chatFilter = _AffyNegotiationFilter.pending;
  bool _showReceiverPromos = false;
  bool _showHint = true;
  bool _nearMeOnly = false;
  String? _sectorFilter;
  String _searchText = '';

  bool get isSender => widget.isSender;

  String get partnerRole => isSender ? 'Receiver' : 'Sender';

  Color get accent =>
      isSender ? const Color(0xFF2F73F6) : const Color(0xFF6257F6);

  List<_AffyCompanyProfile> get companies =>
      isSender ? _affyReceiverCompanies : _affySenderCompanies;

  List<_AffyCompanyProfile> get visibleChats {
    return companies
        .where(
          (company) => _chatFilter == _AffyNegotiationFilter.closed
              ? company.negotiationClosed
              : !company.negotiationClosed,
        )
        .toList(growable: false);
  }

  List<_AffyCompanyProfile> get searchableCompanies {
    return [_myAffyCompanyProfile(accent), ...companies];
  }

  List<String> get availableSectors {
    return searchableCompanies
        .map((company) => company.identity.sector)
        .toSet()
        .take(4)
        .toList(growable: false);
  }

  List<_AffyCompanyProfile> get searchResults {
    final query = _searchText.trim().toLowerCase();

    return searchableCompanies
        .where((company) {
          final identity = company.identity;
          final haystack = [
            identity.name,
            identity.sector,
            identity.subSector,
            identity.city,
            ...identity.tags,
            if (identity.id == _mockMyIdentity.id)
              'mia mia azienda mio profilo',
          ].join(' ').toLowerCase();

          final matchesText = query.isEmpty || haystack.contains(query);
          final matchesDistance =
              !_nearMeOnly || identity.city == _mockMyIdentity.city;
          final matchesSector =
              _sectorFilter == null || identity.sector == _sectorFilter;

          return matchesText && matchesDistance && matchesSector;
        })
        .toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    _badgeController = PageController(viewportFraction: 0.88);
    _promoController = PageController(viewportFraction: 0.88);
    _searchPagerController = PageController(viewportFraction: 0.88);
    _searchFocusNode = FocusNode()
      ..addListener(() {
        if (!_searchFocusNode.hasFocus &&
            _searchController.text.trim().isEmpty) {
          setState(() {});
        }
      });
    _searchController = TextEditingController()
      ..addListener(() => setState(() => _searchText = _searchController.text));
    Future<void>.delayed(const Duration(seconds: 5), () {
      if (mounted) setState(() => _showHint = false);
    });
    _hintTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (!mounted) return;
      setState(() => _showHint = true);
      Future<void>.delayed(const Duration(seconds: 5), () {
        if (mounted) setState(() => _showHint = false);
      });
    });
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _searchFocusNode.dispose();
    _searchController.dispose();
    _badgeController.dispose();
    _promoController.dispose();
    _searchPagerController.dispose();
    super.dispose();
  }

  void _toggleReceiverPromoDeck() {
    if (!isSender) return;

    HapticFeedback.mediumImpact();
    setState(() {
      _showReceiverPromos = !_showReceiverPromos;
      _showHint = true;
    });
  }

  void _openCompany(_AffyCompanyProfile company) {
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
            child: _AffyCompanyDetailsSheet(
              company: company,
              roleLabel: partnerRole,
              onStartCollaboration: () {
                Navigator.of(context).maybePop();
                widget.onMessage(
                  'Collaborazione avviata con ${company.identity.name}.',
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _openChat(_AffyCompanyProfile company) {
    HapticFeedback.selectionClick();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.38),
      builder: (context) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Padding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, _sheetBottomInset(context)),
            child: _AffyChatPreviewSheet(
              company: company,
              accent: accent,
              onOpenProfile: () {
                Navigator.of(context).maybePop();
                Future<void>.delayed(const Duration(milliseconds: 130), () {
                  if (mounted) _openCompany(company);
                });
              },
              onViewContract: () {
                _openContract(company);
              },
              onStartCollaboration: () {
                Navigator.of(context).maybePop();
                widget.onMessage(
                  'Richiesta inviata a ${company.identity.name}.',
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _openContract(_AffyCompanyProfile company) {
    HapticFeedback.selectionClick();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.34),
      builder: (context) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Padding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, _sheetBottomInset(context)),
            child: _AffyContractSheet(company: company, accent: accent),
          ),
        );
      },
    );
  }

  void _closeSearch() {
    HapticFeedback.selectionClick();
    _searchFocusNode.unfocus();
    _searchController.clear();
    setState(() {
      _nearMeOnly = false;
      _sectorFilter = null;
    });
  }

  void _openSearchOverlay() {
    HapticFeedback.selectionClick();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            void updateSearchFilter(VoidCallback change) {
              setState(change);
              setSheetState(() {});
            }

            return BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  12,
                  MediaQuery.of(context).padding.top + 12,
                  12,
                  _sheetBottomInset(context),
                ),
                child: _SwipeDownToDismiss(
                  child: Container(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.86,
                    ),
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.98),
                      borderRadius: BorderRadius.circular(34),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.74),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.24),
                          blurRadius: 34,
                          offset: const Offset(0, 18),
                        ),
                      ],
                    ),
                    child: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _searchController,
                      builder: (context, _, child) {
                        return _AffySearchPanel(
                          controller: _searchController,
                          pagerController: _searchPagerController,
                          results: searchResults,
                          sectors: availableSectors,
                          nearMeOnly: _nearMeOnly,
                          selectedSector: _sectorFilter,
                          accent: accent,
                          focusNode: _searchFocusNode,
                          onClose: () => Navigator.of(context).maybePop(),
                          onToggleNearMe: () => updateSearchFilter(
                            () => _nearMeOnly = !_nearMeOnly,
                          ),
                          onSelectSector: (sector) => updateSearchFilter(() {
                            _sectorFilter = sector.isEmpty
                                ? null
                                : _sectorFilter == sector
                                ? null
                                : sector;
                          }),
                          onOpenCompany: (company) {
                            Navigator.of(context).maybePop();
                            Future<void>.delayed(
                              const Duration(milliseconds: 120),
                              () {
                                if (mounted) _openCompany(company);
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      if (mounted) _closeSearch();
    });

    Future<void>.delayed(const Duration(milliseconds: 180), () {
      if (mounted) _searchFocusNode.requestFocus();
    });
  }

  void _openReceiverPromo(_ReceiverPromotionSignal signal) {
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
            child: _AffyReceiverPromoDetailsSheet(
              signal: signal,
              accent: accent,
              onStartCollaboration: () {
                Navigator.of(context).maybePop();
                widget.onMessage(
                  'Collaborazione avviata sulla promo ${signal.title}.',
                );
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> _copyInviteLink() async {
    HapticFeedback.mediumImpact();
    const inviteUrl = 'https://showcase-website-alpha.vercel.app/';
    await Clipboard.setData(const ClipboardData(text: inviteUrl));
    widget.onMessage('Link invito Affyliate copiato.');
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onDoubleTap: isSender ? _toggleReceiverPromoDeck : null,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(0, 104, 0, 0),
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: isSender && _showReceiverPromos
                ? ValueListenableBuilder<List<_ReceiverPromotionSignal>>(
                    key: const ValueKey('affy-receiver-promos'),
                    valueListenable: _receiverPromotionSignals,
                    builder: (context, signals, _) {
                      final deck = _affyReceiverPromoDeck(signals);
                      final selectedIndex = _selectedPromo
                          .clamp(0, deck.length - 1)
                          .toInt();
                      return _AffyReceiverPromotionCarousel(
                        controller: _promoController,
                        signals: deck,
                        selectedIndex: selectedIndex,
                        accent: accent,
                        onChanged: (index) =>
                            setState(() => _selectedPromo = index),
                        onOpenPromo: _openReceiverPromo,
                      );
                    },
                  )
                : _AffyBadgeDiscoveryCarousel(
                    key: const ValueKey('affy-company-badges'),
                    controller: _badgeController,
                    companies: companies,
                    selectedIndex: _selectedBadge,
                    roleLabel: partnerRole,
                    accent: accent,
                    onChanged: (index) =>
                        setState(() => _selectedBadge = index),
                    onOpenCompany: _openCompany,
                    onOpenSearch: _openSearchOverlay,
                    onInvite: _copyInviteLink,
                  ),
          ),
          _AffyGestureHint(
            visible: _showHint,
            isSender: isSender,
            showingPromos: _showReceiverPromos,
            accent: accent,
          ),
          _AffyChatInbox(
            companies: visibleChats,
            allCount: companies.length,
            pendingCount: companies
                .where((company) => !company.negotiationClosed)
                .length,
            closedCount: companies
                .where((company) => company.negotiationClosed)
                .length,
            filter: _chatFilter,
            isSender: isSender,
            accent: accent,
            onFilterChanged: (filter) {
              HapticFeedback.selectionClick();
              setState(() => _chatFilter = filter);
            },
            onOpenChat: _openChat,
          ),
        ],
      ),
    );
  }
}

List<_ReceiverPromotionSignal> _affyReceiverPromoDeck(
  List<_ReceiverPromotionSignal> signals,
) {
  if (signals.isNotEmpty) return signals;

  final createdAt = DateTime(2026, 6, 19, 12);

  return [
    _ReceiverPromotionSignal(
      id: 'affy-demo-promo-01',
      type: _ReceiverPromotionType.walkIn,
      title: 'Cena premium centro',
      description:
          'Walk-in pensato per hotel e concierge: il cliente arriva, consuma e il QR chiude il flusso.',
      bannerLabel: 'dinner-premium-cover.jpg',
      partnershipBasePercent: '10',
      reward: '10%',
      target: 'Turisti e business guest',
      minValue: '60',
      rules: 'Valida a pranzo e cena, escluso sabato dopo le 21.',
      bookingDays: const <String>[],
      bookingSlots: const <String>[],
      formQuestions: const <_ReceiverOfferQuestion>[],
      contactChannel: '',
      requiresConfirmation: false,
      status: 'published',
      createdAt: createdAt,
    ),
    _ReceiverPromotionSignal(
      id: 'affy-demo-promo-02',
      type: _ReceiverPromotionType.booking,
      title: 'Tour Etna con pickup',
      description:
          'Form booking con slot già pronti per organizzare gruppi piccoli e alto valore.',
      bannerLabel: 'etna-pickup-banner.jpg',
      partnershipBasePercent: '14',
      reward: '14%',
      target: 'Hotel, B&B, guest house',
      minValue: '120',
      rules: 'Conferma entro 2 ore dalla richiesta.',
      bookingDays: const ['Ven', 'Sab', 'Dom'],
      bookingSlots: const ['09:00 - 13:00', '15:00 - 19:00'],
      formQuestions: const [
        _ReceiverOfferQuestion(
          text: 'Che giorno preferisci prenotare?',
          answerMode: _ReceiverOfferAnswerMode.single,
        ),
        _ReceiverOfferQuestion(
          text: 'Quale fascia oraria preferisci?',
          answerMode: _ReceiverOfferAnswerMode.single,
        ),
        _ReceiverOfferQuestion(
          text: 'Quante persone partecipano?',
          answerMode: _ReceiverOfferAnswerMode.single,
        ),
      ],
      contactChannel: '',
      requiresConfirmation: true,
      status: 'published',
      createdAt: createdAt,
    ),
    _ReceiverPromotionSignal(
      id: 'affy-demo-promo-03',
      type: _ReceiverPromotionType.contactRequest,
      title: 'Pacchetto spa coppia',
      description:
          'Form contatto leggero per raccogliere esigenze e proporre upgrade personalizzati.',
      bannerLabel: 'spa-couple-banner.jpg',
      partnershipBasePercent: '12',
      reward: '12%',
      target: 'Partner wellness e hotel',
      minValue: '90',
      rules: 'Richiesta valida per appuntamenti entro 14 giorni.',
      bookingDays: const <String>[],
      bookingSlots: const <String>[],
      formQuestions: const [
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
      ],
      contactChannel: 'WhatsApp o chiamata',
      requiresConfirmation: true,
      status: 'published',
      createdAt: createdAt,
    ),
  ];
}

_AffyCompanyProfile _myAffyCompanyProfile(Color accent) {
  return _AffyCompanyProfile(
    identity: _mockMyIdentity,
    accent: accent,
    compatibility: 'Il tuo profilo',
    publicSignal: 'Scheda personale Affyliate',
    reward: 'Owner',
    lastMessage: 'Questo è il tuo hub aziendale.',
    time: 'Ora',
    unread: 0,
    negotiationClosed: false,
    availableInfo: const ['Badge pubblico', 'Hub', 'Offerte', 'Contratti'],
    messages: const [
      'Profilo aziendale pronto.',
      'Puoi usarlo come anteprima pubblica nelle ricerche Affy.',
    ],
  );
}

class _AffySearchPanel extends StatelessWidget {
  final TextEditingController controller;
  final PageController pagerController;
  final List<_AffyCompanyProfile> results;
  final List<String> sectors;
  final bool nearMeOnly;
  final String? selectedSector;
  final Color accent;
  final FocusNode focusNode;
  final VoidCallback onClose;
  final VoidCallback onToggleNearMe;
  final ValueChanged<String> onSelectSector;
  final ValueChanged<_AffyCompanyProfile> onOpenCompany;

  const _AffySearchPanel({
    required this.controller,
    required this.pagerController,
    required this.results,
    required this.sectors,
    required this.nearMeOnly,
    required this.selectedSector,
    required this.accent,
    required this.focusNode,
    required this.onClose,
    required this.onToggleNearMe,
    required this.onSelectSector,
    required this.onOpenCompany,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 2, 8, 0),
      child: Column(
        children: [
          _AffySearchField(
            controller: controller,
            accent: accent,
            focusNode: focusNode,
            onClose: onClose,
          ),
          const SizedBox(height: 10),
          _AffySearchFilterBar(
            sectors: sectors,
            nearMeOnly: nearMeOnly,
            selectedSector: selectedSector,
            accent: accent,
            onToggleNearMe: onToggleNearMe,
            onSelectSector: onSelectSector,
          ),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: _AffySearchResultsPager(
              key: ValueKey('affy-search-${controller.text}'),
              controller: pagerController,
              results: results,
              accent: accent,
              onOpenCompany: onOpenCompany,
            ),
          ),
        ],
      ),
    );
  }
}

class _AffySearchLaunchBar extends StatelessWidget {
  final Color accent;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;
  final String label;
  final bool showTrailing;

  const _AffySearchLaunchBar({
    required this.accent,
    required this.onTap,
    this.padding = const EdgeInsets.fromLTRB(22, 0, 22, 14),
    this.label = 'Cerca aziende compatibili',
    this.showTrailing = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: _PressableScale(
        onTap: onTap,
        child: Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.76)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 22,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded, color: accent, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (showTrailing) ...[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(Icons.tune_rounded, color: accent, size: 21),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AffyInviteButton extends StatelessWidget {
  final Color accent;
  final VoidCallback onTap;

  const _AffyInviteButton({required this.accent, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(
          color: const Color(0xFF0B1220).withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 22,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.person_add_alt_1_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 9),
            const Expanded(
              child: Text(
                'Invita',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Icon(
              Icons.copy_rounded,
              color: Colors.white.withValues(alpha: 0.72),
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

class _AffySearchFilterBar extends StatelessWidget {
  final List<String> sectors;
  final bool nearMeOnly;
  final String? selectedSector;
  final Color accent;
  final VoidCallback onToggleNearMe;
  final ValueChanged<String> onSelectSector;

  const _AffySearchFilterBar({
    required this.sectors,
    required this.nearMeOnly,
    required this.selectedSector,
    required this.accent,
    required this.onToggleNearMe,
    required this.onSelectSector,
  });

  @override
  Widget build(BuildContext context) {
    final sectorLabel = selectedSector == null
        ? 'Settore'
        : selectedSector!.split(' ').first;

    return Row(
      children: [
        _AffySearchFilterChip(
          label: 'Vicino',
          icon: Icons.near_me_rounded,
          active: nearMeOnly,
          accent: accent,
          onTap: onToggleNearMe,
        ),
        const SizedBox(width: 8),
        PopupMenuButton<String>(
          tooltip: 'Settore',
          onSelected: onSelectSector,
          itemBuilder: (context) => [
            const PopupMenuItem<String>(value: '', child: Text('Tutti')),
            for (final sector in sectors)
              PopupMenuItem<String>(value: sector, child: Text(sector)),
          ],
          child: _AffySearchFilterChipVisual(
            label: sectorLabel,
            icon: Icons.category_rounded,
            active: selectedSector != null,
            accent: accent,
          ),
        ),
        const Spacer(),
        Text(
          'Swipe',
          style: TextStyle(
            color: const Color(0xFF667085).withValues(alpha: 0.72),
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(width: 4),
        Icon(
          Icons.swap_vert_rounded,
          color: const Color(0xFF667085).withValues(alpha: 0.72),
          size: 18,
        ),
      ],
    );
  }
}

class _AffySearchFilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  const _AffySearchFilterChip({
    required this.label,
    required this.icon,
    required this.active,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: _AffySearchFilterChipVisual(
        label: label,
        icon: icon,
        active: active,
        accent: accent,
      ),
    );
  }
}

class _AffySearchFilterChipVisual extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final Color accent;

  const _AffySearchFilterChipVisual({
    required this.label,
    required this.icon,
    required this.active,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: active ? accent : const Color(0xFFF4F7FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: active ? accent : const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: active ? Colors.white : accent, size: 17),
          const SizedBox(width: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: active ? Colors.white : const Color(0xFF111827),
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _AffySearchField extends StatelessWidget {
  final TextEditingController controller;
  final Color accent;
  final FocusNode focusNode;
  final VoidCallback onClose;

  const _AffySearchField({
    required this.controller,
    required this.accent,
    required this.focusNode,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      padding: const EdgeInsets.fromLTRB(14, 4, 7, 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.76)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: accent, size: 24),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              onSubmitted: (_) {},
              scrollPadding: const EdgeInsets.only(bottom: 180),
              decoration: const InputDecoration(
                hintText: 'Cerca aziende, settori, città...',
                border: InputBorder.none,
                isDense: true,
              ),
              style: const TextStyle(
                color: Color(0xFF111827),
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 6),
          _PressableScale(
            onTap: onClose,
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
                size: 23,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AffySearchResultsPager extends StatelessWidget {
  final PageController controller;
  final List<_AffyCompanyProfile> results;
  final Color accent;
  final ValueChanged<_AffyCompanyProfile> onOpenCompany;

  const _AffySearchResultsPager({
    super.key,
    required this.controller,
    required this.results,
    required this.accent,
    required this.onOpenCompany,
  });

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final visibleHeight = media.size.height - media.viewInsets.bottom;
    final keyboardOpen = media.viewInsets.bottom > 0;
    final pagerHeight = (visibleHeight * (keyboardOpen ? 0.58 : 0.56))
        .clamp(keyboardOpen ? 330.0 : 430.0, keyboardOpen ? 460.0 : 610.0)
        .toDouble();

    if (results.isEmpty) {
      return Container(
        margin: const EdgeInsets.only(top: 10),
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(26),
        ),
        child: const Text(
          'Nessuna azienda trovata. Prova con settore, città o “mia”.',
          style: TextStyle(
            color: Color(0xFF667085),
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    }

    return SizedBox(
      height: pagerHeight,
      child: PageView.builder(
        controller: controller,
        scrollDirection: Axis.vertical,
        physics: const BouncingScrollPhysics(),
        itemCount: results.length,
        itemBuilder: (context, index) {
          final company = results[index];

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
            child: _AffySearchResultCard(
              company: company,
              onTap: () => onOpenCompany(company),
            ),
          );
        },
      ),
    );
  }
}

class _AffySearchResultCard extends StatelessWidget {
  final _AffyCompanyProfile company;
  final VoidCallback onTap;

  const _AffySearchResultCard({required this.company, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final identity = company.identity;
    final isMine = identity.id == _mockMyIdentity.id;

    return _PressableScale(
      onTap: onTap,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: _IconicAffyBadge(
            identity: identity,
            isSender: identity.isSender,
            displayName: identity.name,
            sector: identity.sector,
            city: identity.city,
            roleLabel: isMine ? 'Owner' : 'Partner',
            accentOverride: company.accent,
            onTap: onTap,
          ),
        ),
      ),
    );
  }
}

class _AffyGestureHint extends StatelessWidget {
  final bool visible;
  final bool isSender;
  final bool showingPromos;
  final Color accent;

  const _AffyGestureHint({
    required this.visible,
    required this.isSender,
    required this.showingPromos,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final text = isSender
        ? showingPromos
              ? 'Doppio tap per tornare alle aziende.'
              : 'Doppio tap per vedere le promo dei Receiver.'
        : 'Apri un badge per iniziare una collaborazione.';

    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 260),
      child: IgnorePointer(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.touch_app_rounded, color: Colors.white, size: 17),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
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

class _AffyReceiverPromotionCarousel extends StatelessWidget {
  final PageController controller;
  final List<_ReceiverPromotionSignal> signals;
  final int selectedIndex;
  final Color accent;
  final ValueChanged<int> onChanged;
  final ValueChanged<_ReceiverPromotionSignal> onOpenPromo;

  const _AffyReceiverPromotionCarousel({
    required this.controller,
    required this.signals,
    required this.selectedIndex,
    required this.accent,
    required this.onChanged,
    required this.onOpenPromo,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 354,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Promo Receiver',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 31,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.30),
                    ),
                  ),
                  child: const Text(
                    'double tap',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: PageView.builder(
              controller: controller,
              clipBehavior: Clip.none,
              physics: const BouncingScrollPhysics(),
              itemCount: signals.length,
              onPageChanged: onChanged,
              itemBuilder: (context, index) {
                final signal = signals[index];
                final selected = index == selectedIndex;

                return AnimatedScale(
                  scale: selected ? 1 : 0.94,
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: selected ? 1 : 0.72,
                    duration: const Duration(milliseconds: 260),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: _AffyReceiverPromoCard(
                        signal: signal,
                        accent: accent,
                        onTap: () => onOpenPromo(signal),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < signals.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  width: i == selectedIndex ? 24 : 7,
                  height: 7,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(
                      alpha: i == selectedIndex ? 0.92 : 0.32,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AffyReceiverPromoCard extends StatelessWidget {
  final _ReceiverPromotionSignal signal;
  final Color accent;
  final VoidCallback onTap;

  const _AffyReceiverPromoCard({
    required this.signal,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isWalkIn = signal.type.kindCode == 'walk_in';
    final baseProposal = signal.partnershipBasePercent.trim().isEmpty
        ? 'Da proporre'
        : '${signal.partnershipBasePercent.trim()}%';

    return _PressableScale(
      onTap: onTap,
      child: Container(
        height: 286,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [const Color(0xFF071B45), accent.withValues(alpha: 0.92)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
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
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Text(
                    isWalkIn ? 'WALK-IN' : 'FORM · ${signal.type.label}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const Spacer(),
                Icon(signal.type.icon, color: Colors.white, size: 30),
              ],
            ),
            const Spacer(),
            Text(
              signal.bannerLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.66),
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              signal.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 29,
                height: 0.98,
                fontWeight: FontWeight.w900,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              signal.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.74),
                fontSize: 13,
                height: 1.18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _AffyPromoBadgeMetric(
                  label: 'Base proposta',
                  value: baseProposal,
                ),
                const SizedBox(width: 8),
                _AffyPromoBadgeMetric(
                  label: 'Conferma',
                  value: signal.requiresConfirmation ? 'Sì' : 'No',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AffyPromoBadgeMetric extends StatelessWidget {
  final String label;
  final String value;

  const _AffyPromoBadgeMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.13)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.62),
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AffyReceiverPromoDetailsSheet extends StatelessWidget {
  final _ReceiverPromotionSignal signal;
  final Color accent;
  final VoidCallback onStartCollaboration;

  const _AffyReceiverPromoDetailsSheet({
    required this.signal,
    required this.accent,
    required this.onStartCollaboration,
  });

  @override
  Widget build(BuildContext context) {
    return _SwipeDownToDismiss(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.98),
          borderRadius: BorderRadius.circular(36),
          border: Border.all(color: Colors.white.withValues(alpha: 0.86)),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.22),
              blurRadius: 38,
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
                _AffyReceiverPromoCard(
                  signal: signal,
                  accent: accent,
                  onTap: () {},
                ),
                const SizedBox(height: 16),
                _AffyCompanyInfoBlock(
                  icon: signal.type.icon,
                  title: signal.type.kindCode == 'walk_in'
                      ? 'Flusso walk-in'
                      : 'Form ${signal.type.label}',
                  body: signal.description,
                  accent: accent,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _AffyInfoTile(
                        icon: Icons.handshake_rounded,
                        label: 'Base trattativa',
                        value: signal.partnershipBasePercent.trim().isEmpty
                            ? 'Da proporre'
                            : '${signal.partnershipBasePercent.trim()}% proposta',
                        accent: accent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _AffyInfoTile(
                        icon: Icons.fact_check_rounded,
                        label: 'Conferma',
                        value: signal.requiresConfirmation
                            ? 'Receiver'
                            : 'Automatica',
                        accent: accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _PressableScale(
                  onTap: onStartCollaboration,
                  child: Container(
                    width: double.infinity,
                    height: 62,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.34),
                          blurRadius: 22,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: const Text(
                      'Inizia collaborazione',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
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

class _AffyCompanyInfoBlock extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final Color accent;

  const _AffyCompanyInfoBlock({
    required this.icon,
    required this.title,
    required this.body,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 24),
          const SizedBox(width: 11),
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
                const SizedBox(height: 5),
                Text(
                  body,
                  style: const TextStyle(
                    color: Color(0xFF667085),
                    fontSize: 13,
                    height: 1.22,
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

class _AffyCompanyProfile {
  final _AffyIdentity identity;
  final Color accent;
  final String compatibility;
  final String publicSignal;
  final String reward;
  final String lastMessage;
  final String time;
  final int unread;
  final bool negotiationClosed;
  final List<String> availableInfo;
  final List<String> messages;

  const _AffyCompanyProfile({
    required this.identity,
    required this.accent,
    required this.compatibility,
    required this.publicSignal,
    required this.reward,
    required this.lastMessage,
    required this.time,
    required this.unread,
    required this.negotiationClosed,
    required this.availableInfo,
    required this.messages,
  });
}

class _AffyBadgeDiscoveryCarousel extends StatelessWidget {
  final PageController controller;
  final List<_AffyCompanyProfile> companies;
  final int selectedIndex;
  final String roleLabel;
  final Color accent;
  final ValueChanged<int> onChanged;
  final ValueChanged<_AffyCompanyProfile> onOpenCompany;
  final VoidCallback onOpenSearch;
  final VoidCallback onInvite;

  const _AffyBadgeDiscoveryCarousel({
    super.key,
    required this.controller,
    required this.companies,
    required this.selectedIndex,
    required this.roleLabel,
    required this.accent,
    required this.onChanged,
    required this.onOpenCompany,
    required this.onOpenSearch,
    required this.onInvite,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 354,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Row(
              children: [
                Expanded(
                  child: _AffySearchLaunchBar(
                    accent: accent,
                    onTap: onOpenSearch,
                    padding: EdgeInsets.zero,
                    label: 'Cerca',
                    showTrailing: false,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _AffyInviteButton(accent: accent, onTap: onInvite),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: PageView.builder(
              controller: controller,
              clipBehavior: Clip.none,
              physics: const BouncingScrollPhysics(),
              itemCount: companies.length,
              onPageChanged: onChanged,
              itemBuilder: (context, index) {
                final company = companies[index];
                final selected = index == selectedIndex;

                return AnimatedScale(
                  scale: selected ? 1 : 0.94,
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: selected ? 1 : 0.72,
                    duration: const Duration(milliseconds: 260),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: _IconicAffyBadge(
                        identity: company.identity,
                        isSender: roleLabel == 'Sender',
                        displayName: company.identity.name,
                        sector: company.identity.sector,
                        city: company.identity.city,
                        roleLabel: roleLabel,
                        accentOverride: company.accent,
                        onTap: () => onOpenCompany(company),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < companies.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  width: i == selectedIndex ? 24 : 7,
                  height: 7,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(
                      alpha: i == selectedIndex ? 0.92 : 0.32,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AffyCompanyDetailsSheet extends StatelessWidget {
  final _AffyCompanyProfile company;
  final String roleLabel;
  final VoidCallback onStartCollaboration;

  const _AffyCompanyDetailsSheet({
    required this.company,
    required this.roleLabel,
    required this.onStartCollaboration,
  });

  @override
  Widget build(BuildContext context) {
    return _SwipeDownToDismiss(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.98),
          borderRadius: BorderRadius.circular(36),
          border: Border.all(color: Colors.white.withValues(alpha: 0.86)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 38,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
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
                const SizedBox(height: 14),
                _IconicAffyBadge(
                  identity: company.identity,
                  isSender: roleLabel == 'Sender',
                  displayName: company.identity.name,
                  sector: company.identity.sector,
                  city: company.identity.city,
                  roleLabel: roleLabel,
                  accentOverride: company.accent,
                  onTap: () {},
                ),
                const SizedBox(height: 14),
                _AffyCompanyInfoPanel(company: company),
                const SizedBox(height: 16),
                _PressableScale(
                  onTap: onStartCollaboration,
                  child: Container(
                    width: double.infinity,
                    height: 62,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: company.accent,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: company.accent.withValues(alpha: 0.34),
                          blurRadius: 22,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: const Text(
                      'Inizia collaborazione',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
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

class _AffyCompanyInfoPanel extends StatelessWidget {
  final _AffyCompanyProfile company;

  const _AffyCompanyInfoPanel({required this.company});

  @override
  Widget build(BuildContext context) {
    final identity = company.identity;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FF),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            identity.description,
            style: const TextStyle(
              color: Color(0xFF475467),
              fontSize: 14.5,
              height: 1.24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _AffyInfoTile(
                  icon: Icons.auto_awesome_rounded,
                  label: 'Compatibilità',
                  value: company.compatibility,
                  accent: company.accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AffyInfoTile(
                  icon: Icons.payments_rounded,
                  label: 'Reward',
                  value: company.reward,
                  accent: company.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _AffyInfoTile(
                  icon: Icons.verified_rounded,
                  label: 'AffyRating',
                  value: '${identity.affyRating.toStringAsFixed(0)} new',
                  accent: company.accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AffyInfoTile(
                  icon: Icons.schedule_rounded,
                  label: 'Risposta',
                  value: identity.responseTime,
                  accent: company.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Info disponibili',
            style: TextStyle(
              color: Color(0xFF111827),
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in company.availableInfo)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Text(
                    item,
                    style: const TextStyle(
                      color: Color(0xFF344054),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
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

class _AffyInfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  const _AffyInfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 92),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 22),
          const Spacer(),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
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

class _AffyChatInbox extends StatelessWidget {
  final List<_AffyCompanyProfile> companies;
  final int allCount;
  final int pendingCount;
  final int closedCount;
  final _AffyNegotiationFilter filter;
  final bool isSender;
  final Color accent;
  final ValueChanged<_AffyNegotiationFilter> onFilterChanged;
  final ValueChanged<_AffyCompanyProfile> onOpenChat;

  const _AffyChatInbox({
    required this.companies,
    required this.allCount,
    required this.pendingCount,
    required this.closedCount,
    required this.filter,
    required this.isSender,
    required this.accent,
    required this.onFilterChanged,
    required this.onOpenChat,
  });

  @override
  Widget build(BuildContext context) {
    final safeBottom = MediaQuery.of(context).padding.bottom;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(22, 20, 22, 142 + safeBottom),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.98),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(38)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(Icons.chat_bubble_rounded, color: accent),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Trattative',
                      style: TextStyle(
                        color: Color(0xFF111827),
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.6,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Chat operative con aziende compatibili.',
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
          Row(
            children: [
              Expanded(
                child: _AffyNegotiationFilterPill(
                  label: 'In attesa',
                  count: pendingCount,
                  active: filter == _AffyNegotiationFilter.pending,
                  accent: accent,
                  onTap: () => onFilterChanged(_AffyNegotiationFilter.pending),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AffyNegotiationFilterPill(
                  label: 'Concluse',
                  count: closedCount,
                  active: filter == _AffyNegotiationFilter.closed,
                  accent: accent,
                  onTap: () => onFilterChanged(_AffyNegotiationFilter.closed),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (companies.isEmpty)
            _AffyEmptyNegotiationState(
              filter: filter,
              total: allCount,
              accent: accent,
            )
          else
            for (int i = 0; i < companies.length; i++) ...[
              _AffyChatTile(
                company: companies[i],
                accent: accent,
                onTap: () => onOpenChat(companies[i]),
              ),
              if (i != companies.length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _AffyNegotiationFilterPill extends StatelessWidget {
  final String label;
  final int count;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  const _AffyNegotiationFilterPill({
    required this.label,
    required this.count,
    required this.active,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(
          color: active ? accent : const Color(0xFFF3F5FA),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: active ? accent : const Color(0xFFE2E8F0)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : const Color(0xFF667085),
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 7),
            Container(
              constraints: const BoxConstraints(minWidth: 24),
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active
                    ? Colors.white.withValues(alpha: 0.20)
                    : Colors.white,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  color: active ? Colors.white : accent,
                  fontSize: 11,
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

class _AffyEmptyNegotiationState extends StatelessWidget {
  final _AffyNegotiationFilter filter;
  final int total;
  final Color accent;

  const _AffyEmptyNegotiationState({
    required this.filter,
    required this.total,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final isClosed = filter == _AffyNegotiationFilter.closed;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FE),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Icon(
            isClosed ? Icons.verified_rounded : Icons.hourglass_top_rounded,
            color: accent,
            size: 32,
          ),
          const SizedBox(height: 9),
          Text(
            isClosed ? 'Nessuna trattativa conclusa' : 'Nessuna attesa',
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Hai $total aziende nel discovery. Le conversazioni cambieranno stato da qui.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF667085),
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _AffyChatTile extends StatelessWidget {
  final _AffyCompanyProfile company;
  final Color accent;
  final VoidCallback onTap;

  const _AffyChatTile({
    required this.company,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final identity = company.identity;

    return _PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F9FE),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: company.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(19),
              ),
              child: Center(
                child: Text(
                  identity.initial,
                  style: TextStyle(
                    color: company.accent,
                    fontSize: 22,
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          identity.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF111827),
                            fontSize: 15.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      Text(
                        company.time,
                        style: const TextStyle(
                          color: Color(0xFF98A2B3),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          company.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF667085),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (company.unread > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          constraints: const BoxConstraints(minWidth: 24),
                          height: 24,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 7),
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${company.unread}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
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

class _AffyContractShortcut extends StatelessWidget {
  final Color accent;
  final VoidCallback onTap;

  const _AffyContractShortcut({required this.accent, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: accent.withValues(alpha: 0.18)),
        ),
        child: Row(
          children: [
            Icon(Icons.description_rounded, color: accent, size: 22),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Vedi contratto stipulato',
                style: TextStyle(
                  color: Color(0xFF111827),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Icon(Icons.arrow_forward_rounded, color: accent, size: 22),
          ],
        ),
      ),
    );
  }
}

class _AffyContractSheet extends StatelessWidget {
  final _AffyCompanyProfile company;
  final Color accent;

  const _AffyContractSheet({required this.company, required this.accent});

  @override
  Widget build(BuildContext context) {
    return _SwipeDownToDismiss(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.98),
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: Colors.white.withValues(alpha: 0.84)),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.22),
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
              Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Icon(Icons.description_rounded, color: accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Contratto stipulato',
                          style: TextStyle(
                            color: Color(0xFF111827),
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Accordo con ${company.identity.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF667085),
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _AffyContractRow(label: 'Stato', value: 'Attivo'),
              _AffyContractRow(label: 'Affiliazione', value: company.reward),
              _AffyContractRow(label: 'Validazione', value: 'QR / Hub'),
              _AffyContractRow(label: 'Rinnovo', value: 'Mensile'),
              const SizedBox(height: 14),
              _PressableScale(
                onTap: () => Navigator.of(context).maybePop(),
                child: Container(
                  width: double.infinity,
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Chiudi',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AffyContractRow extends StatelessWidget {
  final String label;
  final String value;

  const _AffyContractRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FF),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF667085),
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _AffyChatPreviewSheet extends StatefulWidget {
  final _AffyCompanyProfile company;
  final Color accent;
  final VoidCallback onOpenProfile;
  final VoidCallback onViewContract;
  final VoidCallback onStartCollaboration;

  const _AffyChatPreviewSheet({
    required this.company,
    required this.accent,
    required this.onOpenProfile,
    required this.onViewContract,
    required this.onStartCollaboration,
  });

  @override
  State<_AffyChatPreviewSheet> createState() => _AffyChatPreviewSheetState();
}

class _AffyChatPreviewSheetState extends State<_AffyChatPreviewSheet> {
  late final TextEditingController _controller;
  late final List<String> _messages;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _messages = List<String>.of(widget.company.messages);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    HapticFeedback.selectionClick();
    setState(() {
      _messages.add(text);
      _messages.add(
        widget.company.negotiationClosed
            ? 'Perfetto, archivio aggiornato. La collaborazione resta conclusa e consultabile.'
            : 'Ricevuto. Aggiorno la trattativa e preparo il prossimo passo operativo.',
      );
      _controller.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return _SwipeDownToDismiss(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.98),
          borderRadius: BorderRadius.circular(36),
          border: Border.all(color: Colors.white.withValues(alpha: 0.86)),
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
              Row(
                children: [
                  Container(
                    width: 48,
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
              const SizedBox(height: 12),
              _PressableScale(
                onTap: widget.onOpenProfile,
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: widget.company.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Center(
                        child: Text(
                          widget.company.identity.initial,
                          style: TextStyle(
                            color: widget.company.accent,
                            fontSize: 24,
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
                            widget.company.identity.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF111827),
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            widget.company.publicSignal,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF667085),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF98A2B3),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _AffyContractShortcut(
                accent: widget.accent,
                onTap: widget.onViewContract,
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _AffyNegotiationStatusBanner(
                      closed: widget.company.negotiationClosed,
                      accent: widget.accent,
                    ),
                    const SizedBox(height: 10),
                    for (int i = 0; i < _messages.length; i++)
                      _AffyMockBubble(
                        text: _messages[i],
                        fromMe: i.isOdd,
                        accent: widget.accent,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _AffyChatComposer(
                controller: _controller,
                accent: widget.accent,
                onSend: _send,
              ),
              const SizedBox(height: 10),
              _PressableScale(
                onTap: widget.onStartCollaboration,
                child: Container(
                  width: double.infinity,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: widget.accent,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Text(
                    'Inizia collaborazione',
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
      ),
    );
  }
}

class _AffyNegotiationStatusBanner extends StatelessWidget {
  final bool closed;
  final Color accent;

  const _AffyNegotiationStatusBanner({
    required this.closed,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: closed
            ? const Color(0xFFEAFBF2)
            : accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: closed
              ? const Color(0xFFB7E4C7)
              : accent.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        children: [
          Icon(
            closed ? Icons.verified_rounded : Icons.handshake_rounded,
            color: closed ? const Color(0xFF17B26A) : accent,
            size: 21,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              closed
                  ? 'Trattativa conclusa: accordo consultabile.'
                  : 'Trattativa in corso: definisci reward, regole e prossima azione.',
              style: const TextStyle(
                color: Color(0xFF344054),
                fontSize: 12.5,
                height: 1.2,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AffyChatComposer extends StatelessWidget {
  final TextEditingController controller;
  final Color accent;
  final VoidCallback onSend;

  const _AffyChatComposer({
    required this.controller,
    required this.accent,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 7, 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F5FA),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 3,
              scrollPadding: const EdgeInsets.only(bottom: 180),
              decoration: const InputDecoration(
                hintText: 'Scrivi nella trattativa...',
                border: InputBorder.none,
                isDense: true,
              ),
              style: const TextStyle(
                color: Color(0xFF111827),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 8),
          _PressableScale(
            onTap: onSend,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
              child: const Icon(
                Icons.arrow_upward_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AffyMockBubble extends StatelessWidget {
  final String text;
  final bool fromMe;
  final Color accent;

  const _AffyMockBubble({
    required this.text,
    required this.fromMe,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: fromMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: fromMe ? accent : const Color(0xFFF2F4F7),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(fromMe ? 18 : 6),
            bottomRight: Radius.circular(fromMe ? 6 : 18),
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: fromMe ? Colors.white : const Color(0xFF344054),
            fontSize: 13.5,
            height: 1.22,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

const List<_AffyCompanyProfile> _affyReceiverCompanies = [
  _AffyCompanyProfile(
    identity: _AffyIdentity(
      id: 'AFFY-RCV-HTL-0201',
      name: 'Catania City Hotel',
      legalType: 'Hospitality Company',
      sector: 'Hospitality',
      subSector: 'Boutique Hotel',
      city: 'Catania',
      country: 'Italy',
      description:
          'Hotel urbano con clientela internazionale, reception attiva e alto bisogno di esperienze locali tracciabili.',
      affyRating: 50,
      verified: true,
      isSender: false,
      isReceiver: true,
      responseTime: '< 20m',
      activeAffy: '0',
      clientsMoved: '0',
      walletValue: '€0,00',
      tags: ['Hotel', 'Tour', 'Reception', 'Centro', 'Premium'],
    ),
    accent: Color(0xFF2F73F6),
    compatibility: '94%',
    publicSignal: 'Cerca esperienze premium per ospiti in arrivo.',
    reward: '12%',
    lastMessage: 'Possiamo partire da tour Etna e transfer aeroporto.',
    time: '09:42',
    unread: 2,
    negotiationClosed: false,
    availableInfo: ['Zona servita', 'Commissione', 'Orari', 'Target clienti'],
    messages: [
      'Ciao, stiamo selezionando esperienze affidabili per i nostri ospiti.',
      'Perfetto, posso mandarvi una proposta con QR dedicato e payout chiaro.',
      'Ci interessa partire con Etna, food tour e transfer.',
    ],
  ),
  _AffyCompanyProfile(
    identity: _AffyIdentity(
      id: 'AFFY-RCV-FIT-0198',
      name: 'Studio Heka Wellness',
      legalType: 'Wellness Studio',
      sector: 'Wellness & Beauty',
      subSector: 'Premium Studio',
      city: 'Catania',
      country: 'Italy',
      description:
          'Studio wellness con clienti ricorrenti, pacchetti regalo e disponibilità a collaborazioni locali ad alto valore.',
      affyRating: 50,
      verified: true,
      isSender: false,
      isReceiver: true,
      responseTime: '< 1h',
      activeAffy: '0',
      clientsMoved: '0',
      walletValue: '€0,00',
      tags: ['Wellness', 'Gift', 'Premium', 'Local', 'Beauty'],
    ),
    accent: Color(0xFF6257F6),
    compatibility: '88%',
    publicSignal: 'Vuole clienti già qualificati per pacchetti premium.',
    reward: '10%',
    lastMessage: 'Apriamo volentieri una promo per coppie e gift card.',
    time: '10:18',
    unread: 1,
    negotiationClosed: false,
    availableInfo: ['Listino', 'Slot liberi', 'Promo', 'Policy cancellazione'],
    messages: [
      'Abbiamo slot serali e weekend da riempire con clienti selezionati.',
      'Vi porto pubblico premium, tracciato con QR e conferma rapida.',
      'Perfetto, iniziamo con una promo coppia su sabato e domenica.',
    ],
  ),
  _AffyCompanyProfile(
    identity: _AffyIdentity(
      id: 'AFFY-RCV-BKE-0189',
      name: 'Etna Bike Tour',
      legalType: 'Experience Company',
      sector: 'Outdoor Experiences',
      subSector: 'Bike Tour',
      city: 'Nicolosi',
      country: 'Italy',
      description:
          'Tour operator outdoor con escursioni giornaliere, guide certificate e disponibilità a campagne stagionali.',
      affyRating: 50,
      verified: true,
      isSender: false,
      isReceiver: true,
      responseTime: '< 45m',
      activeAffy: '0',
      clientsMoved: '0',
      walletValue: '€0,00',
      tags: ['Bike', 'Etna', 'Outdoor', 'Guide', 'Adventure'],
    ),
    accent: Color(0xFF0EA5E9),
    compatibility: '91%',
    publicSignal: 'Ha tour giornalieri e cerca canali affidabili.',
    reward: '14%',
    lastMessage: 'Mandaci clienti outdoor, noi validiamo tutto da QR.',
    time: '11:07',
    unread: 0,
    negotiationClosed: true,
    availableInfo: ['Calendario', 'Capienza', 'Reward', 'Lingue guida'],
    messages: [
      'Abbiamo disponibilità quasi ogni mattina per gruppi piccoli.',
      'Ottimo, posso inviare clienti con preferenza outdoor e lingua.',
      'Se il QR valida il partecipante, la collaborazione è perfetta.',
    ],
  ),
  _AffyCompanyProfile(
    identity: _AffyIdentity(
      id: 'AFFY-RCV-FOD-0177',
      name: 'Osteria Vulcano',
      legalType: 'Food Company',
      sector: 'Food & Dining',
      subSector: 'Local Restaurant',
      city: 'Catania',
      country: 'Italy',
      description:
          'Ristorante locale con menu degustazione, tavoli serali e interesse verso flussi turistici qualificati.',
      affyRating: 50,
      verified: true,
      isSender: false,
      isReceiver: true,
      responseTime: '< 30m',
      activeAffy: '0',
      clientsMoved: '0',
      walletValue: '€0,00',
      tags: ['Food', 'Dinner', 'Local', 'Wine', 'Tourism'],
    ),
    accent: Color(0xFFE5488C),
    compatibility: '86%',
    publicSignal: 'Cerca tavoli premium nei giorni meno pieni.',
    reward: '8%',
    lastMessage: 'Possiamo dedicare una promo degustazione da martedì.',
    time: '12:22',
    unread: 3,
    negotiationClosed: false,
    availableInfo: ['Menu', 'Giorni promo', 'Reward', 'Capienza'],
    messages: [
      'Il martedì e mercoledì abbiamo margine per clienti nuovi.',
      'Perfetto, creo collaborazione su degustazione e QR al tavolo.',
      'Mandaci una bozza, ci piace una promo semplice e pulita.',
    ],
  ),
];

const List<_AffyCompanyProfile> _affySenderCompanies = [
  _AffyCompanyProfile(
    identity: _AffyIdentity(
      id: 'AFFY-SND-CON-0301',
      name: 'City Concierge Club',
      legalType: 'Concierge Network',
      sector: 'Travel Network',
      subSector: 'Concierge',
      city: 'Catania',
      country: 'Italy',
      description:
          'Network di concierge e host cittadini capace di muovere clienti verso esperienze, ristoranti e servizi locali.',
      affyRating: 50,
      verified: true,
      isSender: true,
      isReceiver: false,
      responseTime: '< 15m',
      activeAffy: '0',
      clientsMoved: '0',
      walletValue: '€0,00',
      tags: ['Concierge', 'Hotel', 'Host', 'Tourism', 'Fast'],
    ),
    accent: Color(0xFF2F73F6),
    compatibility: '96%',
    publicSignal: 'Può inviare clienti in tempo reale da hotel e host.',
    reward: 'Richiede 12%',
    lastMessage: 'Abbiamo traffico turistico ogni giorno, serve QR rapido.',
    time: '08:51',
    unread: 1,
    negotiationClosed: false,
    availableInfo: ['Volume clienti', 'Zone', 'Lingue', 'Contratti attivi'],
    messages: [
      'Abbiamo ospiti che chiedono esperienze ogni mattina.',
      'Ottimo, vi mostro le promo attive e apriamo accordo tracciato.',
      'Serve solo un flusso semplice: link, QR e conferma.',
    ],
  ),
  _AffyCompanyProfile(
    identity: _AffyIdentity(
      id: 'AFFY-SND-CR8-0294',
      name: 'Campus Creators',
      legalType: 'Community Partner',
      sector: 'Creator Network',
      subSector: 'Local Community',
      city: 'Catania',
      country: 'Italy',
      description:
          'Community di creator locali con pubblico giovane, campagne flash e forte capacità di generare traffico misurabile.',
      affyRating: 50,
      verified: true,
      isSender: true,
      isReceiver: false,
      responseTime: '< 2h',
      activeAffy: '0',
      clientsMoved: '0',
      walletValue: '€0,00',
      tags: ['Creator', 'Campus', 'Social', 'Promo', 'Young'],
    ),
    accent: Color(0xFF6257F6),
    compatibility: '89%',
    publicSignal: 'Ideale per promo veloci e offerte a tempo.',
    reward: 'Richiede 10%',
    lastMessage: 'Possiamo spingere offerte weekend con contenuti brevi.',
    time: '09:36',
    unread: 0,
    negotiationClosed: true,
    availableInfo: ['Audience', 'Canali', 'Format promo', 'Reach media'],
    messages: [
      'Noi funzioniamo bene su offerte semplici e weekend.',
      'Perfetto, selezioniamo promo già pronte e misuriamo conversioni.',
      'Mandaci quelle con reward chiaro, poi partiamo.',
    ],
  ),
  _AffyCompanyProfile(
    identity: _AffyIdentity(
      id: 'AFFY-SND-TAX-0288',
      name: 'Etna Transfer Pro',
      legalType: 'Mobility Partner',
      sector: 'Mobility',
      subSector: 'Private Transfer',
      city: 'Catania',
      country: 'Italy',
      description:
          'Servizio transfer privato con contatto diretto coi clienti appena arrivati, ideale per proporre servizi locali.',
      affyRating: 50,
      verified: true,
      isSender: true,
      isReceiver: false,
      responseTime: '< 25m',
      activeAffy: '0',
      clientsMoved: '0',
      walletValue: '€0,00',
      tags: ['Transfer', 'Airport', 'Tourism', 'Arrival', 'Premium'],
    ),
    accent: Color(0xFF0EA5E9),
    compatibility: '92%',
    publicSignal: 'Intercetta clienti nel momento di arrivo.',
    reward: 'Richiede 11%',
    lastMessage: 'Gli arrivi aeroporto sono perfetti per promo immediate.',
    time: '10:44',
    unread: 2,
    negotiationClosed: false,
    availableInfo: ['Flussi arrivo', 'Zone', 'Orari', 'Lingue autisti'],
    messages: [
      'Parliamo coi clienti mentre arrivano in città.',
      'Perfetto, mostriamo promo ad alta intenzione e QR semplice.',
      'Possiamo partire con tour e ristoranti entro questa settimana.',
    ],
  ),
  _AffyCompanyProfile(
    identity: _AffyIdentity(
      id: 'AFFY-SND-ADS-0270',
      name: 'Local Ads Studio',
      legalType: 'Media Partner',
      sector: 'Local Marketing',
      subSector: 'Performance Studio',
      city: 'Catania',
      country: 'Italy',
      description:
          'Studio marketing locale che gestisce campagne geolocalizzate e può portare traffico qualificato verso promo affiliate.',
      affyRating: 50,
      verified: true,
      isSender: true,
      isReceiver: false,
      responseTime: '< 1h',
      activeAffy: '0',
      clientsMoved: '0',
      walletValue: '€0,00',
      tags: ['Ads', 'Local', 'Performance', 'Lead', 'Growth'],
    ),
    accent: Color(0xFF111827),
    compatibility: '84%',
    publicSignal: 'Buono per campagne mirate e test di domanda.',
    reward: 'Richiede 15%',
    lastMessage: 'Se la promo è chiara, possiamo testare subito un pubblico.',
    time: '13:05',
    unread: 1,
    negotiationClosed: false,
    availableInfo: ['Budget test', 'Target', 'Canali', 'Reportistica'],
    messages: [
      'Possiamo validare domanda con campagne piccole ma misurate.',
      'Ci serve collegare conversione e payout in modo pulito.',
      'Affyliate può fare da tracciamento unico, quindi ha senso.',
    ],
  ),
];
