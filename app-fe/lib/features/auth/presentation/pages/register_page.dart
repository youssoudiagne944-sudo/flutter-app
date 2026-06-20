import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_brand.dart';
import '../../../../core/utils/auth_validators.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/company_registration_payload.dart';
import '../controllers/auth_controller.dart';

/// Register page premium di Affyliate.
/// Struttura a step per evitare una pagina lunghissima e per rendere
/// l'onboarding più chiaro:
///
/// 1. Ruolo account
/// 2. Dati aziendali
/// 3. Dati referente
/// 4. Verifica identità + sicurezza
///
/// Nota tecnica:
/// Clerk gestisce l'autenticazione e l'invio OTP.
/// I dati applicativi completi restano raccolti lato UI e saranno inviati
/// al backend Affyliate quando collegheremo il payload definitivo.
class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _businessFormKey = GlobalKey<FormState>();
  final _referentFormKey = GlobalKey<FormState>();
  final _securityFormKey = GlobalKey<FormState>();

  /// Dati attività — schema globale.
  final _companyNameController = TextEditingController();
  final _cityController = TextEditingController();
  final _businessAddressController = TextEditingController();
  final _businessPhoneController = TextEditingController();
  final _businessEmailController = TextEditingController();
  final _websiteController = TextEditingController();
  final _taxIdController = TextEditingController();

  /// Dati referente.
  final _fullNameController = TextEditingController();
  final _referentRoleController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();

  /// Sicurezza.
  final _passwordController = TextEditingController();

  int _currentStep = 0;
  int _businessFlowStep = 0;

  static const int _businessFlowTotalSteps = 5;

  final ScrollController _registerScrollController = ScrollController();
  bool _obscurePassword = true;
  bool _documentVerificationSelected = false;
  String? _serverPasswordError;
  UserRole _selectedRole = UserRole.owner;

  String _selectedCountryCode = 'IT';
  String _selectedBusinessType = 'hotel';

  static const int _totalSteps = 4;

  static const List<Map<String, String>> _countryOptions = [
    {'code': 'IT', 'label': 'Italia'},
    {'code': 'ES', 'label': 'Spagna'},
    {'code': 'FR', 'label': 'Francia'},
    {'code': 'DE', 'label': 'Germania'},
    {'code': 'PT', 'label': 'Portogallo'},
    {'code': 'GR', 'label': 'Grecia'},
    {'code': 'NL', 'label': 'Paesi Bassi'},
    {'code': 'GB', 'label': 'Regno Unito'},
    {'code': 'US', 'label': 'Stati Uniti'},
    {'code': 'OTHER', 'label': 'Altro Paese'},
  ];

  static const List<Map<String, String>> _businessTypeOptions = [
    {'code': 'hotel', 'label': 'Hotel / struttura ricettiva'},
    {'code': 'restaurant', 'label': 'Ristorante'},
    {'code': 'bar_club', 'label': 'Bar / locale / club'},
    {'code': 'tour_experience', 'label': 'Tour / esperienza'},
    {'code': 'mobility', 'label': 'Noleggio / trasporti'},
    {'code': 'wellness', 'label': 'Wellness / spa / palestra'},
    {'code': 'retail', 'label': 'Retail / negozio'},
    {'code': 'other', 'label': 'Altro'},
  ];

  static const Map<String, String> _taxIdLabels = {
    'IT': 'Partita IVA',
    'ES': 'NIF',
    'FR': 'Numéro SIRET',
    'DE': 'Steuernummer',
    'PT': 'NIPC',
    'GR': 'AFM / VAT number',
    'NL': 'KVK / BTW-id',
    'GB': 'Company Number',
    'US': 'EIN',
    'OTHER': 'Tax identification number',
  };

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_onPasswordChanged);
  }

  void _onPasswordChanged() {
    // Aggiorna checklist live e rimuove eventuale errore server
    // appena l'utente cambia password.
    if (!mounted) return;

    setState(() {
      _serverPasswordError = null;
    });
  }

  @override
  void dispose() {
    _companyNameController.dispose();
    _cityController.dispose();
    _businessAddressController.dispose();
    _businessPhoneController.dispose();
    _businessEmailController.dispose();
    _websiteController.dispose();
    _taxIdController.dispose();

    _fullNameController.dispose();
    _referentRoleController.dispose();
    _emailController.dispose();
    _phoneController.dispose();

    _passwordController.removeListener(_onPasswordChanged);
    _passwordController.dispose();
    _registerScrollController.dispose();

    super.dispose();
  }

  void _scrollRegistrationToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_registerScrollController.hasClients) return;

      _registerScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    });
  }

  bool _validateCurrentStep() {
    if (_currentStep == 1) {
      return _businessFormKey.currentState?.validate() ?? false;
    }

    if (_currentStep == 2) {
      return _referentFormKey.currentState?.validate() ?? false;
    }

    if (_currentStep == 3) {
      final securityValid = _securityFormKey.currentState?.validate() ?? false;

      if (!_documentVerificationSelected) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Seleziona una modalità di verifica identità.'),
          ),
        );

        return false;
      }

      return securityValid;
    }

    return true;
  }

  void _nextStep() {
    if (!_validateCurrentStep()) return;

    // Step 2: wizard interno dei dati attività.
    if (_currentStep == 1 && _businessFlowStep < _businessFlowTotalSteps - 1) {
      setState(() {
        _businessFlowStep++;
      });

      _scrollRegistrationToTop();
      return;
    }

    if (_currentStep == _totalSteps - 1) {
      _submit();
      return;
    }

    setState(() {
      _currentStep++;
    });

    _scrollRegistrationToTop();
  }

  void _previousStep() {
    // Step 2: prima torniamo indietro nel wizard interno.
    if (_currentStep == 1 && _businessFlowStep > 0) {
      setState(() {
        _businessFlowStep--;
      });

      _scrollRegistrationToTop();
      return;
    }

    if (_currentStep == 0) return;

    setState(() {
      _currentStep--;
    });

    _scrollRegistrationToTop();
  }

  Future<void> _submit() async {
    debugPrint('>>> _submit chiamato');

    setState(() {
      _serverPasswordError = null;
    });

    // Gli step precedenti sono già stati validati quando l'utente
    // ha premuto Continua. Qui controlliamo solo lo step finale.
    final securityValid = _securityFormKey.currentState?.validate() ?? false;

    debugPrint(
      'security: $securityValid | document: $_documentVerificationSelected',
    );

    if (!securityValid) return;

    if (!_documentVerificationSelected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Seleziona una modalità di verifica identità.'),
        ),
      );
      return;
    }

    await ref
        .read(authControllerProvider.notifier)
        .register(
          fullName: _fullNameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          phone: _phoneController.text.trim(),
          role: _selectedRole,
          companyPayload: CompanyRegistrationPayload(
            selectedRole: _selectedRole,
            businessName: _companyNameController.text.trim(),
            businessType: _selectedBusinessType,
            countryCode: _selectedCountryCode,
            city: _cityController.text.trim(),
            address: _businessAddressController.text.trim(),
            businessPhone: _businessPhoneController.text.trim(),
            businessEmail: _businessEmailController.text.trim(),
            website: _websiteController.text.trim(),
            taxId: _taxIdController.text.trim(),
            taxIdLabel: _taxIdLabelForSelectedCountry(),
            fullName: _fullNameController.text.trim(),
            referentRole: _referentRoleController.text.trim(),
            email: _emailController.text.trim(),
            phone: _phoneController.text.trim(),
            documentVerificationSelected: _documentVerificationSelected,
          ),
        );

    if (!mounted) return;

    final authState = ref.read(authControllerProvider);

    debugPrint('pending: ${authState.pendingVerification?.emailAddress}');
    debugPrint('error: ${authState.errorMessage}');

    if (authState.pendingVerification != null) {
      context.go('/verify-email');
      return;
    }

    final error = authState.errorMessage;
    if (error != null) {
      final lower = error.toLowerCase();

      if (lower.contains('password') ||
          lower.contains('compromessa') ||
          lower.contains('violazioni')) {
        setState(() {
          _serverPasswordError = error;
        });

        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: AppBrand.background,
      body: SafeArea(
        child: Stack(
          children: [
            const _AffyliateBackground(),

            CustomScrollView(
              controller: _registerScrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    22,
                    20,
                    160 + MediaQuery.of(context).viewInsets.bottom,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _RegisterHeader(
                              currentStep: _currentStep,
                              totalSteps: _totalSteps,
                            ),

                            const SizedBox(height: 22),

                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 260),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeOutCubic,
                              child: KeyedSubtree(
                                key: ValueKey(_currentStep),
                                child: _currentStepWidget(),
                              ),
                            ),

                            const SizedBox(height: 18),

                            Center(
                              child: TextButton(
                                onPressed: authState.isLoading
                                    ? null
                                    : () => context.go('/login'),
                                child: const Text(
                                  'Hai già un account? Accedi',
                                  style: TextStyle(fontWeight: FontWeight.w800),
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

            Positioned(
              left: 20,
              right: 20,
              bottom: 18 + MediaQuery.of(context).viewInsets.bottom,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: _BottomActions(
                    currentStep: _currentStep,
                    isLoading: authState.isLoading,
                    onBack: _previousStep,
                    onNext: _nextStep,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _currentStepWidget() {
    switch (_currentStep) {
      case 0:
        return _roleStep();
      case 1:
        return _businessStep();
      case 2:
        return _referentStep();
      case 3:
        return _securityStep();
      default:
        return _roleStep();
    }
  }

  Widget _roleStep() {
    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _StepLabel(text: 'Step 1'),
          const SizedBox(height: 10),
          const _StepTitle('Scegli il profilo Affyliate'),
          const SizedBox(height: 8),
          const _StepSubtitle(
            'Il ruolo iniziale ci permette di configurare dashboard, permessi e flusso operativo.',
          ),
          const SizedBox(height: 22),

          _RoleCard(
            title: 'Owner',
            description:
                'Ho un’attività: voglio ricevere clienti e, quando posso, mandarne ad altri guadagnando sul flusso.',
            icon: Icons.storefront_rounded,
            isSelected: _selectedRole == UserRole.owner,
            onTap: () => setState(() => _selectedRole = UserRole.owner),
          ),
          const SizedBox(height: 12),
          _RoleCard(
            title: 'Host',
            description:
                'Sono una struttura ricettiva: valorizzo i miei ospiti, li indirizzo verso partner selezionati e genero commissioni.',
            icon: Icons.handshake_rounded,
            isSelected: _selectedRole == UserRole.host,
            onTap: () => setState(() => _selectedRole = UserRole.host),
          ),
          const SizedBox(height: 12),
          _RoleCard(
            title: 'Ambassador',
            description:
                'Creo relazioni, consiglio attività di valore e trasformo ogni contatto in un’opportunità tracciata.',
            icon: Icons.campaign_rounded,
            isSelected: _selectedRole == UserRole.ambassador,
            onTap: () => setState(() => _selectedRole = UserRole.ambassador),
          ),

          const SizedBox(height: 18),

          const _InfoStrip(
            icon: Icons.auto_awesome_rounded,
            text:
                'Questa scelta non blocca l’account: servirà soprattutto per guidare onboarding e permessi.',
          ),
        ],
      ),
    );
  }

  Widget _businessStep() {
    return Form(
      key: _businessFormKey,
      child: _GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _StepLabel(text: 'Step 2'),
            const SizedBox(height: 10),
            const _StepTitle('Dati attività'),
            const SizedBox(height: 8),
            const _StepSubtitle(
              'Compiliamo pochi dati per volta. Il form si adatta al Paese selezionato e resta più comodo da usare da smartphone.',
            ),
            const SizedBox(height: 18),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppBrand.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: AppBrand.primary.withValues(alpha: 0.18),
                ),
              ),
              child: Text(
                'Sezione ${_businessFlowStep + 1} di $_businessFlowTotalSteps',
                style: const TextStyle(
                  color: AppBrand.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),

            const SizedBox(height: 18),

            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                final offsetAnimation = Tween<Offset>(
                  begin: const Offset(0.08, 0),
                  end: Offset.zero,
                ).animate(animation);

                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: offsetAnimation,
                    child: child,
                  ),
                );
              },
              child: KeyedSubtree(
                key: ValueKey(_businessFlowStep),
                child: _businessFlowContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _businessFlowContent() {
    switch (_businessFlowStep) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AffyDropdown<String>(
              value: _selectedCountryCode,
              label: 'Paese di registrazione',
              icon: Icons.public_rounded,
              items: _countryOptions
                  .map(
                    (country) => DropdownMenuItem<String>(
                      value: country['code'],
                      child: Text(country['label']!),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  _selectedCountryCode = value;
                });
              },
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Seleziona il Paese di registrazione.';
                }

                return null;
              },
            ),
            const SizedBox(height: 14),
            _AffyDropdown<String>(
              value: _selectedBusinessType,
              label: 'Tipologia attività',
              icon: Icons.category_outlined,
              items: _businessTypeOptions
                  .map(
                    (type) => DropdownMenuItem<String>(
                      value: type['code'],
                      child: Text(type['label']!),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  _selectedBusinessType = value;
                });
              },
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Seleziona la tipologia di attività.';
                }

                return null;
              },
            ),
          ],
        );

      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AffyInput(
              controller: _companyNameController,
              label: 'Nome attività',
              icon: Icons.business_rounded,
              validator: _required('Inserisci il nome dell’attività.'),
            ),
            const SizedBox(height: 14),
            _AffyInput(
              controller: _cityController,
              label: 'Città',
              icon: Icons.location_city_rounded,
              validator: _required('Inserisci la città.'),
            ),
          ],
        );

      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AffyInput(
              controller: _businessAddressController,
              label: 'Indirizzo attività',
              icon: Icons.location_on_outlined,
              validator: _required('Inserisci l’indirizzo dell’attività.'),
            ),
            const SizedBox(height: 14),
            _AffyInput(
              controller: _businessPhoneController,
              label: 'Telefono attività',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: AuthValidators.validatePhone,
            ),
          ],
        );

      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AffyInput(
              controller: _businessEmailController,
              label: 'Email attività',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              validator: AuthValidators.validateEmail,
            ),
            const SizedBox(height: 14),
            _AffyInput(
              controller: _websiteController,
              label: 'Sito web',
              hint: 'Facoltativo',
              icon: Icons.language_rounded,
              keyboardType: TextInputType.url,
            ),
          ],
        );

      case 4:
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AffyInput(
              controller: _taxIdController,
              label: _taxIdLabelForSelectedCountry(),
              hint: 'Facoltativo nella V1',
              icon: Icons.receipt_long_rounded,
            ),
            const SizedBox(height: 14),
            const _InfoStrip(
              icon: Icons.verified_user_outlined,
              text:
                  'Il dato fiscale resta facoltativo nella V1. Potrà essere usato nei contratti digitali e verificato in una fase successiva.',
            ),
          ],
        );
    }
  }

  Widget _referentStep() {
    return Form(
      key: _referentFormKey,
      child: _GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _StepLabel(text: 'Step 3'),
            const SizedBox(height: 10),
            const _StepTitle('Referente account'),
            const SizedBox(height: 8),
            const _StepSubtitle(
              'Inseriamo i dati della persona che gestirà l’account Affyliate per conto dell’attività.',
            ),
            const SizedBox(height: 22),

            _AffyInput(
              controller: _fullNameController,
              label: 'Nome e cognome referente',
              icon: Icons.person_outline_rounded,
              validator: AuthValidators.validateFullName,
            ),
            const SizedBox(height: 14),
            _AffyInput(
              controller: _referentRoleController,
              label: 'Ruolo del referente',
              hint: 'Es. Titolare, Manager, Direttore, Receptionist',
              icon: Icons.badge_outlined,
              validator: _required('Inserisci il ruolo del referente.'),
            ),
            const SizedBox(height: 14),
            _AffyInput(
              controller: _emailController,
              label: 'Email referente',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              validator: AuthValidators.validateEmail,
            ),
            const SizedBox(height: 14),
            _AffyInput(
              controller: _phoneController,
              label: 'Telefono',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: AuthValidators.validatePhone,
            ),
          ],
        ),
      ),
    );
  }

  Widget _securityStep() {
    return Form(
      key: _securityFormKey,
      child: _GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _StepLabel(text: 'Step 4'),
            const SizedBox(height: 10),
            const _StepTitle('Identità e sicurezza'),
            const SizedBox(height: 8),
            const _StepSubtitle(
              'Ultimo passaggio: protezione account e verifica del referente.',
            ),
            const SizedBox(height: 22),

            _DocumentVerificationCard(
              isSelected: _documentVerificationSelected,
              onTap: () {
                setState(() {
                  _documentVerificationSelected = true;
                });
              },
            ),

            const SizedBox(height: 14),

            _AffyInput(
              controller: _passwordController,
              label: 'Password',
              icon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              validator: AuthValidators.validatePassword,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              ),
            ),

            const SizedBox(height: 12),

            _PasswordSecurityPanel(
              password: _passwordController.text,
              serverError: _serverPasswordError,
            ),

            const SizedBox(height: 20),

            _SummaryBox(
              role: _roleLabel(_selectedRole),
              companyName: _companyNameController.text.trim(),
              referentName: _fullNameController.text.trim(),
              email: _emailController.text.trim(),
            ),

            const SizedBox(height: 14),

            const _InfoStrip(
              icon: Icons.shield_outlined,
              text:
                  'Per ora la verifica documento è un placeholder UI. Quando il servizio sarà pronto collegheremo upload o provider esterno.',
            ),
          ],
        ),
      ),
    );
  }

  String _taxIdLabelForSelectedCountry() {
    return _taxIdLabels[_selectedCountryCode] ??
        _taxIdLabels['OTHER'] ??
        'Tax identification number';
  }

  String _roleLabel(UserRole role) {
    switch (role) {
      case UserRole.owner:
        return 'Owner';
      case UserRole.host:
        return 'Host';
      case UserRole.ambassador:
        return 'Ambassador';
      case UserRole.client:
        return 'Client';
      case UserRole.unknown:
        return 'Non definito';
    }
  }

  String? Function(String?) _required(String message) {
    return (value) {
      final text = value?.trim() ?? '';

      if (text.isEmpty) {
        return message;
      }

      return null;
    };
  }
}

