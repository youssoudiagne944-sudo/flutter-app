import 'dashboard_role.dart';

class DashboardData {
  final DashboardRole role;

  /// In futuro questo valore arriverà dal backend.
  final double balance;

  /// In futuro arriveranno da endpoint analytics / dashboard.
  final double currentMonthRevenue;
  final int referredClients;
  final double conversionRate;

  final List<DashboardQuickActionData> quickActions;
  final List<DashboardStatData> stats;
  final List<DashboardActivityData> activities;

  const DashboardData({
    required this.role,
    required this.balance,
    required this.currentMonthRevenue,
    required this.referredClients,
    required this.conversionRate,
    required this.quickActions,
    required this.stats,
    required this.activities,
  });

  factory DashboardData.mockForRole(DashboardRole role) {
    switch (role) {
      case DashboardRole.host:
        return DashboardData(
          role: role,
          balance: 1240,
          currentMonthRevenue: 860,
          referredClients: 286,
          conversionRate: 31,
          quickActions: const [
            DashboardQuickActionData('Crea QR', 'qr'),
            DashboardQuickActionData('Partner', 'partner'),
            DashboardQuickActionData('Entrate', 'earnings'),
            DashboardQuickActionData('Dettagli', 'details'),
          ],
          stats: const [
            DashboardStatData(
              title: 'Partner attivi',
              value: '18',
              caption: 'Collaborazioni disponibili',
            ),
            DashboardStatData(
              title: 'QR attivi',
              value: '42',
              caption: 'Codici pronti all’uso',
            ),
            DashboardStatData(
              title: 'Clienti inviati',
              value: '286',
              caption: 'Flusso totale generato',
            ),
            DashboardStatData(
              title: 'Tasso conversione',
              value: '31%',
              caption: 'Performance rete locale',
            ),
          ],
          activities: const [
            DashboardActivityData(
              title: 'Cliente inviato a Ristorante Etna',
              subtitle: 'Commissione maturata',
              amount: '+ €12,00',
            ),
            DashboardActivityData(
              title: 'QR camera 204 scansionato',
              subtitle: 'Offerta partner visualizzata',
              amount: 'Nuovo',
            ),
            DashboardActivityData(
              title: 'Collaborazione attivata',
              subtitle: 'Tour Taormina Experience',
              amount: 'Attiva',
            ),
          ],
        );

      case DashboardRole.owner:
        return DashboardData(
          role: role,
          balance: 3920,
          currentMonthRevenue: 1480,
          referredClients: 164,
          conversionRate: 24,
          quickActions: const [
            DashboardQuickActionData('Offerte', 'offers'),
            DashboardQuickActionData('Collaborazioni', 'collabs'),
            DashboardQuickActionData('Entrate', 'earnings'),
            DashboardQuickActionData('Report', 'reports'),
          ],
          stats: const [
            DashboardStatData(
              title: 'Clienti ricevuti',
              value: '164',
              caption: 'Da rete Affyliate',
            ),
            DashboardStatData(
              title: 'Promozioni attive',
              value: '7',
              caption: 'Offerte visibili',
            ),
            DashboardStatData(
              title: 'Partner collegati',
              value: '22',
              caption: 'Network operativo',
            ),
            DashboardStatData(
              title: 'Conversione',
              value: '24%',
              caption: 'Visite diventate clienti',
            ),
          ],
          activities: const [
            DashboardActivityData(
              title: 'Nuovo cliente ricevuto',
              subtitle: 'Provenienza: Affy House',
              amount: '+1',
            ),
            DashboardActivityData(
              title: 'Promo “Cena Experience” attivata',
              subtitle: 'Visibile in 4 strutture',
              amount: 'Live',
            ),
            DashboardActivityData(
              title: 'Nuova collaborazione proposta',
              subtitle: 'Hotel Riviera',
              amount: 'Da valutare',
            ),
          ],
        );

      case DashboardRole.ambassador:
        return DashboardData(
          role: role,
          balance: 680,
          currentMonthRevenue: 310,
          referredClients: 91,
          conversionRate: 19,
          quickActions: const [
            DashboardQuickActionData('Link', 'links'),
            DashboardQuickActionData('Campagne', 'campaigns'),
            DashboardQuickActionData('Entrate', 'earnings'),
            DashboardQuickActionData('Profilo', 'profile'),
          ],
          stats: const [
            DashboardStatData(
              title: 'Clienti generati',
              value: '91',
              caption: 'Invii registrati',
            ),
            DashboardStatData(
              title: 'Campagne attive',
              value: '5',
              caption: 'Flussi in corso',
            ),
            DashboardStatData(
              title: 'Partner',
              value: '12',
              caption: 'Attività promosse',
            ),
            DashboardStatData(
              title: 'Conversione',
              value: '19%',
              caption: 'Performance media',
            ),
          ],
          activities: const [
            DashboardActivityData(
              title: 'Referral convertito',
              subtitle: 'Cliente entrato nel circuito',
              amount: '+ €8,00',
            ),
            DashboardActivityData(
              title: 'Nuova campagna disponibile',
              subtitle: 'Food & nightlife Catania',
              amount: 'Apri',
            ),
            DashboardActivityData(
              title: 'Bonus soglia raggiunto',
              subtitle: 'Obiettivo mensile superato',
              amount: '+ €25',
            ),
          ],
        );
    }
  }
}

class DashboardQuickActionData {
  final String label;
  final String actionKey;

  const DashboardQuickActionData(this.label, this.actionKey);
}

class DashboardStatData {
  final String title;
  final String value;
  final String caption;

  const DashboardStatData({
    required this.title,
    required this.value,
    required this.caption,
  });
}

class DashboardActivityData {
  final String title;
  final String subtitle;
  final String amount;

  const DashboardActivityData({
    required this.title,
    required this.subtitle,
    required this.amount,
  });

  factory DashboardActivityData.fromJson(Map<String, dynamic> json) {
    return DashboardActivityData(
      title: json['title'] as String,
      subtitle: json['subtitle'] as String,
      amount: json['amount'] as String,
    );
  }
}
