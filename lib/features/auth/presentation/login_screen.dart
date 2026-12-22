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

/// BudgetAI Login screen matching Figma node `2004:419`.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.authController});

  final AuthController authController;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = true;

  AuthController get _controller => widget.authController;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_controller.isLoading) return;
    _controller.clearError();
    if (!_formKey.currentState!.validate()) return;

    final success = await _controller.signIn(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted || !success) return;

    final l10n = context.l10n;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.welcomeBack)));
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
                                isArabic ? 'مرحباً بعودتك!' : 'Welcome Back!',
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
                                isArabic
                                    ? 'أدِر أموالك بذكاء أكبر مع BudgetAI.'
                                    : 'Manage your finances smarter with BudgetAI.',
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
                                      hintText: l10n.passwordHint,
                                      obscureText: _obscurePassword,
                                      textInputAction: TextInputAction.done,
                                      onFieldSubmitted: (_) => _submit(),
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
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        GestureDetector(
                                          onTap: () => setState(
                                            () => _rememberMe = !_rememberMe,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              AnimatedContainer(
                                                duration: const Duration(
                                                  milliseconds: 160,
                                                ),
                                                width: 18,
                                                height: 18,
                                                decoration: BoxDecoration(
                                                  color: _rememberMe
                                                      ? AppColors.mint
                                                            .withValues(
                                                              alpha: 0.15,
                                                            )
                                                      : AppColors.inputSurface,
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                  border: Border.all(
                                                    color: _rememberMe
                                                        ? AppColors.mint
                                                              .withValues(
                                                                alpha: 0.35,
                                                              )
                                                        : AppColors.border,
                                                  ),
                                                ),
                                                child: _rememberMe
                                                    ? const Icon(
                                                        Icons.check_rounded,
                                                        size: 13,
                                                        color: AppColors.mint,
                                                      )
                                                    : null,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                isArabic
                                                    ? 'تذكرني'
                                                    : 'Remember Me',
                                                style: TextStyle(
                                                  fontSize:
                                                      AppTypography.fontCaption,
                                                  color: isDark
                                                      ? AppColors.textSecondary
                                                      : AppColors
                                                            .lightTextSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () => context.push(
                                            AppRoutes.forgotPassword,
                                          ),
                                          child: Text(
                                            l10n.forgotPassword,
                                            style: const TextStyle(
                                              fontSize:
                                                  AppTypography.fontCaption,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.primaryLight,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 24),
                                    GradientPrimaryButton(
                                      key: const Key('login_submit_button'),
                                      label: l10n.login,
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
                                      : () => context.push(AppRoutes.register),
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
                                              ? 'ليس لديك حساب؟ '
                                              : "Don't have an account? ",
                                        ),
                                        TextSpan(
                                          text: isArabic
                                              ? 'إنشاء حساب'
                                              : 'Sign Up',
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
