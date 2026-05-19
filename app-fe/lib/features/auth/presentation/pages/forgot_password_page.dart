import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_brand.dart';
import '../../../../core/utils/auth_validators.dart';
import '../controllers/auth_controller.dart';

/// Pagina recupero password.
/// Per ora lavora con il mock auth, ma il flusso è già pronto:
/// email -> controller -> usecase -> repository -> datasource.
///
/// Nota UI:
/// questa schermata mantiene la stessa identità visiva di login/register
/// per dare continuità al flusso auth.
class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _newPasswordController = TextEditingController();

  bool _emailSent = false;
  bool _resetCompleted = false;
  bool _obscureNewPassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  void _goBackToLogin() {
    context.go('/login');
  }

  Future<void> _submit() async {
    final isValid = _formKey.currentState?.validate() ?? false;

    if (!isValid) return;

    await ref
        .read(authControllerProvider.notifier)
        .forgotPassword(email: _emailController.text);

    if (!mounted) return;

    final authState = ref.read(authControllerProvider);

    if (authState.resetPasswordEmailSent) {
      setState(() {
        _emailSent = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email di recupero inviata.')),
      );
    }

    if (authState.errorMessage != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(authState.errorMessage!)));
    }
  }

  Future<void> _submitReset() async {
    final code = _codeController.text.trim();
    final newPassword = _newPasswordController.text;

    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Inserisci il codice ricevuto via email.'),
        ),
      );
      return;
    }

    final passwordError = AuthValidators.validatePassword(newPassword);
    if (passwordError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(passwordError)));
      return;
    }

    await ref
        .read(authControllerProvider.notifier)
        .resetPassword(code: code, newPassword: newPassword);

    if (!mounted) return;

    final authState = ref.read(authControllerProvider);

    if (authState.errorMessage == null) {
      setState(() {
        _resetCompleted = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password aggiornata con successo.')),
      );
    } else {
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
            const _ForgotBackground(),

            CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _TopBackButton(onTap: _goBackToLogin),

                            const SizedBox(height: 22),

                            const _ForgotHeader(),

                            const SizedBox(height: 26),

                            _ForgotCard(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 260),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeOutCubic,
                                child: _resetCompleted
                                    ? _SuccessContent(
                                        email: _emailController.text.trim(),
                                        onBackToLogin: _goBackToLogin,
                                      )
                                    : _emailSent
                                    ? _ResetPasswordContent(
                                        codeController: _codeController,
                                        passwordController:
                                            _newPasswordController,
                                        obscurePassword: _obscureNewPassword,
                                        isLoading: authState.isLoading,
                                        onTogglePassword: () {
                                          setState(() {
                                            _obscureNewPassword =
                                                !_obscureNewPassword;
                                          });
                                        },
                                        onSubmit: _submitReset,
                                        onBackToLogin: _goBackToLogin,
                                      )
                                    : Form(
                                        key: _formKey,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const _IntroBlock(),

                                            const SizedBox(height: 26),

                                            _AffyInput(
                                              controller: _emailController,
                                              label: 'Email account',
                                              icon: Icons.mail_outline_rounded,
                                              keyboardType:
                                                  TextInputType.emailAddress,
                                              validator:
                                                  AuthValidators.validateEmail,
                                            ),

                                            const SizedBox(height: 18),

                                            _GradientButton(
                                              text: 'Invia codice di recupero',
                                              isLoading: authState.isLoading,
                                              onPressed: _submit,
                                            ),

                                            const SizedBox(height: 22),

                                            const _InfoStrip(
                                              icon: Icons.lock_reset_rounded,
                                              text:
                                                  'Ti invieremo un codice OTP via email. Nel passaggio successivo potrai scegliere una nuova password.',
                                            ),

                                            const SizedBox(height: 24),

                                            Center(
                                              child: TextButton.icon(
                                                onPressed: authState.isLoading
                                                    ? null
                                                    : _goBackToLogin,
                                                icon: const Icon(
                                                  Icons.arrow_back_rounded,
                                                ),
                                                label: const Text(
                                                  'Torna al login',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                              ),
                            ),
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

class _ResetPasswordContent extends StatelessWidget {
  final TextEditingController codeController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final bool isLoading;
  final VoidCallback onTogglePassword;
  final VoidCallback onSubmit;
  final VoidCallback onBackToLogin;

  const _ResetPasswordContent({
    required this.codeController,
    required this.passwordController,
    required this.obscurePassword,
    required this.isLoading,
    required this.onTogglePassword,
    required this.onSubmit,
    required this.onBackToLogin,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('reset-password-step'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _IntroBlock(
          title: 'Codice ricevuto?',
          subtitle:
              'Inseriscilo qui sotto e scegli una nuova password sicura per rientrare nel tuo account.',
        ),

        const SizedBox(height: 26),

        _AffyInput(
          controller: codeController,
          label: 'Codice di recupero',
          icon: Icons.password_rounded,
          keyboardType: TextInputType.number,
          validator: (value) {
            final cleaned = value?.trim() ?? '';
            if (cleaned.isEmpty) {
              return 'Inserisci il codice ricevuto via email.';
            }
            if (cleaned.length < 4) {
              return 'Codice troppo corto.';
            }
            return null;
          },
        ),

        const SizedBox(height: 16),

        _AffyInput(
          controller: passwordController,
          label: 'Nuova password',
          icon: Icons.lock_outline_rounded,
          obscureText: obscurePassword,
          validator: AuthValidators.validatePassword,
          suffixIcon: IconButton(
            onPressed: onTogglePassword,
            icon: Icon(
              obscurePassword
                  ? Icons.visibility_off_rounded
                  : Icons.visibility_rounded,
            ),
          ),
        ),

        const SizedBox(height: 18),

        _GradientButton(
          text: 'Reimposta password',
          isLoading: isLoading,
          onPressed: onSubmit,
        ),

        const SizedBox(height: 22),

        const _InfoStrip(
          icon: Icons.verified_user_rounded,
          text:
              'Il codice è temporaneo. Se è scaduto, torna indietro e richiedine uno nuovo.',
        ),

        const SizedBox(height: 20),

        Center(
          child: TextButton.icon(
            onPressed: isLoading ? null : onBackToLogin,
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text(
              'Torna al login',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ),
      ],
    );
  }
}

class _TopBackButton extends StatelessWidget {
  final VoidCallback onTap;

  const _TopBackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.86)),
            boxShadow: AppBrand.softShadow,
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.arrow_back_rounded,
                size: 20,
                color: AppBrand.textPrimary,
              ),
              SizedBox(width: 8),
              Text(
                'Torna al login',
                style: TextStyle(
                  color: AppBrand.textPrimary,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ForgotHeader extends StatelessWidget {
  const _ForgotHeader();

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
          'Recupera l’accesso alla tua cabina di regia.',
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

class _IntroBlock extends StatelessWidget {
  final String title;
  final String subtitle;

  const _IntroBlock({
    this.title = 'Nessun problema, succede.',
    this.subtitle =
        'Inserisci l’email collegata al tuo account. Ti guideremo nel recupero in modo rapido e sicuro.',
  });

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
          child: const Icon(Icons.key_rounded, color: Colors.white, size: 29),
        ),
        const SizedBox(height: 20),
        const Text(
          'Nessun problema, succede.',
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
          'Inserisci l’email collegata al tuo account. Ti guideremo nel recupero in modo rapido e sicuro.',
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

class _SuccessContent extends StatelessWidget {
  final String email;
  final VoidCallback onBackToLogin;

  const _SuccessContent({required this.email, required this.onBackToLogin});

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('success'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            color: AppBrand.success.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Icon(
            Icons.mark_email_read_rounded,
            color: AppBrand.success,
            size: 34,
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Controlla la tua email',
          style: TextStyle(
            color: AppBrand.textPrimary,
            fontWeight: FontWeight.w900,
            fontSize: 31,
            letterSpacing: -1,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          email.isEmpty
              ? 'Ti abbiamo inviato le istruzioni per recuperare l’account.'
              : 'Abbiamo inviato le istruzioni a $email.',
          style: const TextStyle(
            color: AppBrand.textSecondary,
            fontWeight: FontWeight.w600,
            height: 1.38,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 24),
        const _ChecklistItem(text: 'Apri la mail ricevuta da Affyliate'),
        const _ChecklistItem(
          text: 'Inserisci il codice OTP ricevuto via email',
        ),
        const _ChecklistItem(text: 'Rientra nell’app con le nuove credenziali'),
        const SizedBox(height: 26),
        _GradientButton(
          text: 'Torna al login',
          isLoading: false,
          onPressed: onBackToLogin,
        ),
      ],
    );
  }
}

class _ChecklistItem extends StatelessWidget {
  final String text;

  const _ChecklistItem({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: AppBrand.success.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: AppBrand.success,
              size: 17,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppBrand.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ForgotCard extends StatelessWidget {
  final Widget child;

  const _ForgotCard({required this.child});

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
  final String? Function(String?)? validator;
  final bool obscureText;
  final Widget? suffixIcon;

  const _AffyInput({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.obscureText = false,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.done,
      style: const TextStyle(
        color: AppBrand.textPrimary,
        fontWeight: FontWeight.w800,
      ),
      decoration: InputDecoration(
        suffixIcon: suffixIcon,
        labelText: label,
        prefixIcon: Icon(icon),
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

class _InfoStrip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoStrip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppBrand.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppBrand.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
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

class _ForgotBackground extends StatelessWidget {
  const _ForgotBackground();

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