class _RegisterHeader extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const _RegisterHeader({required this.currentStep, required this.totalSteps});

  @override
  Widget build(BuildContext context) {
    final progress = (currentStep + 1) / totalSteps;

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
              fontSize: 38,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.4,
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'L’app migliore amica dell’impresa.',
          style: TextStyle(
            color: AppBrand.textSecondary,
            fontWeight: FontWeight.w700,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 18),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            color: AppBrand.primary,
            backgroundColor: AppBrand.border,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Step ${currentStep + 1} di $totalSteps',
          style: const TextStyle(
            color: AppBrand.textSecondary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _BottomActions extends StatelessWidget {
  final int currentStep;
  final bool isLoading;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const _BottomActions({
    required this.currentStep,
    required this.isLoading,
    required this.onBack,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final isLastStep = currentStep == 3;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.80)),
        boxShadow: AppBrand.softShadow,
      ),
      child: Row(
        children: [
          if (currentStep > 0) ...[
            Expanded(
              child: OutlinedButton(
                onPressed: isLoading ? null : onBack,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  foregroundColor: AppBrand.textPrimary,
                  side: const BorderSide(color: AppBrand.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: const Text(
                  'Indietro',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            flex: 2,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: AppBrand.primaryGradient,
                borderRadius: BorderRadius.circular(18),
                boxShadow: AppBrand.accentShadow,
              ),
              child: ElevatedButton(
                onPressed: isLoading ? null : onNext,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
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
                        isLastStep ? 'Crea account' : 'Continua',
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassCard extends StatelessWidget {
  final Widget child;

  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppBrand.radiusXl),
        border: Border.all(color: Colors.white.withValues(alpha: 0.88)),
        boxShadow: AppBrand.softShadow,
      ),
      child: child,
    );
  }
}

class _StepLabel extends StatelessWidget {
  final String text;

  const _StepLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: AppBrand.primary,
        fontWeight: FontWeight.w900,
        fontSize: 12,
        letterSpacing: 1.2,
      ),
    );
  }
}

class _StepTitle extends StatelessWidget {
  final String text;

  const _StepTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppBrand.textPrimary,
        fontWeight: FontWeight.w900,
        fontSize: 29,
        letterSpacing: -0.9,
        height: 1.05,
      ),
    );
  }
}

