import 'package:flutter/material.dart';

import '../../../../core/theme/app_brand.dart';
import '../../domain/dashboard_data.dart';
import '../../domain/dashboard_role.dart';
import 'ambassador_dashboard_view.dart';
import 'dashboard_header.dart';
import 'host_dashboard_view.dart';
import 'owner_dashboard_view.dart';

class DashboardRoleShell extends StatelessWidget {
  final DashboardRole role;

  const DashboardRoleShell({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    final data = DashboardData.mockForRole(role);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7FB),
      body: Stack(
        children: [
          const _PremiumBackground(),
          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                  sliver: SliverToBoxAdapter(
                    child: DashboardHeader(role: role),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  sliver: SliverToBoxAdapter(child: _buildRoleView(data)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleView(DashboardData data) {
    switch (role) {
      case DashboardRole.host:
        return HostDashboardView(data: data);
      case DashboardRole.owner:
        return OwnerDashboardView(data: data);
      case DashboardRole.ambassador:
        return AmbassadorDashboardView(data: data);
    }
  }
}

class _PremiumBackground extends StatelessWidget {
  const _PremiumBackground();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: -110,
          right: -90,
          child: Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppBrand.primary.withValues(alpha: 0.11),
            ),
          ),
        ),
        Positioned(
          left: -110,
          bottom: 90,
          child: Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppBrand.accent.withValues(alpha: 0.11),
            ),
          ),
        ),
      ],
    );
  }
}
