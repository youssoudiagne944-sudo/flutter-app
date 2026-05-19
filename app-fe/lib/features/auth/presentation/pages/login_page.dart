import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_brand.dart';
import '../../../../core/utils/auth_validators.dart';
import '../controllers/auth_controller.dart';

/// Pagina di accesso Affyliate.
/// Per ora usa il mock auth, quindi permette di testare il flusso
/// senza backend reale collegato.
///
/// Obiettivo UI:
/// - dare continuità con la register page
/// - mantenere look premium/business
/// - rendere chiaro che l'app è pensata per gestire partnership, QR e flussi B2B
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _rememberMe = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final isValid = _formKey.currentState?.validate() ?? false;

    if (!isValid) return;

    await ref
        .read(authControllerProvider.notifier)
        .login(
          email: _emailController.text,
          password: _passwordController.text,
        );

    if (!mounted) return;

    final authState = ref.read(authControllerProvider);

   if (authState.session != null) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Accesso effettuato correttamente.')),
  );

  // pendingRoleSlug è letto da AuthRoleLocalStore (secure storage) durante
  // il login, usando l'email come chiave. Viene salvato alla registrazione.
  // Fallback a 'owner' solo se l'account non ha un ruolo salvato localmente.
  final roleSlug = authState.pendingRoleSlug?.trim().isNotEmpty == true
      ? authState.pendingRoleSlug!
      : 'owner';

  context.go('/home/$roleSlug');
}

    if (authState.errorMessage != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(authState.errorMessage!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: AppBrand.background,
      body: SafeArea(
        child: Stack(
          children: [
            const _LoginBackground(),

            CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _LoginHeader(),

                            const SizedBox(height: 26),

                            _LoginCard(
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const _WelcomeBlock(),

                                    const SizedBox(height: 26),

                                    _AffyInput(
                                      controller: _emailController,
                                      label: 'Email',
                                      icon: Icons.mail_outline_rounded,
                                      keyboardType: TextInputType.emailAddress,
                                      validator: AuthValidators.validateEmail,
                                    ),

                                    const SizedBox(height: 16),

                                    _AffyInput(
                                      controller: _passwordController,
                                      label: 'Password',
                                      icon: Icons.lock_outline_rounded,
                                      obscureText: _obscurePassword,
                                      validator:
                                          AuthValidators.validatePassword,
                                      suffixIcon: IconButton(
                                        onPressed: () {
                                          setState(() {
                                            _obscurePassword =
                                                !_obscurePassword;
                                          });
                                        },
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_off_outlined
                                              : Icons.visibility_outlined,
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 14),

                                    Row(
                                      children: [
                                        InkWell(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          onTap: () {
                                            setState(() {
                                              _rememberMe = !_rememberMe;
                                            });
                                          },
                                          child: Row(
                                            children: [
                                              AnimatedContainer(
                                                duration: const Duration(
                                                  milliseconds: 180,
                                                ),
                                                width: 22,
                                                height: 22,
                                                decoration: BoxDecoration(
                                                  color: _rememberMe
                                                      ? AppBrand.primary
                                                      : Colors.transparent,
                                                  borderRadius:
                                                      BorderRadius.circular(7),
                                                  border: Border.all(
                                                    color: _rememberMe
                                                        ? AppBrand.primary
                                                        : AppBrand.border,
                                                  ),
                                                ),
                                                child: _rememberMe
                                                    ? const Icon(
                                                        Icons.check_rounded,
                                                        color: Colors.white,
                                                        size: 16,
                                                      )
                                                    : null,
                                              ),
                                              const SizedBox(width: 8),
                                              const Text(
                                                'Ricordami',
                                                style: TextStyle(
                                                  color: AppBrand.textSecondary,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const Spacer(),
                                        TextButton(
                                          onPressed: authState.isLoading
                                              ? null
                                              : () => context.go(
                                                  '/forgot-password',
                                                ),
                                          child: const Text(
                                            'Password dimenticata?',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 20),

                                    _GradientButton(
                                      text: 'Accedi',
                                      isLoading: authState.isLoading,
                                      onPressed: _submit,
                                    ),

                                    const SizedBox(height: 22),

                                    const _TrustStrip(),

                                    const SizedBox(height: 24),

                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Text(
                                          'Non hai un account?',
                                          style: TextStyle(
                                            color: AppBrand.textSecondary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: authState.isLoading
                                              ? null
                                              : () => context.go('/register'),
                                          child: const Text(
                                            'Registrati',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 18),

                            const _BottomNote(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LoginHeader extends StatelessWidget {
  const _LoginHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ShaderMask(
          shaderCallback: (bounds) {
            return AppBrand.primaryGradient.createShader(bounds);
          },
          child: const Text(
            'Affyliate',
            style: TextStyle(
              color: Colors.white,
              fontSize: 40,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.5,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'L’app migliore amica dell’impresa.',
          style: TextStyle(
            color: AppBrand.textSecondary,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
      ],
    );
  }
}

class _WelcomeBlock extends StatelessWidget {
  const _WelcomeBlock();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            gradient: AppBrand.primaryGradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppBrand.accentShadow,
          ),
          child: const Icon(
            Icons.auto_awesome_rounded,
            color: Colors.white,
            size: 29,
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Bentornato su Affyliate',
          style: TextStyle(
            color: AppBrand.textPrimary,
            fontWeight: FontWeight.w900,
            fontSize: 31,
            letterSpacing: -1,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Accedi alla tua cabina di regia: partnership, QR dinamici, promozioni, flussi e performance in un unico posto.',
          style: TextStyle(
            color: AppBrand.textSecondary,
            fontWeight: FontWeight.w600,
            height: 1.38,
            fontSize: 15,
          ),
        ),
      ],
    );
  }
}

class _LoginCard extends StatelessWidget {
  final Widget child;

  const _LoginCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.93),
        borderRadius: BorderRadius.circular(AppBrand.radiusXl),
        border: Border.all(color: Colors.white.withValues(alpha: 0.86)),
        boxShadow: AppBrand.softShadow,
      ),
      child: child,
    );
  }
}

class _AffyInput extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;

  const _AffyInput({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    this.suffixIcon,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      obscureText: obscureText,
      textInputAction: TextInputAction.next,
      style: const TextStyle(
        color: AppBrand.textPrimary,
        fontWeight: FontWeight.w800,
      ),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: AppBrand.surfaceSoft.withValues(alpha: 0.74),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppBrand.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppBrand.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppBrand.primary, width: 1.7),
        ),
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  final String text;
  final bool isLoading;
  final VoidCallback onPressed;

  const _GradientButton({
    required this.text,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: AppBrand.primaryGradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppBrand.accentShadow,
      ),
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                text,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
      ),
    );
  }
}

class _TrustStrip extends StatelessWidget {
  const _TrustStrip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppBrand.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        children: [
          Icon(Icons.shield_outlined, color: AppBrand.primary),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Accesso protetto. La sessione verrà gestita tramite token sicuri e backend dedicato.',
              style: TextStyle(
                color: AppBrand.textPrimary,
                fontWeight: FontWeight.w700,
                height: 1.32,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomNote extends StatelessWidget {
  const _BottomNote();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Affyliate Business App — Owner, Host e Ambassador',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: AppBrand.textSecondary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _LoginBackground extends StatelessWidget {
  const _LoginBackground();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: -150,
          right: -120,
          child: _Glow(
            size: 310,
            color: AppBrand.primary.withValues(alpha: 0.18),
          ),
        ),
        Positioned(
          top: 260,
          left: -160,
          child: _Glow(
            size: 270,
            color: AppBrand.accent.withValues(alpha: 0.13),
          ),
        ),
        Positioned(
          bottom: -160,
          right: -130,
          child: _Glow(
            size: 330,
            color: AppBrand.primaryDark.withValues(alpha: 0.13),
          ),
        ),
      ],
    );
  }
}

class _Glow extends StatelessWidget {
  final double size;
  final Color color;

  const _Glow({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
