import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'workspace_bottom_bar.dart';

class PartnershipFeatureView extends StatefulWidget {
  final WorkspaceMode mode;
  final WorkspaceNavItem feature;

  const PartnershipFeatureView({
    super.key,
    required this.mode,
    required this.feature,
  });

  @override
  State<PartnershipFeatureView> createState() => _PartnershipFeatureViewState();
}

class _PartnershipFeatureViewState extends State<PartnershipFeatureView> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 3),
    ),
  );

  Timer? _debounce;
  late Future<_PartnershipResult> _future;

  String _query = '';
  int _tab = 0;
  _CollaborationChat? _openedChat;

  final List<_CollaborationChat> _pendingChats = [];

  bool get _isReceiver => widget.mode == WorkspaceMode.receiver;

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<_PartnershipResult> _fetch() async {
    try {
      final response = await _dio.post(
        'https://api.affyliate.com/v1/aria/partnerships/discover',
        data: {
          'mode': widget.mode.slug,
          'query': _query,
          'country': 'IT',
          'currency': 'EUR',
          'radiusKm': 8,
          'limit': 12,
          'source': 'affyliate_mobile',
        },
      );

      final raw = response.data;
      if (raw is! Map) return const _PartnershipResult.empty();

      return _PartnershipResult(
        active: _parse(raw['activePartnerships'] ?? raw['active']),
        suggested: _parse(raw['opportunities'] ?? raw['suggestedPartners']),
      );
    } catch (e) {
      debugPrint('[ARIA-PARTNERSHIP] API fake non disponibile: $e');
      return const _PartnershipResult.empty();
    }
  }

  List<_PartnerItem> _parse(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => _PartnerItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  void _refresh() {
    setState(() {
      _future = _fetch();
    });
  }

  void _search(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 420), () {
      if (!mounted) return;
      setState(() {
        _query = value.trim();
        _future = _fetch();
      });
    });
  }

  Future<void> _invitePartner(_PartnerItem partner) async {
    final chat = _CollaborationChat.demo(
      partnerName: partner.name,
      partnerCategory: partner.category,
      countryCode: 'IT',
      currencySymbol: '€',
      mode: widget.mode,
    );

    setState(() {
      _pendingChats.insert(0, chat);
      _openedChat = chat;
      _tab = 2;
    });

    try {
      await _dio.post(
        'https://api.affyliate.com/v1/collaborations/requests',
        data: chat.toBackendPayload(),
      );
    } catch (e) {
      debugPrint('[COLLAB-REQUEST-FAKE] Richiesta salvata localmente: $e');
    }
  }

  Future<void> _inviteManualSearch() async {
    final name = _query.isEmpty ? 'Nuova attività' : _query;

    await _invitePartner(
      _PartnerItem(
        name: name,
        category: 'Attività cercata',
        distance: '-',
        score: '-',
        gain: 'In valutazione',
        reason: 'Richiesta manuale avviata dalla ricerca.',
      ),
    );
  }

  void _sendChatMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty || _openedChat == null) return;

    setState(() {
      _openedChat!.messages.add(_ChatMessage.mine(text));
      _messageController.clear();
    });
  }

  Future<void> _sendAgreementToBackend(_CollaborationChat chat) async {
    setState(() {
      chat.status = _CollaborationStatus.active;
      chat.messages.add(
        _ChatMessage.system('Accordo raggiunto. Invio condizioni al backend.'),
      );
    });

    try {
      await _dio.post(
        'https://api.affyliate.com/v1/collaborations/agreements',
        data: chat.toAgreementPayload(),
      );
    } catch (e) {
      debugPrint('[COLLAB-AGREEMENT-FAKE] Backend non disponibile: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_openedChat != null) {
      return _ChatRoom(
        isReceiver: _isReceiver,
        chat: _openedChat!,
        messageController: _messageController,
        onBack: () => setState(() => _openedChat = null),
        onSend: _sendChatMessage,
        onAccept: () => _sendAgreementToBackend(_openedChat!),
      );
    }

    return FutureBuilder<_PartnershipResult>(
      future: _future,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState == ConnectionState.waiting;
        final result = snapshot.data ?? const _PartnershipResult.empty();

        final list = switch (_tab) {
          0 => result.suggested,
          1 => result.active,
          _ => const <_PartnerItem>[],
        };

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 150),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HeroCard(isReceiver: _isReceiver, mode: widget.mode),
              const SizedBox(height: 16),
              _SearchBox(
                isReceiver: _isReceiver,
                controller: _searchController,
                onChanged: _search,
                onRefresh: _refresh,
                onInviteManual: _inviteManualSearch,
              ),
              const SizedBox(height: 14),
              _MetricsRow(
                isReceiver: _isReceiver,
                loading: loading,
                suggested: result.suggested.length,
                active: result.active.length,
                pending: _pendingChats.length,
              ),
              const SizedBox(height: 14),
              _Tabs(
                isReceiver: _isReceiver,
                selected: _tab,
                onSelected: (i) => setState(() => _tab = i),
              ),
              const SizedBox(height: 18),
              _SectionTitle(
                isReceiver: _isReceiver,
                title: switch (_tab) {
                  0 => 'Consigli ARIA',
                  1 => 'Collaborazioni attive',
                  _ => 'Chat collaborazioni',
                },
                subtitle: switch (_tab) {
                  0 => 'Partner vicini con potenziale serio.',
                  1 => 'Accordi già collegati al tuo network.',
                  _ => 'Richieste, trattative e accordi in corso.',
                },
              ),
              const SizedBox(height: 12),
              if (_tab == 2)
                _pendingChats.isEmpty
                    ? _StateCard(
                        isReceiver: _isReceiver,
                        icon: Icons.mark_chat_unread_rounded,
                        title: '0 chat in attesa',
                        body:
                            'Cerca un’attività o scegli un consiglio ARIA. Da lì potrai aprire una trattativa e proporre un accordo.',
                      )
                    : Column(
                        children: _pendingChats
                            .map(
                              (chat) => _ChatPreviewCard(
                                isReceiver: _isReceiver,
                                chat: chat,
                                onTap: () => setState(() => _openedChat = chat),
                              ),
                            )
                            .toList(),
                      )
              else if (loading)
                _StateCard(
                  isReceiver: _isReceiver,
                  icon: Icons.auto_awesome_rounded,
                  title: 'ARIA sta cercando...',
                  body:
                      'Analizzo attività vicine e possibili incastri commerciali.',
                )
              else if (list.isEmpty)
                _StateCard(
                  isReceiver: _isReceiver,
                  icon: _tab == 0
                      ? Icons.travel_explore_rounded
                      : Icons.handshake_rounded,
                  title: _tab == 0
                      ? '0 consigli ARIA'
                      : '0 collaborazioni attive',
                  body: _tab == 0
                      ? 'Quando ARIA sarà collegata, qui vedrai attività vicine con cui creare accordi reali.'
                      : 'Nessun accordo attivo. Quando una collaborazione sarà accettata, apparirà qui.',
                  action: _tab == 0
                      ? FilledButton.icon(
                          onPressed: _query.isEmpty
                              ? null
                              : _inviteManualSearch,
                          icon: const Icon(Icons.add_comment_rounded),
                          label: const Text('Invia richiesta'),
                        )
                      : null,
                )
              else
                Column(
                  children: list
                      .map(
                        (item) => _PartnerCard(
                          isReceiver: _isReceiver,
                          item: item,
                          onInvite: () => _invitePartner(item),
                        ),
                      )
                      .toList(),
                ),
            ],
          ),
        );
      },
    );
  }
}

