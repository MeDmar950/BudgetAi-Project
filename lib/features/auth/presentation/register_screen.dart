import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/localization/l10n_extension.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../data/mock_auth_repository.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.authRepository});

  final MockAuthRepository? authRepository;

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
  bool _agreedToTerms = false;
  bool _isSubmitting = false;

  late final MockAuthRepository _repo;
  bool _ownsRepo = false;

  @override
  void initState() {
    super.initState();
    if (widget.authRepository != null) {
      _repo = widget.authRepository!;
    } else {
      _repo = MockAuthRepository();
      _ownsRepo = true;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    if (_ownsRepo) _repo.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    if (!_formKey.currentState!.validate()) return;
    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'يرجى الموافقة على الشروط والأحكام أولاً'
                : 'Please agree to the Terms & Conditions first',
          ),
        ),
      );
      return;
    }
    setState(() => _isSubmitting = true);

    await _repo.signUpWithEmail(
      email: _emailController.text,
      password: _passwordController.text,
      displayName: _nameController.text,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    final l10n = context.l10n;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.welcomeToApp)));
    context.go(AppRoutes.addAccount, extra: true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top BudgetAI Header
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primary.withAlpha(110),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            AppAssets.logo,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.auto_awesome,
                              color: AppColors.primary,
                              size: 18,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          l10n.appTitle,
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    Text(
                      isArabic ? 'أنشئ حسابك' : 'Create Your Account',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isArabic
                          ? 'ابدأ بإدارة أموالك بذكاء ووضوح.'
                          : 'Start managing your money intelligently.',
                      style: TextStyle(color: textSecondary, fontSize: 14),
                    ),
                    const SizedBox(height: 22),

                    // Form Card matching Figma Image 6
                    FigmaCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _FieldLabel(
                            label: isArabic ? 'الاسم الكامل' : 'Full Name',
                          ),
                          const SizedBox(height: 6),
                          AppTextField(
                            controller: _nameController,
                            hintText: isArabic
                                ? 'أدخل اسمك الكامل'
                                : 'Enter your full name',
                            validator: (value) {
                              if ((value?.trim() ?? '').isEmpty) {
                                return l10n.fieldRequired;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),

                          _FieldLabel(
                            label: isArabic
                                ? 'البريد الإلكتروني'
                                : 'Email Address',
                          ),
                          const SizedBox(height: 6),
                          AppTextField(
                            controller: _emailController,
                            hintText: isArabic
                                ? 'أدخل بريدك الإلكتروني'
                                : 'Enter your email address',
                            keyboardType: TextInputType.emailAddress,
                            validator: (value) {
                              final text = value?.trim() ?? '';
                              if (text.isEmpty) return l10n.fieldRequired;
                              if (!text.contains('@') || !text.contains('.')) {
                                return l10n.invalidEmail;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),

                          _FieldLabel(label: l10n.password),
                          const SizedBox(height: 6),
                          AppTextField(
                            controller: _passwordController,
                            hintText: isArabic
                                ? 'أنشئ كلمة مرور'
                                : 'Create a password',
                            obscureText: _obscurePassword,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: textSecondary,
                                size: 20,
                              ),
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                            ),
                            validator: (value) {
                              final text = value ?? '';
                              if (text.isEmpty) return l10n.fieldRequired;
                              if (text.length < 6) return l10n.invalidPassword;
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),

                          _FieldLabel(label: l10n.confirmPassword),
                          const SizedBox(height: 6),
                          AppTextField(
                            controller: _confirmPasswordController,
                            hintText: isArabic
                                ? 'تأكيد كلمة المرور'
                                : 'Confirm your password',
                            obscureText: _obscureConfirm,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: textSecondary,
                                size: 20,
                              ),
                              onPressed: () => setState(
                                () => _obscureConfirm = !_obscureConfirm,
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
                          const SizedBox(height: 14),

                          // Terms checkbox
                          InkWell(
                            onTap: () => setState(
                              () => _agreedToTerms = !_agreedToTerms,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: Checkbox(
                                      value: _agreedToTerms,
                                      onChanged: (v) => setState(
                                        () => _agreedToTerms = v ?? false,
                                      ),
                                      activeColor: AppColors.primary,
                                      side: BorderSide(
                                        color: AppColors.adaptiveBorder(context),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: RichText(
                                      text: TextSpan(
                                        text: isArabic
                                            ? 'أوافق على '
                                            : 'I agree to the ',
                                        style: TextStyle(
                                          color: textSecondary,
                                          fontSize: 12.5,
                                        ),
                                        children: [
                                          TextSpan(
                                            text: isArabic
                                                ? 'الشروط والأحكام'
                                                : 'Terms & Conditions',
                                            style: const TextStyle(
                                              color: AppColors.primaryLight,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),

                          FigmaGlowButton(
                            label: isArabic ? 'إنشاء الحساب' : 'Create Account',
                            isLoading: _isSubmitting,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    Center(
                      child: GestureDetector(
                        onTap: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(AppRoutes.login);
                          }
                        },
                        child: RichText(
                          text: TextSpan(
                            text: isArabic
                                ? 'لديك حساب بالفعل؟ '
                                : 'Already have an account? ',
                            style: TextStyle(color: textSecondary, fontSize: 13),
                            children: [
                              TextSpan(
                                text: isArabic ? 'تسجيل الدخول' : 'Login',
                                style: const TextStyle(
                                  color: AppColors.primaryLight,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.lock_outline_rounded,
                          size: 14,
                          color: AppColors.mint,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isArabic
                              ? 'بياناتك المالية تبقى خاصة وآمنة.'
                              : 'Your financial data stays private.',
                          style: TextStyle(
                            color: AppColors.adaptiveTextMuted(context),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        color: AppColors.adaptiveTextSecondary(context),
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}
