import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'workspace_bottom_bar.dart';

class OffersFeatureView extends StatefulWidget {
  final WorkspaceMode mode;
  final WorkspaceNavItem feature;

  const OffersFeatureView({
    super.key,
    required this.mode,
    required this.feature,
  });

  @override
  State<OffersFeatureView> createState() => _OffersFeatureViewState();
}

class _OffersFeatureViewState extends State<OffersFeatureView> {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 3),
    ),
  );

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _fixedRewardController = TextEditingController();
  final _percentageRewardController = TextEditingController();
  final _validUntilController = TextEditingController();

  String _countryCode = 'IT';
  String _businessType = 'Ristorante';
  String _rewardMode = 'both';
  String _status = 'draft';
  bool _isPublishing = false;

  bool get _isReceiver => widget.mode == WorkspaceMode.receiver;

  String get _currencySymbol {
    return switch (_countryCode) {
      'IT' => '€',
      'FR' => '€',
      'ES' => '€',
      'DE' => '€',
      'GB' => '£',
      'US' => r'$',
      'CH' => 'CHF',
      _ => '€',
    };
  }

  String get _countryLabel {
    return switch (_countryCode) {
      'IT' => 'Italia',
      'FR' => 'Francia',
      'ES' => 'Spagna',
      'DE' => 'Germania',
      'GB' => 'Regno Unito',
      'US' => 'Stati Uniti',
      'CH' => 'Svizzera',
      _ => 'Italia',
    };
  }

  @override
  void initState() {
    super.initState();

    _titleController.text = 'Portami clienti verificati';
    _descriptionController.text =
        'Riconosco una commissione ai Sender per ogni cliente realmente arrivato e confermato tramite scansione QR.';
    _fixedRewardController.text = '10';
    _percentageRewardController.text = '15';
    _validUntilController.text = '31/08/2026';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _fixedRewardController.dispose();
    _percentageRewardController.dispose();
    _validUntilController.dispose();
    super.dispose();
  }

  Future<void> _publishOffer() async {
    setState(() {
      _isPublishing = true;
      _status = 'sending';
    });

    final payload = {
      'source': 'affyliate_mobile',
      'mode': widget.mode.slug,
      'offerType': 'sender_reward_proposal',
      'target': 'senders',
      'countryCode': _countryCode,
      'countryLabel': _countryLabel,
      'currency': _currencySymbol,
      'businessType': _businessType,
      'title': _titleController.text.trim(),
      'description': _descriptionController.text.trim(),
      'rewardMode': _rewardMode,
      'fixedRewardPerConfirmedCustomer':
          double.tryParse(_fixedRewardController.text.trim()) ?? 0,
      'percentageRewardPerConfirmedCustomer':
          int.tryParse(_percentageRewardController.text.trim()) ?? 0,
      'confirmationRule': 'receiver_qr_scan_required',
      'paymentTrigger': 'customer_confirmed_by_receiver_qr_scan',
      'validUntil': _validUntilController.text.trim(),
      'visibility': 'sender_network',
      'status': 'published',
    };

    try {
      await _dio.post(
        'https://api.affyliate.com/v1/collaboration-offers',
        data: payload,
      );

      if (!mounted) return;

      setState(() {
        _status = 'published';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Proposta inviata ai Sender del network.'),
        ),
      );
    } catch (e) {
      debugPrint('[COLLAB-OFFER-BACKEND-FAKE] Backend non disponibile: $e');

      if (!mounted) return;

      setState(() {
        _status = 'local_preview';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Backend non disponibile: proposta pronta in anteprima locale.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isPublishing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = !_isReceiver;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 150),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _OffersHero(isReceiver: _isReceiver, mode: widget.mode),
          const SizedBox(height: 16),
          _CollaborationOfferPreview(
            isReceiver: _isReceiver,
            title: _titleController.text,
            description: _descriptionController.text,
            fixedReward: _fixedRewardController.text,
            percentageReward: _percentageRewardController.text,
            validUntil: _validUntilController.text,
            businessType: _businessType,
            rewardMode: _rewardMode,
            currencySymbol: _currencySymbol,
            countryLabel: _countryLabel,
            status: _status,
          ),
          const SizedBox(height: 18),
          _SectionTitle(
            dark: dark,
            title: 'Crea proposta per i Sender',
            subtitle:
                'Il Sender guadagna solo se il cliente arriva davvero e viene confermato dal tuo QR.',
          ),
          const SizedBox(height: 12),
          _OfferEditorCard(
            isReceiver: _isReceiver,
            titleController: _titleController,
            descriptionController: _descriptionController,
            fixedRewardController: _fixedRewardController,
            percentageRewardController: _percentageRewardController,
            validUntilController: _validUntilController,
            businessType: _businessType,
            rewardMode: _rewardMode,
            countryCode: _countryCode,
            onBusinessTypeChanged: (value) {
              setState(() {
                _businessType = value;
              });
            },
            onRewardModeChanged: (value) {
              setState(() {
                _rewardMode = value;
              });
            },
            onCountryChanged: (value) {
              setState(() {
                _countryCode = value;
              });
            },
            onChanged: () {
              setState(() {});
            },
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton.icon(
              onPressed: _isPublishing ? null : _publishOffer,
              icon: Icon(
                _isPublishing ? Icons.hourglass_top_rounded : Icons.hub_rounded,
              ),
              label: Text(
                _isPublishing
                    ? 'Invio proposta...'
                    : 'Pubblica proposta ai Sender',
              ),
            ),
          ),
          const SizedBox(height: 12),
          _InfoStrip(
            isReceiver: _isReceiver,
            text:
                'Regola centrale: il compenso al Sender nasce solo quando il Receiver scansiona il QR e conferma il cliente.',
          ),
        ],
      ),
    );
  }
}