enum _CollaborationStatus { pending, active }

class _CollaborationChat {
  final String id;
  final String partnerName;
  final String partnerCategory;
  final String countryCode;
  final String currencySymbol;
  final WorkspaceMode mode;
  final List<_ChatMessage> messages;
  final _AgreementProposal proposal;

  _CollaborationStatus status;

  _CollaborationChat({
    required this.id,
    required this.partnerName,
    required this.partnerCategory,
    required this.countryCode,
    required this.currencySymbol,
    required this.mode,
    required this.messages,
    required this.proposal,
    required this.status,
  });

  factory _CollaborationChat.demo({
    required String partnerName,
    required String partnerCategory,
    required String countryCode,
    required String currencySymbol,
    required WorkspaceMode mode,
  }) {
    final proposal = _AgreementProposal.defaultForCountry(
      countryCode: countryCode,
      currencySymbol: currencySymbol,
    );

    return _CollaborationChat(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      partnerName: partnerName,
      partnerCategory: partnerCategory,
      countryCode: countryCode,
      currencySymbol: currencySymbol,
      mode: mode,
      proposal: proposal,
      status: _CollaborationStatus.pending,
      messages: [
        _ChatMessage.system('Richiesta collaborazione creata.'),
        _ChatMessage.mine(
          mode == WorkspaceMode.receiver
              ? 'Ciao, vorremmo attivare un accordo per ricevere clienti qualificati tramite Affyliate.'
              : 'Ciao, vorremmo mandarvi clienti tracciati tramite Affyliate e lavorare a commissione.',
        ),
        _ChatMessage.theirs('Interessante. Quali condizioni proponete?'),
        _ChatMessage.offer(proposal),
      ],
    );
  }

