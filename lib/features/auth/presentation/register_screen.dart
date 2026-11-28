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

class RegisterScreen extends StatefulWidget {
  final AuthRepository? authRepository;

  const RegisterScreen({super.key, this.authRepository});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpFormKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _otpController = TextEditingController();

  late final AuthController _controller;
  bool _obscurePassword = true;
  bool _awaitingOtp = false;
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
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  Future<void> _submitRegistration() async {
    setState(() => _statusMessage = null);
    if (!_formKey.currentState!.validate()) return;

    FocusManager.instance.primaryFocus?.unfocus();
    final result = await _controller.signUp(
      email: _emailController.text,
      password: _passwordController.text,
      displayName: _nameController.text,
    );
    if (!mounted || result == null) return;

    if (result.requiresEmailConfirmation) {
      setState(() {
        _awaitingOtp = true;
        _statusMessage = _isArabic
            ? 'تم إرسال رمز التحقق إلى بريدك الإلكتروني.'
            : 'A verification code has been sent to your email.';
      });
      return;
    }

    context.go(AppRoutes.accounts);
  }

  Future<void> _submitOtp() async {
    setState(() => _statusMessage = null);
    if (!_otpFormKey.currentState!.validate()) return;

    FocusManager.instance.primaryFocus?.unfocus();
    final verified = await _controller.verifyEmailOtp(
      email: _controller.pendingConfirmationEmail ?? _emailController.text,
      token: _otpController.text,
    );
    if (!mounted) return;
    if (verified) {
      context.go(AppRoutes.accounts);
    }
  }

