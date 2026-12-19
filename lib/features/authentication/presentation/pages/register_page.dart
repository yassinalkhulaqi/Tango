import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../ui_components/widgets/ui_components.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/forms/app_validators.dart';
import '../../../../core/network/api_exception.dart';
import '../../data/auth_repository.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage>
    with SingleTickerProviderStateMixin {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptTerms = false;
  bool _isLoading = false;
  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  bool _termsError = false;

  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _fadeController.forward();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final l10n = AppLocalizations.of(context);
    final nameError = AppValidators.displayName(l10n)(_nameController.text);
    final emailError = AppValidators.email(l10n)(_emailController.text);
    final passwordError = AppValidators.password(l10n)(
      _passwordController.text,
    );
    final confirmError = AppValidators.matches(
      l10n,
      () => _passwordController.text,
    )(_confirmPasswordController.text);
    final termsError = !_acceptTerms;
    setState(() {
      _nameError = nameError;
      _emailError = emailError;
      _passwordError = passwordError;
      _confirmError = confirmError;
      _termsError = termsError;
    });
    if (nameError != null ||
        emailError != null ||
        passwordError != null ||
        confirmError != null ||
        termsError) {
      return;
    }

    setState(() => _isLoading = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .register(
            displayName: _nameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).accountCreated),
          backgroundColor: AppColors.green,
        ),
      );
      GoRouter.of(context).go('/login');
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 32),
                  AuthHeader(
                    title: l10n.createYourAccount,
                    subtitle: l10n.startDeveloperJourney,
                  ),
                  const SizedBox(height: 32),
                  AuthTextField(
                    controller: _nameController,
                    label: l10n.fullName,
                    hint: 'John Doe',
                    prefixIcon: Icons.person_outline_rounded,
                    errorText: _nameError,
                  ),
                  const SizedBox(height: 18),
                  AuthTextField(
                    controller: _emailController,
                    label: l10n.emailAddress,
                    hint: 'dev@codebro.dev',
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    errorText: _emailError,
                  ),
                  const SizedBox(height: 18),
                  PasswordField(
                    controller: _passwordController,
                    label: l10n.password,
                    hint: '••••••••',
                    obscureText: _obscurePassword,
                    errorText: _passwordError,
                    onToggle: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  const SizedBox(height: 18),
                  PasswordField(
                    controller: _confirmPasswordController,
                    label: l10n.confirmPassword,
                    hint: '••••••••',
                    obscureText: _obscureConfirm,
                    errorText: _confirmError,
                    onToggle: () =>
                        setState(() => _obscureConfirm = !_obscureConfirm),
                  ),
                  const SizedBox(height: 20),
                  GestureDetector(
                    onTap: () => setState(() {
                      _acceptTerms = !_acceptTerms;
                      if (_acceptTerms) _termsError = false;
                    }),
                    child: Row(
                      children: [
                        Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: _acceptTerms
                                ? AppColors.primaryBlue
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: _acceptTerms
                                  ? AppColors.primaryBlue
                                  : _termsError
                                  ? AppColors.danger
                                  : AppColors.cardBorder,
                              width: 1.5,
                            ),
                          ),
                          child: _acceptTerms
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 14,
                                )
                              : null,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.acceptTerms,
                            style: AppTextStyles.labelMedium.copyWith(
                              color: _termsError
                                  ? AppColors.danger
                                  : AppColors.textMuted,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  AuthButton(
                    text: l10n.createAccount,
                    onPressed: _register,
                    isLoading: _isLoading,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(
                        child: Divider(color: AppColors.cardBorder),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          l10n.orContinueWith,
                          style: AppTextStyles.labelMedium.copyWith(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const Expanded(
                        child: Divider(color: AppColors.cardBorder),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SocialButton(
                    text: l10n.continueWithGoogle,
                    icon: Icons.g_mobiledata_rounded,
                    onPressed: () {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(l10n.unavailable)));
                    },
                  ),
                  const SizedBox(height: 32),
                  GestureDetector(
                    onTap: () => GoRouter.of(context).go('/login'),
                    child: RichText(
                      text: TextSpan(
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                        ),
                        children: [
                          TextSpan(text: '${l10n.haveAccount} '),
                          TextSpan(
                            text: l10n.login,
                            style: const TextStyle(
                              color: AppColors.primaryBlue,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