  Map<String, dynamic> toBackendPayload() {
    return {
      'partnerName': partnerName,
      'partnerCategory': partnerCategory,
      'countryCode': countryCode,
      'mode': mode.slug,
      'status': status.name,
      'proposal': proposal.toJson(),
      'messages': messages.map((m) => m.toJson()).toList(),
    };
  }

  Map<String, dynamic> toAgreementPayload() {
    return {
      'collaborationId': id,
      'partnerName': partnerName,
      'countryCode': countryCode,
      'status': 'accepted',
      'agreement': proposal.toJson(),
      'acceptedAt': DateTime.now().toIso8601String(),
    };
  }
}

class _AgreementProposal {
  final int commissionPercent;
  final double fixedFee;
  final String currencySymbol;
  final String billingRule;

  const _AgreementProposal({
    required this.commissionPercent,
    required this.fixedFee,
    required this.currencySymbol,
    required this.billingRule,
  });

  factory _AgreementProposal.defaultForCountry({
    required String countryCode,
    required String currencySymbol,
  }) {
    final fixedFee = switch (countryCode.toUpperCase()) {
      'GB' => 10.0,
      'CH' => 10.0,
      'US' => 10.0,
      _ => 10.0,
    };

    return _AgreementProposal(
      commissionPercent: 15,
      fixedFee: fixedFee,
      currencySymbol: currencySymbol,
      billingRule:
          'Si applica il valore maggiore tra commissione percentuale e quota fissa per cliente confermato.',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'commissionPercent': commissionPercent,
      'fixedFee': fixedFee,
      'currency': currencySymbol,
      'billingRule': billingRule,
    };
  }
}

enum _MessageAuthor { mine, theirs, system, offer }

class _ChatMessage {
  final _MessageAuthor author;
  final String text;
  final _AgreementProposal? proposal;

  const _ChatMessage({required this.author, required this.text, this.proposal});

  factory _ChatMessage.mine(String text) {
    return _ChatMessage(author: _MessageAuthor.mine, text: text);
  }

  factory _ChatMessage.theirs(String text) {
    return _ChatMessage(author: _MessageAuthor.theirs, text: text);
  }

  factory _ChatMessage.system(String text) {
    return _ChatMessage(author: _MessageAuthor.system, text: text);
  }

  factory _ChatMessage.offer(_AgreementProposal proposal) {
    return _ChatMessage(
      author: _MessageAuthor.offer,
      text: 'Proposta accordo',
      proposal: proposal,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'author': author.name,
      'text': text,
      'proposal': proposal?.toJson(),
    };
  }
}

class _PartnershipResult {
  final List<_PartnerItem> active;
  final List<_PartnerItem> suggested;

  const _PartnershipResult({required this.active, required this.suggested});

  const _PartnershipResult.empty() : active = const [], suggested = const [];
}

class _PartnerItem {
  final String name;
  final String category;
  final String distance;
  final String score;
  final String gain;
  final String reason;

  const _PartnerItem({
    required this.name,
    required this.category,
    required this.distance,
    required this.score,
    required this.gain,
    required this.reason,
  });

  factory _PartnerItem.fromJson(Map<String, dynamic> json) {
    return _PartnerItem(
      name: '${json['name'] ?? json['businessName'] ?? 'Attività vicina'}',
      category: '${json['category'] ?? json['businessType'] ?? 'Partner'}',
      distance: '${json['distanceKm'] ?? json['distance'] ?? '-'}',
      score: '${json['matchScore'] ?? json['score'] ?? '-'}',
      gain: '${json['estimatedGain'] ?? json['estimatedMonthlyGain'] ?? '€0'}',
      reason:
          '${json['reason'] ?? json['matchReason'] ?? 'ARIA vede un possibile accordo utile.'}',
    );
  }
}

class _HeroCard extends StatelessWidget {
  final bool isReceiver;
  final WorkspaceMode mode;

  const _HeroCard({required this.isReceiver, required this.mode});

