/// Shared validation helpers for authentication forms.
abstract final class AuthValidators {
  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static String? validateEmail(String? value, {required bool isArabic}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return isArabic
          ? 'يرجى إدخال البريد الإلكتروني.'
          : 'Please enter your email address.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return isArabic
          ? 'صيغة البريد الإلكتروني غير صحيحة.'
          : 'Please enter a valid email address.';
    }
    return null;
  }

  static String? validatePassword(String? value, {required bool isArabic}) {
    final password = value ?? '';
    if (password.isEmpty) {
      return isArabic
          ? 'يرجى إدخال كلمة المرور.'
          : 'Please enter your password.';
    }
    if (password.length < 8) {
      return isArabic
          ? 'يجب أن تتكون كلمة المرور من 8 أحرف على الأقل.'
          : 'Password must be at least 8 characters.';
    }
    return null;
  }

  static String? validateConfirmPassword(
    String? value,
    String password, {
    required bool isArabic,
  }) {
    if ((value ?? '').isEmpty) {
      return isArabic
          ? 'يرجى تأكيد كلمة المرور.'
          : 'Please confirm your password.';
    }
    if (value != password) {
      return isArabic
          ? 'كلمتا المرور غير متطابقتين.'
          : 'Passwords do not match.';
    }
    return null;
  }

  static String? validateOtp(String? value, {required bool isArabic}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return isArabic
          ? 'يرجى إدخال رمز التحقق.'
          : 'Please enter the verification code.';
    }
    if (trimmed.length < 6) {
      return isArabic
          ? 'رمز التحقق يجب أن يكون 6 أرقام على الأقل.'
          : 'Verification code must be at least 6 characters.';
    }
    return null;
  }
}
