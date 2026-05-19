import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_brand.dart';
import '../controllers/host_controller.dart';
import 'dashboard_balance_card.dart';
import 'dashboard_quick_actions.dart';
import 'dashboard_recent_activity.dart';
import 'dashboard_stat_card.dart';
import 'host_qr_section.dart';
import 'host_subordinates_section.dart';

class HostDashboardView extends ConsumerWidget {
  const HostDashboardView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hostState = ref.watch(hostControllerProvider);

    // Mentre i dati arrivano dal backend mostra uno skeleton loader.
    if (hostState.isLoading) {
      return const _HostLoadingSkeleton();
    }

    // Errore fatale — nessun dato disponibile.
    if (hostState.data == null) {
      return _HostErrorState(
        message: hostState.errorMessage ??
            'Impossibile caricare la dashboard.',
        onRetry: () => ref.read(hostControllerProvider.notifier).load(),
      );
    }

    final data = hostState.data!;
    final dashboardData = data.toDashboardData();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        // ── Balance card ───────────────────────────────────────────────────
        DashboardBalanceCard(data: dashboardData),
        const SizedBox(height: 18),

        // ── Quick actions ──────────────────────────────────────────────────
        DashboardQuickActions(actions: dashboardData.quickActions),
        const SizedBox(height: 22),

        // ── Statistiche ────────────────────────────────────────────────────
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.98,
          children: [
            DashboardStatCard(
              stat: dashboardData.stats[0],
              icon: Icons.handshake_rounded,
            ),
            DashboardStatCard(
              stat: dashboardData.stats[1],
              icon: Icons.qr_code_2_rounded,
            ),
            DashboardStatCard(
              stat: dashboardData.stats[2],
              icon: Icons.groups_rounded,
            ),
            DashboardStatCard(
              stat: dashboardData.stats[3],
              icon: Icons.trending_up_rounded,
            ),
          ],
        ),
        const SizedBox(height: 22),

        // ── Banner errore non fatale ────────────────────────────────────────
        if (hostState.errorMessage != null) ...[
          _ErrorBanner(message: hostState.errorMessage!),
          const SizedBox(height: 14),
        ],

        // ── Staff ──────────────────────────────────────────────────────────
        const HostSubordinatesSection(),
        const SizedBox(height: 18),

        // ── QR Code ────────────────────────────────────────────────────────
        const HostQrSection(),
        const SizedBox(height: 22),

        // ── Attività recenti ───────────────────────────────────────────────
        DashboardRecentActivity(activities: dashboardData.activities),
        const SizedBox(height: 8),
      ],
    );
  }
}

// ─── LOADING SKELETON ─────────────────────────────────────────────────────────

class _HostLoadingSkeleton extends StatelessWidget {
  const _HostLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _SkeletonBox(height: 220, borderRadius: 30),
        const SizedBox(height: 18),
        _SkeletonBox(height: 88, borderRadius: 22),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(child: _SkeletonBox(height: 130, borderRadius: 26)),
            const SizedBox(width: 12),
            Expanded(child: _SkeletonBox(height: 130, borderRadius: 26)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _SkeletonBox(height: 130, borderRadius: 26)),
            const SizedBox(width: 12),
            Expanded(child: _SkeletonBox(height: 130, borderRadius: 26)),
          ],
        ),
        const SizedBox(height: 22),
        _SkeletonBox(height: 180, borderRadius: 28),
        const SizedBox(height: 18),
        _SkeletonBox(height: 180, borderRadius: 28),
      ],
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  final double height;
  final double borderRadius;

  const _SkeletonBox({required this.height, required this.borderRadius});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppBrand.border,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

// ─── ERRORE FATALE ────────────────────────────────────────────────────────────

class _HostErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _HostErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppBrand.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: AppBrand.danger.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.wifi_off_rounded,
              color: AppBrand.danger,
              size: 26,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppBrand.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text(
              'Riprova',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppBrand.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── BANNER ERRORE NON FATALE ─────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppBrand.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppBrand.danger.withValues(alpha: 0.20)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppBrand.danger,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppBrand.danger,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}