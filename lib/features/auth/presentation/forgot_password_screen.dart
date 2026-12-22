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

/// BudgetAI Forgot Password screen matching Figma node `4025:131`.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, required this.authController});

  final AuthController authController;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  AuthController get _controller => widget.authController;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_controller.isLoading) return;
    _controller.clearError();
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim();
    final sent = await _controller.resetPassword(email: email);

    if (!mounted || !sent) return;

    final l10n = context.l10n;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.authResetEmailSent)));
  }

  void _goBackToLogin() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.login);
    }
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
                Container(
                  height: 58,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.background.withValues(alpha: 0.85)
                        : AppColors.lightSurface,
                    border: Border(
                      bottom: BorderSide(
                        color: isDark
                            ? AppColors.borderHeader
                            : AppColors.lightBorder,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Material(
                        color: isDark
                            ? AppColors.surfaceElevated
                            : AppColors.lightBackground,
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: _goBackToLogin,
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isDark
                                    ? AppColors.border
                                    : AppColors.lightBorder,
                              ),
                            ),
                            child: Icon(
                              Icons.chevron_left_rounded,
                              size: 18,
                              color: isDark
                                  ? AppColors.textPrimary
                                  : AppColors.lightTextPrimary,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        isArabic ? 'إعادة تعيين كلمة المرور' : 'Reset Password',
                        style: TextStyle(
                          fontSize: AppTypography.fontTitleSm,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.textPrimary
                              : AppColors.lightTextPrimary,
                        ),
                      ),
                      const SizedBox(width: 32),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 40, 16, 32),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isDark
                                      ? AppColors.surfaceElevated
                                      : AppColors.lightSurface,
                                  border: Border.all(
                                    color: isDark
                                        ? AppColors.border
                                        : AppColors.lightBorder,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: AppColors.primaryGlow,
                                      blurRadius: 24,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.lock_outline_rounded,
                                  size: 30,
                                  color: AppColors.primaryLight,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                isArabic
                                    ? 'نسيت كلمة المرور؟'
                                    : 'Forgot password?',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: AppTypography.fontDisplaySm,
                                  fontWeight: FontWeight.w600,
                                  height: 1.21,
                                  color: isDark
                                      ? AppColors.textPrimary
                                      : AppColors.lightTextPrimary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                isArabic
                                    ? 'أدخل البريد الإلكتروني المرتبط بحسابك وسنرسل لك رابطاً آمناً لإعادة تعيين كلمة المرور.'
                                    : "Enter the email linked to your account and we'll send you a secure link to reset your password.",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: AppTypography.fontBodySm,
                                  height: 1.5,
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
                                      textInputAction: TextInputAction.done,
                                      onFieldSubmitted: (_) => _submit(),
                                      prefixIcon: const Icon(
                                        Icons.mail_outline_rounded,
                                        size: 18,
                                        color: AppColors.textMuted,
                                      ),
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
                                    GradientPrimaryButton(
                                      label: isArabic
                                          ? 'إرسال رابط التعيين'
                                          : 'Send Reset Link',
                                      isLoading: isLoading,
                                      leadingIcon: const Icon(
                                        Icons.mail_outline_rounded,
                                        size: 18,
                                        color: AppColors.onPrimary,
                                      ),
                                      onPressed: isLoading ? null : _submit,
                                    ),
                                    const SizedBox(height: 16),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? AppColors.surfaceElevated
                                                  .withValues(alpha: 0.6)
                                            : AppColors.lightBackground,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Padding(
                                            padding: EdgeInsets.only(top: 1),
                                            child: Icon(
                                              Icons.info_outline_rounded,
                                              size: 15,
                                              color: AppColors.primaryLight,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              isArabic
                                                  ? 'إذا كان هناك حساب مرتبط بهذا البريد، فسيصلك رابط إعادة التعيين خلال لحظات.'
                                                  : "If an account exists for this email, you'll receive a reset link shortly.",
                                              style: TextStyle(
                                                fontSize:
                                                    AppTypography.fontCaptionSm,
                                                height: 1.45,
                                                color: isDark
                                                    ? AppColors.textSecondary
                                                    : AppColors
                                                          .lightTextSecondary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                              GestureDetector(
                                onTap: _goBackToLogin,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.chevron_left_rounded,
                                      size: 18,
                                      color: AppColors.primaryLight,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      isArabic
                                          ? 'العودة لتسجيل الدخول'
                                          : 'Back to Login',
                                      style: const TextStyle(
                                        fontSize: AppTypography.fontBodySm,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primaryLight,
                                      ),
                                    ),
                                  ],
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