class _StepSubtitle extends StatelessWidget {
  final String text;

  const _StepSubtitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppBrand.textSecondary,
        fontWeight: FontWeight.w600,
        height: 1.35,
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected
                ? AppBrand.primary.withValues(alpha: 0.08)
                : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isSelected ? AppBrand.primary : AppBrand.border,
              width: isSelected ? 1.8 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: isSelected ? AppBrand.primaryGradient : null,
                  color: isSelected ? null : AppBrand.surfaceSoft,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  icon,
                  color: isSelected ? Colors.white : AppBrand.textPrimary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppBrand.textPrimary,
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: const TextStyle(
                        color: AppBrand.textSecondary,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? AppBrand.primary : Colors.transparent,
                  border: Border.all(
                    color: isSelected ? AppBrand.primary : AppBrand.border,
                  ),
                ),
                child: isSelected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: Colors.white,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AffyDropdown<T> extends StatelessWidget {
  final T value;
  final String label;
  final IconData icon;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final String? Function(T?)? validator;

  const _AffyDropdown({
    required this.value,
    required this.label,
    required this.icon,
    required this.items,
    required this.onChanged,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      validator: validator,
      items: items,
      onChanged: onChanged,
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
      style: const TextStyle(
        color: AppBrand.textPrimary,
        fontWeight: FontWeight.w700,
      ),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: AppBrand.surfaceSoft.withValues(alpha: 0.72),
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
          borderSide: const BorderSide(color: AppBrand.primary, width: 1.6),
        ),
      ),
    );
  }
}