  Future<void> _resendCode() async {
    setState(() => _statusMessage = null);
    final email = _controller.pendingConfirmationEmail ?? _emailController.text;
    final ok = await _controller.resendConfirmation(email: email);
    if (!mounted || !ok) return;

    setState(() {
      _statusMessage = _isArabic
          ? 'تمت إعادة إرسال رمز التحقق.'
          : 'Verification code resent.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = _isArabic;
    final failure = _controller.failure;

    return Scaffold(
      appBar: AppBar(title: Text(isArabic ? 'إنشاء حساب' : 'Create Account')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: _awaitingOtp
                  ? _buildOtpForm(context, isArabic, failure)
                  : _buildRegistrationForm(
                      context,
                      l10n.appTitle,
                      isArabic,
                      failure,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRegistrationForm(
    BuildContext context,
    String appTitle,
    bool isArabic,
    AuthFailure? failure,
  ) {
    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('register_form_column'),
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(
            Icons.person_add_outlined,
            size: 64,
            color: AppColors.primary,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            isArabic ? 'انضم إلى $appTitle' : 'Join $appTitle',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            isArabic
                ? 'أنشئ حسابك لبدء تتبع أموالك بالجنيه المصري.'
                : 'Create your account to start tracking your finances.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (failure != null) ...[
            AuthMessageBanner(
              key: const Key('register_error_banner'),
              icon: Icons.error_outline_rounded,
              color: AppColors.error,
              message: _localizedRegisterFailure(failure, isArabic),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          TextFormField(
            key: const Key('register_name_field'),
            controller: _nameController,
            enabled: !_controller.isLoading,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            decoration: InputDecoration(
              labelText: isArabic
                  ? 'الاسم (اختياري)'
                  : 'Display Name (optional)',
              prefixIcon: const Icon(Icons.person_outline),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            key: const Key('register_email_field'),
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
            key: const Key('register_password_field'),
            controller: _passwordController,
            enabled: !_controller.isLoading,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            validator: (v) =>
                AuthValidators.validatePassword(v, isArabic: isArabic),
            decoration: InputDecoration(
              labelText: isArabic ? 'كلمة المرور' : 'Password',
              prefixIcon: const Icon(Icons.lock_outline),
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            key: const Key('register_confirm_password_field'),
            controller: _confirmPasswordController,
            enabled: !_controller.isLoading,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitRegistration(),
            validator: (v) => AuthValidators.validateConfirmPassword(
              v,
              _passwordController.text,
              isArabic: isArabic,
            ),
            decoration: InputDecoration(
              labelText: isArabic ? 'تأكيد كلمة المرور' : 'Confirm Password',
              prefixIcon: const Icon(Icons.lock_reset_outlined),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton(
            key: const Key('register_submit_button'),
            onPressed: _controller.isLoading ? null : _submitRegistration,
            child: _controller.isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.onPrimary,
                    ),
                  )
                : Text(isArabic ? 'إنشاء الحساب' : 'Create Account'),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            key: const Key('register_to_login_button'),
            onPressed: _controller.isLoading
                ? null
                : () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(AppRoutes.login);
                    }
                  },
            child: Text(
              isArabic
                  ? 'لديك حساب بالفعل؟ تسجيل الدخول'
                  : 'Already have an account? Sign In',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOtpForm(
    BuildContext context,
    bool isArabic,
    AuthFailure? failure,
  ) {
    final targetEmail =
        _controller.pendingConfirmationEmail ?? _emailController.text.trim();

    return Form(
      key: _otpFormKey,
      child: Column(
        key: const ValueKey('otp_form_column'),
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(
            Icons.mark_email_read_outlined,
            size: 64,
            color: AppColors.primary,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            isArabic ? 'تأكيد البريد الإلكتروني' : 'Verify Your Email',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            isArabic
                ? 'أدخل رمز التحقق المرسل إلى $targetEmail'
                : 'Enter the verification code sent to $targetEmail',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (failure != null) ...[
            AuthMessageBanner(
              key: const Key('otp_error_banner'),
              icon: Icons.error_outline_rounded,
              color: AppColors.error,
              message: _localizedRegisterFailure(failure, isArabic),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (_statusMessage != null) ...[
            AuthMessageBanner(
              key: const Key('otp_status_banner'),
              icon: Icons.check_circle_outline_rounded,
              color: AppColors.success,
              message: _statusMessage!,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          TextFormField(
            key: const Key('register_otp_field'),
            controller: _otpController,
            enabled: !_controller.isLoading,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitOtp(),
            validator: (v) => AuthValidators.validateOtp(v, isArabic: isArabic),
            decoration: InputDecoration(
              labelText: isArabic ? 'رمز التحقق (OTP)' : 'Verification Code',
              prefixIcon: const Icon(Icons.pin_outlined),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton(
            key: const Key('register_verify_otp_button'),
            onPressed: _controller.isLoading ? null : _submitOtp,
            child: _controller.isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.onPrimary,
                    ),
                  )
                : Text(isArabic ? 'تأكيد الرمز' : 'Verify Code'),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            key: const Key('register_resend_otp_button'),
            onPressed: _controller.isLoading ? null : _resendCode,
            child: Text(isArabic ? 'إعادة إرسال الرمز' : 'Resend Code'),
          ),
        ],
      ),
    );
  }
}

String _localizedRegisterFailure(AuthFailure failure, bool isArabic) {
  return switch (failure.code) {
    AuthFailureCode.emailAlreadyInUse =>
      isArabic
          ? 'هذا البريد الإلكتروني مسجل بالفعل.'
          : 'An account with this email already exists.',
    AuthFailureCode.weakPassword =>
      isArabic
          ? 'كلمة المرور ضعيفة جداً. استخدم 8 أحرف على الأقل.'
          : 'Password is too weak. Use at least 8 characters.',
    AuthFailureCode.invalidOtp =>
      isArabic
          ? 'رمز التحقق غير صحيح أو منتهي الصلاحية.'
          : 'Invalid or expired verification code.',
    AuthFailureCode.networkError =>
      isArabic
          ? 'تعذر الاتصال بالشبكة. تحقق من الإنترنت وحاول مرة أخرى.'
          : 'Network unavailable. Check your connection and try again.',
    _ => failure.message,
  };
}
