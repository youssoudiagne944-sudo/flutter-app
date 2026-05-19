import 'package:flutter/material.dart';

import '../../../../core/theme/app_brand.dart';
import '../../domain/dashboard_data.dart';

class DashboardQuickActions extends StatelessWidget {
  final List<DashboardQuickActionData> actions;

  const DashboardQuickActions({super.key, required this.actions});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: actions.map((action) {
        final index = actions.indexOf(action);
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: index == actions.length - 1 ? 0 : 9,
            ),
            child: _QuickActionCard(action: action),
          ),
        );
      }).toList(),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final DashboardQuickActionData action;

  const _QuickActionCard({required this.action});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.86),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: () => _showAction(context),
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 88,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppBrand.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.035),
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _iconForAction(action.actionKey),
                color: AppBrand.primary,
                size: 22,
              ),
              const SizedBox(height: 9),
              Text(
                action.label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppBrand.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconForAction(String key) {
    switch (key) {
      case 'qr':
        return Icons.qr_code_2_rounded;
      case 'partner':
      case 'collabs':
        return Icons.handshake_rounded;
      case 'earnings':
        return Icons.account_balance_wallet_rounded;
      case 'details':
      case 'reports':
        return Icons.analytics_rounded;
      case 'offers':
        return Icons.local_offer_rounded;
      case 'links':
        return Icons.link_rounded;
      case 'campaigns':
        return Icons.campaign_rounded;
      case 'profile':
        return Icons.person_rounded;
      default:
        return Icons.auto_awesome_rounded;
    }
  }

  void _showAction(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${action.label}: widget predisposto, routing da collegare.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