class _AffyInput extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData icon;
  final TextInputType keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final AutovalidateMode? autovalidateMode;

  const _AffyInput({
    required this.controller,
    required this.label,
    required this.icon,
    this.hint,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    this.suffixIcon,
    this.validator,
    this.autovalidateMode,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      scrollPadding: const EdgeInsets.only(bottom: 220),
      validator: validator,
      autovalidateMode: autovalidateMode,
      keyboardType: keyboardType,
      obscureText: obscureText,
      textInputAction: TextInputAction.next,
      style: const TextStyle(fontWeight: FontWeight.w700),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: AppBrand.surfaceSoft.withValues(alpha: 0.72),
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
          borderSide: const BorderSide(color: AppBrand.primary, width: 1.6),
        ),
      ),
    );
  }
}

class _PasswordSecurityPanel extends StatelessWidget {
  final String password;
  final String? serverError;

  const _PasswordSecurityPanel({
    required this.password,
    required this.serverError,
  });

  bool get _hasMinLength => password.length >= 12;
  bool get _hasUppercase => RegExp(r'[A-Z]').hasMatch(password);
  bool get _hasLowercase => RegExp(r'[a-z]').hasMatch(password);
  bool get _hasNumber => RegExp(r'[0-9]').hasMatch(password);
  bool get _hasSymbol =>
      RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-+=/\[\]\\;]').hasMatch(password);
  bool get _hasNoSpaces => !password.contains(' ');

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppBrand.surfaceSoft.withValues(alpha: 0.66),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: serverError != null
              ? Colors.redAccent.withValues(alpha: 0.45)
              : AppBrand.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sicurezza password',
            style: TextStyle(
              color: AppBrand.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          _PasswordRuleRow(isValid: _hasMinLength, text: 'Almeno 12 caratteri'),
          _PasswordRuleRow(
            isValid: _hasUppercase,
            text: 'Una lettera maiuscola',
          ),
          _PasswordRuleRow(
            isValid: _hasLowercase,
            text: 'Una lettera minuscola',
          ),
          _PasswordRuleRow(isValid: _hasNumber, text: 'Almeno un numero'),
          _PasswordRuleRow(isValid: _hasSymbol, text: 'Almeno un simbolo'),
          _PasswordRuleRow(isValid: _hasNoSpaces, text: 'Nessuno spazio'),
          if (serverError != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.redAccent.withValues(alpha: 0.22),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.redAccent,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      serverError!,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PasswordRuleRow extends StatelessWidget {
  final bool isValid;
  final String text;

  const _PasswordRuleRow({required this.isValid, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Icon(
            isValid
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 17,
            color: isValid ? Colors.teal : AppBrand.textSecondary,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: isValid ? AppBrand.textPrimary : AppBrand.textSecondary,
                fontSize: 12.5,
                fontWeight: isValid ? FontWeight.w800 : FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DocumentVerificationCard extends StatelessWidget {
  final bool isSelected;
  final VoidCallback onTap;

  const _DocumentVerificationCard({
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppBrand.success.withValues(alpha: 0.08)
              : AppBrand.surfaceSoft.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isSelected ? AppBrand.success : AppBrand.border,
            width: isSelected ? 1.7 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: isSelected ? AppBrand.success : Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                isSelected ? Icons.verified_user_rounded : Icons.badge_outlined,
                color: isSelected ? Colors.white : AppBrand.textPrimary,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Documento o verifica identità',
                    style: TextStyle(
                      color: AppBrand.textPrimary,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Placeholder per upload documento, SPID, provider KYC o verifica manuale.',
                    style: TextStyle(
                      color: AppBrand.textSecondary,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: isSelected ? AppBrand.success : AppBrand.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryBox extends StatelessWidget {
  final String role;
  final String companyName;
  final String referentName;
  final String email;

  const _SummaryBox({
    required this.role,
    required this.companyName,
    required this.referentName,
    required this.email,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppBrand.surfaceSoft.withValues(alpha: 0.70),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppBrand.border),
      ),
      child: Column(
        children: [
          _SummaryRow(label: 'Ruolo', value: role),
          _SummaryRow(
            label: 'Azienda',
            value: companyName.isEmpty ? 'Da completare' : companyName,
          ),
          _SummaryRow(
            label: 'Referente',
            value: referentName.isEmpty ? 'Da completare' : referentName,
          ),
          _SummaryRow(
            label: 'Email',
            value: email.isEmpty ? 'Da completare' : email,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppBrand.textSecondary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppBrand.textPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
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

class _AffyliateBackground extends StatelessWidget {
  const _AffyliateBackground();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: -130,
          right: -120,
          child: _Glow(
            size: 300,
            color: AppBrand.primary.withValues(alpha: 0.18),
          ),
        ),
        Positioned(
          top: 250,
          left: -160,
          child: _Glow(
            size: 260,
            color: AppBrand.accent.withValues(alpha: 0.13),
          ),
        ),
        Positioned(
          bottom: -150,
          right: -150,
          child: _Glow(
            size: 320,
            color: AppBrand.primaryDark.withValues(alpha: 0.12),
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
      height: size,
      width: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
