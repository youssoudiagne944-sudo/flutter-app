class AffyliateApiEndpoints {
  AffyliateApiEndpoints._();

  static const String apiOrigin = String.fromEnvironment(
    'AFFYLIATE_API_ORIGIN',
    defaultValue: 'https://api.affyliate.com',
  );
  static const String ariaOrigin = String.fromEnvironment(
    'AFFYLIATE_ARIA_ORIGIN',
    defaultValue: 'https://aria.affyliate.com',
  );

  static const String apiBaseUrl = '$apiOrigin/api/v1';
  static const String ariaBaseUrl = '$ariaOrigin/api/v1';

  // Auth / user
  static const String me = '$apiBaseUrl/auth/me';

  // Partnership / ARIA
  static const String ariaPartnershipDiscover =
      '$ariaBaseUrl/partnerships/discover';
  static const String ariaPartnershipSearch =
      '$ariaBaseUrl/partnerships/search';

  // Collaborazioni
  static const String collaborationRequests =
      '$apiBaseUrl/collaborations/requests';
  static const String collaborationAgreements =
      '$apiBaseUrl/collaborations/agreements';

  // Offerte commerciali Receiver -> Sender
  static const String collaborationOffers = '$apiBaseUrl/collaboration-offers';

  // QR / scansioni
  static const String confirmQrScan = '$apiBaseUrl/qr/scans/confirm';
  static const String scanHistory = '$apiBaseUrl/qr/scans/history';
  // Pagamenti / Stripe
  static const String paymentSummary = '$apiBaseUrl/payments/summary';
  static const String paymentMovements = '$apiBaseUrl/payments/movements';
  static const String stripeCheckoutSession =
      '$apiBaseUrl/payments/stripe/checkout-session';
  static const String stripeBillingPortal =
      '$apiBaseUrl/payments/stripe/billing-portal';
  // Storico / audit trail app
  static const String activityTimeline = '$apiBaseUrl/activity/timeline';
  static const String activityOffers = '$apiBaseUrl/activity/offers';
  static const String activityScans = '$apiBaseUrl/activity/scans';
  static const String activityCollaborations =
      '$apiBaseUrl/activity/collaborations';
  static const String activityPayments = '$apiBaseUrl/activity/payments';
  // Nexus / IA operativa
  static const String nexusAdvisor = '$ariaBaseUrl/nexus/advisor';
  // Economic identity / digital business badge
  static const String economicIdentity = '$apiBaseUrl/economic-identity/me';
  static const String economicIdentityCreateAffy =
      '$apiBaseUrl/economic-identity/create-affy';
  static const String economicIdentityHub = '$apiBaseUrl/economic-identity/hub';
  static const String economicIdentitySignals =
      '$apiBaseUrl/economic-identity/signals';

  // Promotions backend module
  static const String promotionTemplates = '$apiBaseUrl/promotions/templates';
  static const String promotionTemplateTags =
      '$apiBaseUrl/promotions/templates/tags';
  static const String promotionInstances = '$apiBaseUrl/promotions/instances';
  static const String promotionOffers = '$apiBaseUrl/promotions/offers';
  static const String promotionOffersReorder =
      '$apiBaseUrl/promotions/offers/reorder';
  static const String promotionNegotiations =
      '$apiBaseUrl/promotions/negotiations';
  static const String promotionTerminationRequests =
      '$apiBaseUrl/promotions/termination-requests';
  static const String bookingSupports = '$apiBaseUrl/booking-supports';

  static String promotionTemplateById(String templateId) =>
      '$promotionTemplates/$templateId';
  static String promotionInstanceById(String instanceId) =>
      '$promotionInstances/$instanceId';
  static String promotionInstanceStatus(String instanceId) =>
      '$promotionInstances/$instanceId/status';
  static String promotionInstanceWindow(String instanceId) =>
      '$promotionInstances/$instanceId/window';
  static String promotionOfferById(String offerId) =>
      '$promotionOffers/$offerId';
  static String promotionNegotiationById(String negotiationId) =>
      '$promotionNegotiations/$negotiationId';
  static String promotionNegotiationRounds(String negotiationId) =>
      '$promotionNegotiations/$negotiationId/rounds';
  static String promotionNegotiationAccept(String negotiationId) =>
      '$promotionNegotiations/$negotiationId/accept';
  static String promotionNegotiationReject(String negotiationId) =>
      '$promotionNegotiations/$negotiationId/reject';
  static String bookingSupportById(String supportId) =>
      '$bookingSupports/$supportId';
  static String bookingSupportStats(String supportId) =>
      '$bookingSupports/$supportId/stats';
  static String promotionQrResolve(String code) => '$apiBaseUrl/q/$code';
  static String promotionLinkResolve(String slug) => '$apiBaseUrl/l/$slug';
  static String hubOffer(String offerId) => '$apiBaseUrl/hub/offers/$offerId';
}
