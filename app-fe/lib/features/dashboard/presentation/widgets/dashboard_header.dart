import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_brand.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/dashboard_role.dart';

class DashboardHeader extends ConsumerWidget {
  final DashboardRole role;

  const DashboardHeader({super.key, required this.role});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShaderMask(
                shaderCallback: (bounds) {
                  return const LinearGradient(
                    colors: [Color(0xFF6C63FF), Color(0xFF12C9C9)],
                  ).createShader(bounds);
                },
                child: const Text(
                  'Affyliate',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.4,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "L'app migliore amica dell'impresa.",
                style: TextStyle(
                  color: AppBrand.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppBrand.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppBrand.primary.withValues(alpha: 0.14),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.dashboard_customize_rounded,
                      size: 15,
                      color: AppBrand.primary,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'Dashboard · ${role.label}',
                      style: const TextStyle(
                        color: AppBrand.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        IconButton(
          tooltip: 'Esci',
          onPressed: () async {
            await ref.read(authControllerProvider.notifier).logout();

            if (!context.mounted) return;

            context.go('/intro');
          },
          icon: const Icon(Icons.logout_rounded),
          color: AppBrand.textPrimary,
        ),
      ],
    );
  }
}
