import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import 'auth_controller.dart';
import 'auth_error_localizer.dart';
import 'widgets/auth_message_banner.dart';
import 'widgets/google_sign_in_button.dart';

/// BudgetAI Sign Up screen matching Figma node `2004:460`.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.authController});

  final AuthController authController;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptedTerms = false;

  AuthController get _controller => widget.authController;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_controller.isLoading) return;
    _controller.clearError();
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    if (!_formKey.currentState!.validate()) return;
    if (!_acceptedTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'يرجى الموافقة على الشروط والأحكام أولاً'
                : 'Please agree to the Terms & Conditions to continue',
          ),
        ),
      );
      return;
    }

    final result = await _controller.signUp(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      displayName: _nameController.text.trim(),
    );

    if (!mounted || result == null) return;

    if (result.requiresEmailConfirmation || result.session == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.authCheckEmailConfirmation)));
      context.go(AppRoutes.login);
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.welcomeToApp)));
    context.go(AppRoutes.accounts);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final isLoading = _controller.isLoading;
        final failureCode = _controller.failureCode;

        return Scaffold(
          backgroundColor: isDark
              ? AppColors.background
              : AppColors.lightBackground,
          body: SafeArea(
            child: Column(
              children: [
                const FigmaBrandHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 36, 16, 32),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                isArabic
                                    ? 'أنشئ حسابك الجديد'
                                    : 'Create Your Account',
                                style: TextStyle(
                                  fontSize: AppTypography.fontDisplaySm,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.56,
                                  height: 1.21,
                                  color: isDark
                                      ? AppColors.textPrimary
                                      : AppColors.lightTextPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                isArabic ? 'ابدأ إدارة أموالك بذكاء.' : 'Start managing your money intelligently.',
                                style: TextStyle(
                                  fontSize: AppTypography.fontCaption,
                                  letterSpacing: 0.12,
                                  color: isDark
                                      ? AppColors.textSecondary
                                      : AppColors.lightTextSecondary,
                                ),
                              ),
                              const SizedBox(height: 24),
                              if (failureCode != null) ...[
                                AuthMessageBanner(
                                  icon: Icons.error_outline_rounded,
                                  color: AppColors.error,
                                  message: localizeAuthFailure(
                                    l10n,
                                    failureCode,
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                              GlassCard(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    FigmaInputField(
                                      controller: _nameController,
                                      label: isArabic
                                          ? 'الاسم الكامل'
                                          : 'Full Name',
                                      hintText: isArabic
                                          ? 'أدخل اسمك الكامل'
                                          : 'Enter your full name',
                                      textInputAction: TextInputAction.next,
                                      validator: (value) {
                                        if ((value?.trim() ?? '').isEmpty) {
                                          return l10n.fieldRequired;
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 16),
                                    FigmaInputField(
                                      controller: _emailController,
                                      label: isArabic
                                          ? 'البريد الإلكتروني'
                                          : 'Email Address',
                                      hintText: isArabic
                                          ? 'أدخل بريدك الإلكتروني'
                                          : 'Enter your email address',
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      validator: (value) {
                                        final text = value?.trim() ?? '';
                                        if (text.isEmpty) {
                                          return l10n.fieldRequired;
                                        }
                                        if (!text.contains('@') ||
                                            !text.contains('.')) {
                                          return l10n.invalidEmail;
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 16),
                                    FigmaInputField(
                                      controller: _passwordController,
                                      label: l10n.password,
                                      hintText: isArabic
                                          ? 'أنشئ كلمة مرور قوية'
                                          : 'Create a password',
                                      obscureText: _obscurePassword,
                                      textInputAction: TextInputAction.next,
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                          size: 18,
                                          color: AppColors.textMuted,
                                        ),
                                        onPressed: () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                      ),
                                      validator: (value) {
                                        final text = value ?? '';
                                        if (text.isEmpty) {
                                          return l10n.fieldRequired;
                                        }
                                        if (text.length < 6) {
                                          return l10n.invalidPassword;
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 16),
                                    FigmaInputField(
                                      controller: _confirmPasswordController,
                                      label: l10n.confirmPassword,
                                      hintText: isArabic
                                          ? 'أعد كتابة كلمة المرور'
                                          : 'Confirm your password',
                                      obscureText: _obscureConfirm,
                                      textInputAction: TextInputAction.done,
                                      onFieldSubmitted: (_) => _submit(),
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _obscureConfirm
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                          size: 18,
                                          color: AppColors.textMuted,
                                        ),
                                        onPressed: () => setState(
                                          () => _obscureConfirm =
                                              !_obscureConfirm,
                                        ),
                                      ),
                                      validator: (value) {
                                        if ((value ?? '').isEmpty) {
                                          return l10n.fieldRequired;
                                        }
                                        if (value != _passwordController.text) {
                                          return l10n.passwordsDoNotMatch;
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 20),
                                    GestureDetector(
                                      onTap: () => setState(
                                        () => _acceptedTerms = !_acceptedTerms,
                                      ),
                                      child: Row(
                                        children: [
                                          AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 160,
                                            ),
                                            width: 18,
                                            height: 18,
                                            decoration: BoxDecoration(
                                              color: _acceptedTerms
                                                  ? AppColors.mint.withValues(
                                                      alpha: 0.15,
                                                    )
                                                  : AppColors.inputSurface,
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              border: Border.all(
                                                color: _acceptedTerms
                                                    ? AppColors.mint.withValues(
                                                        alpha: 0.35,
                                                      )
                                                    : AppColors.border,
                                              ),
                                            ),
                                            child: _acceptedTerms
                                                ? const Icon(
                                                    Icons.check_rounded,
                                                    size: 13,
                                                    color: AppColors.mint,
                                                  )
                                                : null,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text.rich(
                                              TextSpan(
                                                style: TextStyle(
                                                  fontSize:
                                                      AppTypography.fontCaption,
                                                  color: isDark
                                                      ? AppColors.textSecondary
                                                      : AppColors
                                                            .lightTextSecondary,
                                                ),
                                                children: [
                                                  TextSpan(
                                                    text: isArabic
                                                        ? 'أوافق على '
                                                        : 'I agree to the ',
                                                  ),
                                                  TextSpan(
                                                    text: isArabic
                                                        ? 'الشروط والأحكام'
                                                        : 'Terms & Conditions',
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: AppColors
                                                          .primaryLight,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    GradientPrimaryButton(
                                      key: const Key('register_submit_button'),
                                      label: l10n.createAccount,
                                      isLoading: isLoading,
                                      onPressed: isLoading ? null : _submit,
                                    ),
                                    GoogleSignInSection(
                                      authController: _controller,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                              Center(
                                child: GestureDetector(
                                  onTap: isLoading
                                      ? null
                                      : () {
                                          if (context.canPop()) {
                                            context.pop();
                                          } else {
                                            context.go(AppRoutes.login);
                                          }
                                        },
                                  child: Text.rich(
                                    TextSpan(
                                      style: TextStyle(
                                        fontSize: AppTypography.fontCaption,
                                        color: isDark
                                            ? AppColors.textSecondary
                                            : AppColors.lightTextSecondary,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: isArabic
                                              ? 'لديك حساب بالفعل؟ '
                                              : 'Already have an account? ',
                                        ),
                                        TextSpan(
                                          text: isArabic
                                              ? 'تسجيل الدخول'
                                              : 'Login',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primaryLight,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              FigmaPrivacyFooter(
                                text: isArabic
                                    ? 'بياناتك المالية تبقى خاصة وآمنة.'
                                    : 'Your financial data stays private.',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
