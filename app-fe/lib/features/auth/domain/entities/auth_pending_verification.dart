class AuthPendingVerification {
  final String emailAddress;
  final String? clerkSignUpId; // ← aggiunto

  const AuthPendingVerification({
    required this.emailAddress,
    this.clerkSignUpId,
  });
}
