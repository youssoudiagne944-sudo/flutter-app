import 'package:flutter/material.dart';

import '../../domain/dashboard_role.dart';
import '../widgets/dashboard_role_shell.dart';

class DashboardPage extends StatelessWidget {
  final String roleSlug;

  const DashboardPage({super.key, required this.roleSlug});

  @override
  Widget build(BuildContext context) {
    final role = DashboardRole.fromSlug(roleSlug);
    return DashboardRoleShell(role: role);
  }
}
