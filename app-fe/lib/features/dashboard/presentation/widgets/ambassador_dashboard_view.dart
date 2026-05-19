import 'package:flutter/material.dart';

import '../../domain/dashboard_data.dart';
import 'dashboard_balance_card.dart';
import 'dashboard_quick_actions.dart';
import 'dashboard_recent_activity.dart';
import 'dashboard_stat_card.dart';

class AmbassadorDashboardView extends StatelessWidget {
  final DashboardData data;

  const AmbassadorDashboardView({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardBalanceCard(data: data),
        const SizedBox(height: 18),
        DashboardQuickActions(actions: data.quickActions),
        const SizedBox(height: 22),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.98,
          children: [
            DashboardStatCard(
              stat: data.stats[0],
              icon: Icons.handshake_rounded,
            ),
            DashboardStatCard(
              stat: data.stats[1],
              icon: Icons.qr_code_2_rounded,
            ),
            DashboardStatCard(stat: data.stats[2], icon: Icons.groups_rounded),
            DashboardStatCard(
              stat: data.stats[3],
              icon: Icons.trending_up_rounded,
            ),
          ],
        ),
        const SizedBox(height: 22),
        DashboardRecentActivity(activities: data.activities),
      ],
    );
  }
}
