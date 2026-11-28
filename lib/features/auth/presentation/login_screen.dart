import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';
import 'auth_controller.dart';
import 'auth_validators.dart';
import 'widgets/auth_message_banner.dart';

class LoginScreen extends StatefulWidget {
  final AuthRepository? authRepository;

  const LoginScreen({super.key, this.authRepository});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late final AuthController _controller;
  bool _obscurePassword = true;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _controller = AuthController(repository: widget.authRepository);
    _controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  Future<void> _submit() async {
    setState(() => _statusMessage = null);
    if (!_formKey.currentState!.validate()) return;

    FocusManager.instance.primaryFocus?.unfocus();
    final success = await _controller.signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (success) {
      context.go(AppRoutes.accounts);
    }
  }

  Future<void> _openForgotPasswordDialog() async {
    final email = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _ForgotPasswordDialog(
        initialEmail: _emailController.text.trim(),
        isArabic: _isArabic,
      ),
    );

    if (email == null || email.isEmpty || !mounted) return;
    final sent = await _controller.resetPassword(email: email);
    if (!mounted || !sent) return;

    setState(() {
      _statusMessage = _isArabic
          ? 'تم إرسال رابط إعادة تعيين كلمة المرور إلى $email.'
          : 'Password reset link sent to $email.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = _isArabic;
    final failure = _controller.failure;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.appTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 64,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      isArabic
                          ? 'مرحباً بك في ${l10n.appTitle}'
                          : 'Welcome to ${l10n.appTitle}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      isArabic
                          ? 'سجّل الدخول لإدارة حساباتك وميزانياتك بأمان.'
                          : 'Sign in to manage your accounts and budgets securely.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (!_controller.isConfigured) ...[
                      AuthMessageBanner(
                        icon: Icons.info_outline_rounded,
                        color: AppColors.warning,
                        message: isArabic
                            ? 'لم يتم ضبط إعدادات Supabase بعد (SUPABASE_URL / SUPABASE_ANON_KEY).'
                            : 'Supabase environment keys are not configured for this build.',
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    if (failure != null) ...[
                      AuthMessageBanner(
                        key: const Key('login_error_banner'),
                        icon: Icons.error_outline_rounded,
                        color: AppColors.error,
                        message: _localizedFailure(failure, isArabic),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    if (_statusMessage != null) ...[
                      AuthMessageBanner(
                        key: const Key('login_status_banner'),
                        icon: Icons.check_circle_outline_rounded,
                        color: AppColors.success,
                        message: _statusMessage!,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    TextFormField(
                      key: const Key('login_email_field'),
                      controller: _emailController,
                      enabled: !_controller.isLoading,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      validator: (v) =>
                          AuthValidators.validateEmail(v, isArabic: isArabic),
                      decoration: InputDecoration(
                        labelText: isArabic ? 'البريد الإلكتروني' : 'Email',
                        prefixIcon: const Icon(Icons.email_outlined),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      key: const Key('login_password_field'),
                      controller: _passwordController,
                      enabled: !_controller.isLoading,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => _submit(),
                      validator: (v) => AuthValidators.validatePassword(
                        v,
                        isArabic: isArabic,
                      ),
                      decoration: InputDecoration(
                        labelText: isArabic ? 'كلمة المرور' : 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          key: const Key('login_toggle_password'),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        key: const Key('login_forgot_password_button'),
                        onPressed: _controller.isLoading
                            ? null
                            : _openForgotPasswordDialog,
                        child: Text(
                          isArabic ? 'نسيت كلمة المرور؟' : 'Forgot password?',
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ElevatedButton(
                      key: const Key('login_submit_button'),
                      onPressed: _controller.isLoading ? null : _submit,
                      child: _controller.isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.onPrimary,
                              ),
                            )
                          : Text(isArabic ? 'تسجيل الدخول' : 'Sign In'),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      key: const Key('login_to_register_button'),
                      onPressed: _controller.isLoading
                          ? null
                          : () => context.push(AppRoutes.register),
                      child: Text(
                        isArabic
                            ? 'ليس لديك حساب؟ إنشاء حساب جديد'
                            : 'Don\'t have an account? Register',
                      ),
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

class _ForgotPasswordDialog extends StatefulWidget {
  final String initialEmail;
  final bool isArabic;

  const _ForgotPasswordDialog({
    required this.initialEmail,
    required this.isArabic,
  });

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceCard,
      title: Text(widget.isArabic ? 'استعادة كلمة المرور' : 'Reset Password'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          key: const Key('reset_email_field'),
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          validator: (v) =>
              AuthValidators.validateEmail(v, isArabic: widget.isArabic),
          decoration: InputDecoration(
            labelText: widget.isArabic ? 'البريد الإلكتروني' : 'Email',
            prefixIcon: const Icon(Icons.email_outlined),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.isArabic ? 'إلغاء' : 'Cancel'),
        ),
        ElevatedButton(
          key: const Key('reset_send_button'),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(_emailController.text.trim());
            }
          },
          child: Text(widget.isArabic ? 'إرسال الرابط' : 'Send Link'),
        ),
      ],
    );
  }
}

String _localizedFailure(AuthFailure failure, bool isArabic) {
  return switch (failure.code) {
    AuthFailureCode.invalidCredentials =>
      isArabic
          ? 'البريد الإلكتروني أو كلمة المرور غير صحيحة.'
          : 'Invalid email or password.',
    AuthFailureCode.emailNotConfirmed =>
      isArabic
          ? 'يرجى تأكيد بريدك الإلكتروني قبل تسجيل الدخول.'
          : 'Please confirm your email address before signing in.',
    AuthFailureCode.networkError =>
      isArabic
          ? 'تعذر الاتصال بالشبكة. تحقق من الإنترنت وحاول مرة أخرى.'
          : 'Network unavailable. Check your connection and try again.',
    AuthFailureCode.rateLimited =>
      isArabic
          ? 'تم تجاوز عدد المحاولات المسموح به. حاول لاحقاً.'
          : 'Too many attempts. Please wait and try again.',
    _ => failure.message,
  };
}