class _OffersHero extends StatelessWidget {
  final bool isReceiver;
  final WorkspaceMode mode;

  const _OffersHero({required this.isReceiver, required this.mode});

  @override
  Widget build(BuildContext context) {
    final title = mode == WorkspaceMode.receiver
        ? 'Premia chi ti porta clienti'
        : 'Trova accordi da monetizzare';

    final body = mode == WorkspaceMode.receiver
        ? 'Crea una proposta: paghi solo clienti confermati dal tuo QR.'
        : 'Accetta proposte, manda clienti, guadagna su ogni conversione reale.';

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
                  Color(0xFF252D40),
                  Color(0xFF2F3850),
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
            Icons.handshake_rounded,
            color: isReceiver ? Colors.white : const Color(0xFF263049),
            size: 44,
          ),
          const SizedBox(height: 18),
          Text(
            title,
            style: TextStyle(
              color: isReceiver ? Colors.white : const Color(0xFF263049),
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
                  : const Color(0xFF263049),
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

class _CollaborationOfferPreview extends StatelessWidget {
  final bool isReceiver;
  final String title;
  final String description;
  final String fixedReward;
  final String percentageReward;
  final String validUntil;
  final String businessType;
  final String rewardMode;
  final String currencySymbol;
  final String countryLabel;
  final String status;

  const _CollaborationOfferPreview({
    required this.isReceiver,
    required this.title,
    required this.description,
    required this.fixedReward,
    required this.percentageReward,
    required this.validUntil,
    required this.businessType,
    required this.rewardMode,
    required this.currencySymbol,
    required this.countryLabel,
    required this.status,
  });

  bool get _showFixed => rewardMode == 'fixed' || rewardMode == 'both';
  bool get _showPercentage =>
      rewardMode == 'percentage' || rewardMode == 'both';

  @override
  Widget build(BuildContext context) {
    final safeFixed = fixedReward.trim().isEmpty ? '0' : fixedReward.trim();
    final safePercent = percentageReward.trim().isEmpty
        ? '0'
        : percentageReward.trim();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF9EA9FF).withValues(alpha: 0.12),
            blurRadius: 30,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFFFF2D8),
                  Color(0xFFDFFAFF),
                  Color(0xFFE8E3FF),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.qr_code_scanner_rounded,
                      size: 38,
                      color: Color(0xFF263049),
                    ),
                    const Spacer(),
                    _StatusPill(status: status),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  title.trim().isEmpty
                      ? 'Proposta collaborazione'
                      : title.trim(),
                  style: const TextStyle(
                    color: Color(0xFF263049),
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description.trim().isEmpty
                      ? 'Definisci quanto riconoscere ai Sender per ogni cliente confermato.'
                      : description.trim(),
                  style: const TextStyle(
                    color: Color(0xFF4D5874),
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _RewardBox(
                  icon: Icons.percent_rounded,
                  label: 'Commissione',
                  value: _showPercentage ? '$safePercent%' : 'Off',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _RewardBox(
                  icon: Icons.payments_rounded,
                  label: 'Quota fissa',
                  value: _showFixed ? '$currencySymbol$safeFixed' : 'Off',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _RuleBox(
            icon: Icons.verified_rounded,
            title: 'Conferma pagamento',
            body:
                'Il Sender viene riconosciuto solo dopo QR scan confermato dal Receiver.',
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _SmallInfo(label: 'Paese', value: countryLabel),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SmallInfo(label: 'Target', value: businessType),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SmallInfo(
                  label: 'Scadenza',
                  value: validUntil.trim().isEmpty ? '-' : validUntil.trim(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RewardBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _RewardBox({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FF),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFF78839C)),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF263049),
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF78839C),
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _RuleBox extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _RuleBox({required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEFFBFF),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF263049)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF263049),
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: const TextStyle(
                    color: Color(0xFF78839C),
                    fontWeight: FontWeight.w700,
                    height: 1.3,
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

class _SmallInfo extends StatelessWidget {
  final String label;
  final String value;

  const _SmallInfo({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FF),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF78839C),
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF263049),
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final label = switch (status) {
      'published' => 'Pubblicata',
      'sending' => 'Invio...',
      'local_preview' => 'Anteprima',
      _ => 'Bozza',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFEAFBF3),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF1E8A57),
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _OfferEditorCard extends StatelessWidget {
  final bool isReceiver;
  final TextEditingController titleController;
  final TextEditingController descriptionController;
  final TextEditingController fixedRewardController;
  final TextEditingController percentageRewardController;
  final TextEditingController validUntilController;
  final String businessType;
  final String rewardMode;
  final String countryCode;
  final ValueChanged<String> onBusinessTypeChanged;
  final ValueChanged<String> onRewardModeChanged;
  final ValueChanged<String> onCountryChanged;
  final VoidCallback onChanged;

  const _OfferEditorCard({
    required this.isReceiver,
    required this.titleController,
    required this.descriptionController,
    required this.fixedRewardController,
    required this.percentageRewardController,
    required this.validUntilController,
    required this.businessType,
    required this.rewardMode,
    required this.countryCode,
    required this.onBusinessTypeChanged,
    required this.onRewardModeChanged,
    required this.onCountryChanged,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isReceiver
        ? Colors.white.withValues(alpha: 0.96)
        : const Color(0xFF252D40).withValues(alpha: 0.96);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        children: [
          DropdownButtonFormField<String>(
            initialValue: countryCode,
            items: const [
              DropdownMenuItem(value: 'IT', child: Text('Italia')),
              DropdownMenuItem(value: 'FR', child: Text('Francia')),
              DropdownMenuItem(value: 'ES', child: Text('Spagna')),
              DropdownMenuItem(value: 'DE', child: Text('Germania')),
              DropdownMenuItem(value: 'GB', child: Text('Regno Unito')),
              DropdownMenuItem(value: 'US', child: Text('Stati Uniti')),
              DropdownMenuItem(value: 'CH', child: Text('Svizzera')),
            ],
            onChanged: (value) {
              if (value == null) return;
              onCountryChanged(value);
            },
            decoration: _inputDecoration(
              label: 'Paese proposta',
              icon: Icons.public_rounded,
            ),
          ),
          const SizedBox(height: 12),
          _OfferField(
            controller: titleController,
            label: 'Titolo proposta',
            hint: 'Es. Portami clienti verificati',
            icon: Icons.title_rounded,
            onChanged: onChanged,
          ),
          const SizedBox(height: 12),
          _OfferField(
            controller: descriptionController,
            label: 'Messaggio ai Sender',
            hint: 'Spiega che tipo di clienti vuoi ricevere',
            icon: Icons.notes_rounded,
            maxLines: 3,
            onChanged: onChanged,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: businessType,
            items: const [
              DropdownMenuItem(value: 'Ristorante', child: Text('Ristorante')),
              DropdownMenuItem(value: 'Hotel', child: Text('Hotel')),
              DropdownMenuItem(value: 'Tour', child: Text('Tour')),
              DropdownMenuItem(value: 'Lido', child: Text('Lido')),
              DropdownMenuItem(value: 'Transfer', child: Text('Transfer')),
              DropdownMenuItem(value: 'Wellness', child: Text('Wellness')),
            ],
            onChanged: (value) {
              if (value == null) return;
              onBusinessTypeChanged(value);
            },
            decoration: _inputDecoration(
              label: 'Tipo attività',
              icon: Icons.storefront_rounded,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: rewardMode,
            items: const [
              DropdownMenuItem(
                value: 'both',
                child: Text('Percentuale + quota fissa'),
              ),
              DropdownMenuItem(
                value: 'percentage',
                child: Text('Solo percentuale'),
              ),
              DropdownMenuItem(value: 'fixed', child: Text('Solo quota fissa')),
            ],
            onChanged: (value) {
              if (value == null) return;
              onRewardModeChanged(value);
            },
            decoration: _inputDecoration(
              label: 'Tipo compenso',
              icon: Icons.payments_rounded,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _OfferField(
                  controller: percentageRewardController,
                  label: 'Percentuale',
                  hint: '15',
                  icon: Icons.percent_rounded,
                  keyboardType: TextInputType.number,
                  onChanged: onChanged,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _OfferField(
                  controller: fixedRewardController,
                  label: 'Quota fissa',
                  hint: '10',
                  icon: Icons.euro_rounded,
                  keyboardType: TextInputType.number,
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _OfferField(
            controller: validUntilController,
            label: 'Valida fino',
            hint: '31/08/2026',
            icon: Icons.event_available_rounded,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _OfferField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final int maxLines;
  final TextInputType? keyboardType;
  final VoidCallback onChanged;

  const _OfferField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    required this.onChanged,
    this.maxLines = 1,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      onChanged: (_) => onChanged(),
      decoration: _inputDecoration(label: label, hint: hint, icon: icon),
    );
  }
}

InputDecoration _inputDecoration({
  required String label,
  String? hint,
  required IconData icon,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: Icon(icon),
    filled: true,
    fillColor: const Color(0xFFF7F9FF),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(22),
      borderSide: BorderSide.none,
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  final bool dark;
  final String title;
  final String subtitle;

  const _SectionTitle({
    required this.dark,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: dark ? const Color(0xFFFAFFE9) : const Color(0xFF263049),
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            color: dark ? const Color(0xFFD0D8EA) : const Color(0xFF78839C),
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _InfoStrip extends StatelessWidget {
  final bool isReceiver;
  final String text;

  const _InfoStrip({required this.isReceiver, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isReceiver ? const Color(0xFFEFFBFF) : const Color(0xFF252D40),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontWeight: FontWeight.w700, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