  @override
  Widget build(BuildContext context) {
    final title = mode == WorkspaceMode.receiver
        ? 'Trova chi può portarti clienti'
        : 'Trova dove mandare clienti';

    final body = mode == WorkspaceMode.receiver
        ? 'ARIA consiglia. Tu cerchi. Gli accordi diventano crescita.'
        : 'Cerca partner, invia clienti, genera commissioni.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        gradient: isReceiver
            ? const LinearGradient(
                colors: [Color(0xFF8EA2FF), Color(0xFF8DEAF2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : const LinearGradient(
                colors: [
                  Color(0xFF17191F),
                  Color(0xFF23203A),
                  Color(0xFFD8FF8F),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.auto_awesome_rounded,
            size: 44,
            color: isReceiver ? Colors.white : const Color(0xFF273147),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            style: TextStyle(
              color: isReceiver ? Colors.white : const Color(0xFF273147),
              fontSize: 29,
              height: 1.04,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            body,
            style: TextStyle(
              color: isReceiver
                  ? Colors.white.withValues(alpha: 0.95)
                  : const Color(0xFF20251C),
              fontSize: 15,
              height: 1.35,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchBox extends StatelessWidget {
  final bool isReceiver;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onRefresh;
  final VoidCallback onInviteManual;

  const _SearchBox({
    required this.isReceiver,
    required this.controller,
    required this.onChanged,
    required this.onRefresh,
    required this.onInviteManual,
  });

  @override
  Widget build(BuildContext context) {
    final text = isReceiver ? const Color(0xFF263049) : const Color(0xFFFAFFE9);
    final sub = isReceiver ? const Color(0xFF78839C) : const Color(0xFFD0D8EA);

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isReceiver
            ? Colors.white.withValues(alpha: 0.92)
            : const Color(0xFF252D40).withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cerca attività',
            style: TextStyle(
              color: text,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Ristoranti, hotel, tour, lidi, palestre, transfer...',
            style: TextStyle(color: sub, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            onChanged: onChanged,
            style: TextStyle(color: text, fontWeight: FontWeight.w800),
            decoration: InputDecoration(
              hintText: 'Es. ristorante centro Catania',
              hintStyle: TextStyle(
                color: sub.withValues(alpha: 0.75),
                fontWeight: FontWeight.w600,
              ),
              prefixIcon: Icon(Icons.search_rounded, color: sub),
              suffixIcon: IconButton(
                onPressed: onRefresh,
                icon: Icon(Icons.auto_awesome_rounded, color: sub),
              ),
              filled: true,
              fillColor: isReceiver
                  ? const Color(0xFFF7F9FF)
                  : Colors.white.withValues(alpha: 0.06),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(22),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onInviteManual,
              icon: const Icon(Icons.add_comment_rounded),
              label: const Text('Invia richiesta e apri chat'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricsRow extends StatelessWidget {
  final bool isReceiver;
  final bool loading;
  final int suggested;
  final int active;
  final int pending;

  const _MetricsRow({
    required this.isReceiver,
    required this.loading,
    required this.suggested,
    required this.active,
    required this.pending,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: isReceiver
            ? Colors.white.withValues(alpha: 0.78)
            : const Color(0xFF252D40).withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: isReceiver
              ? Colors.white.withValues(alpha: 0.92)
              : const Color(0xFFD8FF8F).withValues(alpha: 0.16),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF9EA9FF).withValues(alpha: 0.10),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _Metric(
              isReceiver: isReceiver,
              icon: Icons.auto_awesome_rounded,
              value: loading ? '...' : '$suggested',
              label: 'ARIA',
              caption: loading ? 'Scansione' : 'Consigli',
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: _Metric(
              isReceiver: isReceiver,
              icon: Icons.verified_rounded,
              value: loading ? '...' : '$active',
              label: 'Attive',
              caption: active == 1 ? 'Accordo' : 'Accordi',
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: _Metric(
              isReceiver: isReceiver,
              icon: Icons.mark_chat_unread_rounded,
              value: '$pending',
              label: 'In attesa',
              caption: pending == 1 ? 'Chat' : 'Chat',
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final bool isReceiver;
  final IconData icon;
  final String value;
  final String label;
  final String caption;

  const _Metric({
    required this.isReceiver,
    required this.icon,
    required this.value,
    required this.label,
    required this.caption,
  });

  @override
  Widget build(BuildContext context) {
    final text = isReceiver ? const Color(0xFF263049) : const Color(0xFFFAFFE9);
    final sub = isReceiver ? const Color(0xFF78839C) : const Color(0xFFD0D8EA);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      height: 92,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: isReceiver
            ? Colors.white.withValues(alpha: 0.96)
            : const Color(0xFF252D40).withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isReceiver
              ? Colors.white.withValues(alpha: 0.98)
              : const Color(0xFFD8FF8F).withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: sub),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: text,
              fontSize: 25,
              height: 0.95,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: text,
                fontSize: 12.5,
                height: 1,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.2,
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              caption,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: sub,
                fontSize: 10.5,
                height: 1,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  final bool isReceiver;
  final int selected;
  final ValueChanged<int> onSelected;

  const _Tabs({
    required this.isReceiver,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final labels = ['ARIA', 'Attive', 'Chat'];

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: isReceiver
            ? Colors.white.withValues(alpha: 0.84)
            : const Color(0xFF242B3D),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: List.generate(labels.length, (index) {
          final active = selected == index;

          return Expanded(
            child: GestureDetector(
              onTap: () => onSelected(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(vertical: 13),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: active
                      ? (isReceiver
                            ? const LinearGradient(
                                colors: [Color(0xFF8EA2FF), Color(0xFF8DEAF2)],
                              )
                            : const LinearGradient(
                                colors: [Color(0xFFD8FF8F), Color(0xFFA8FFD4)],
                              ))
                      : null,
                ),
                child: Text(
                  labels[index],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: active
                        ? (isReceiver ? Colors.white : const Color(0xFF273147))
                        : (isReceiver
                              ? const Color(0xFF78839C)
                              : const Color(0xFFD0D8EA)),
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.15,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final bool isReceiver;
  final String title;
  final String subtitle;

  const _SectionTitle({
    required this.isReceiver,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final text = isReceiver ? const Color(0xFF263049) : const Color(0xFFFAFFE9);
    final sub = isReceiver ? const Color(0xFF78839C) : const Color(0xFFD0D8EA);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: text,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(color: sub, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _StateCard extends StatelessWidget {
  final bool isReceiver;
  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  const _StateCard({
    required this.isReceiver,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final text = isReceiver ? const Color(0xFF263049) : const Color(0xFFFAFFE9);
    final sub = isReceiver ? const Color(0xFF78839C) : const Color(0xFFD0D8EA);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: isReceiver
            ? Colors.white.withValues(alpha: 0.92)
            : const Color(0xFF252D40).withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: text),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: text,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: sub,
              height: 1.4,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}

class _PartnerCard extends StatelessWidget {
  final bool isReceiver;
  final _PartnerItem item;
  final VoidCallback onInvite;

  const _PartnerCard({
    required this.isReceiver,
    required this.item,
    required this.onInvite,
  });

  @override
  Widget build(BuildContext context) {
    final text = isReceiver ? const Color(0xFF263049) : const Color(0xFFFAFFE9);
    final sub = isReceiver ? const Color(0xFF78839C) : const Color(0xFFD0D8EA);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isReceiver
            ? Colors.white.withValues(alpha: 0.92)
            : const Color(0xFF252D40).withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.storefront_rounded, color: text),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.name,
                  style: TextStyle(color: text, fontWeight: FontWeight.w900),
                ),
              ),
              Text(item.gain, style: TextStyle(color: sub)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            item.reason,
            style: TextStyle(
              color: sub,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onInvite,
              icon: const Icon(Icons.handshake_rounded),
              label: const Text('Invita e apri chat'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatPreviewCard extends StatelessWidget {
  final bool isReceiver;
  final _CollaborationChat chat;
  final VoidCallback onTap;

  const _ChatPreviewCard({
    required this.isReceiver,
    required this.chat,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = isReceiver ? const Color(0xFF263049) : const Color(0xFFFAFFE9);
    final sub = isReceiver ? const Color(0xFF78839C) : const Color(0xFFD0D8EA);

    return InkWell(
      borderRadius: BorderRadius.circular(26),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isReceiver
              ? Colors.white.withValues(alpha: 0.92)
              : const Color(0xFF252D40).withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(26),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 25,
              child: Text(chat.partnerName.characters.first.toUpperCase()),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    chat.partnerName,
                    style: TextStyle(
                      color: text,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    chat.status == _CollaborationStatus.active
                        ? 'Accordo attivo'
                        : 'Trattativa in attesa',
                    style: TextStyle(color: sub, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: sub),
          ],
        ),
      ),
    );
  }
}

class _ChatRoom extends StatelessWidget {
  final bool isReceiver;
  final _CollaborationChat chat;
  final TextEditingController messageController;
  final VoidCallback onBack;
  final VoidCallback onSend;
  final VoidCallback onAccept;

  const _ChatRoom({
    required this.isReceiver,
    required this.chat,
    required this.messageController,
    required this.onBack,
    required this.onSend,
    required this.onAccept,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isReceiver ? const Color(0xFFF6F9FF) : const Color(0xFF151A27);
    final text = isReceiver ? const Color(0xFF263049) : const Color(0xFFFAFFE9);
    final sub = isReceiver ? const Color(0xFF78839C) : const Color(0xFFD0D8EA);

    return Container(
      color: bg,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Row(
              children: [
                IconButton(
                  onPressed: onBack,
                  icon: Icon(Icons.arrow_back_rounded, color: text),
                ),
                CircleAvatar(
                  child: Text(chat.partnerName.characters.first.toUpperCase()),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        chat.partnerName,
                        style: TextStyle(
                          color: text,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        chat.status == _CollaborationStatus.active
                            ? 'Collaborazione attiva'
                            : 'Trattativa in corso',
                        style: TextStyle(
                          color: sub,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              itemCount: chat.messages.length,
              itemBuilder: (context, index) {
                final message = chat.messages[index];

                if (message.author == _MessageAuthor.offer) {
                  return _AgreementBubble(
                    isReceiver: isReceiver,
                    proposal: chat.proposal,
                    active: chat.status == _CollaborationStatus.active,
                    onAccept: onAccept,
                  );
                }

                return _MessageBubble(isReceiver: isReceiver, message: message);
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              color: isReceiver ? Colors.white : const Color(0xFF242B3D),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: messageController,
                      decoration: InputDecoration(
                        hintText: 'Scrivi un messaggio...',
                        filled: true,
                        fillColor: isReceiver
                            ? const Color(0xFFF1F4FA)
                            : Colors.white.withValues(alpha: 0.06),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    onPressed: onSend,
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final bool isReceiver;
  final _ChatMessage message;

  const _MessageBubble({required this.isReceiver, required this.message});

  @override
  Widget build(BuildContext context) {
    final mine = message.author == _MessageAuthor.mine;
    final system = message.author == _MessageAuthor.system;

    if (system) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: Text(
            message.text,
            style: const TextStyle(
              color: Color(0xFF7A8194),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
        constraints: const BoxConstraints(maxWidth: 290),
        decoration: BoxDecoration(
          color: mine
              ? const Color(0xFF8EA2FF)
              : (isReceiver ? Colors.white : const Color(0xFF2C354B)),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          message.text,
          style: TextStyle(
            color: mine
                ? Colors.white
                : (isReceiver
                      ? const Color(0xFF263049)
                      : const Color(0xFFFAFFE9)),
            fontWeight: FontWeight.w700,
            height: 1.35,
          ),
        ),
      ),
    );
  }
}

class _AgreementBubble extends StatelessWidget {
  final bool isReceiver;
  final _AgreementProposal proposal;
  final bool active;
  final VoidCallback onAccept;

  const _AgreementBubble({
    required this.isReceiver,
    required this.proposal,
    required this.active,
    required this.onAccept,
  });

  @override
  Widget build(BuildContext context) {
    final text = isReceiver ? const Color(0xFF263049) : const Color(0xFFFAFFE9);
    final sub = isReceiver ? const Color(0xFF78839C) : const Color(0xFFD0D8EA);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isReceiver ? Colors.white : const Color(0xFF283145),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: active ? const Color(0xFF35D07F) : const Color(0xFFE1E5F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Proposta accordo',
            style: TextStyle(
              color: text,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          _AgreementRow(
            label: 'Commissione',
            value: '${proposal.commissionPercent}% per cliente',
            color: text,
          ),
          _AgreementRow(
            label: 'Quota minima',
            value:
                '${proposal.currencySymbol}${proposal.fixedFee.toStringAsFixed(0)} per cliente',
            color: text,
          ),
          const SizedBox(height: 8),
          Text(
            proposal.billingRule,
            style: TextStyle(
              color: sub,
              height: 1.35,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: active ? null : onAccept,
              icon: Icon(active ? Icons.verified_rounded : Icons.check_rounded),
              label: Text(
                active ? 'Accordo attivo' : 'Accetta e invia al backend',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AgreementRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _AgreementRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF7A8194),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(color: color, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}
