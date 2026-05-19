enum DashboardRole {
  host,
  owner,
  ambassador;

  static DashboardRole fromSlug(String? raw) {
    final value = (raw ?? '').toLowerCase();

    if (value.contains('host')) {
      return DashboardRole.host;
    }

    if (value.contains('ambassador')) {
      return DashboardRole.ambassador;
    }

    return DashboardRole.owner;
  }

  String get slug {
    switch (this) {
      case DashboardRole.host:
        return 'host';
      case DashboardRole.owner:
        return 'owner';
      case DashboardRole.ambassador:
        return 'ambassador';
    }
  }

  String get label {
    switch (this) {
      case DashboardRole.host:
        return 'Host';
      case DashboardRole.owner:
        return 'Owner';
      case DashboardRole.ambassador:
        return 'Ambassador';
    }
  }
}
