import 'package:flutter/material.dart';

import '../../../../core/localization/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/supabase_config.dart';
import '../auth_controller.dart';

/// Shared "Continue with Google" button + divider used identically on Login
/// and Register screens.
///
/// Observes app lifecycle so returning from the external OAuth browser without
/// signing in resets the loading state cleanly with no error banner.
class GoogleSignInSection extends StatefulWidget {
  const GoogleSignInSection({
    super.key,
    required this.authController,
    this.isSupportedOverride,
  });

  final AuthController authController;

  /// Test hook to simulate unsupported desktop platforms (e.g. Windows).
  final bool? isSupportedOverride;

  @override
  State<GoogleSignInSection> createState() => _GoogleSignInSectionState();
}

class _GoogleSignInSectionState extends State<GoogleSignInSection>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        widget.authController.isAwaitingOAuth) {
      // Delay briefly so a deep-link callback arriving on resume wins first.
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        if (!mounted) return;
        if (widget.authController.isAwaitingOAuth &&
            !widget.authController.isAuthenticated) {
          widget.authController.cancelPendingOAuth();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSupported =
        widget.isSupportedOverride ?? SupabaseConfig.isGoogleSignInSupported;
    final isLoading = widget.authController.isLoading;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 22),
        Row(
          children: [
            const Expanded(child: Divider(color: AppColors.border, height: 1)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                l10n.authOrContinueWith,
                style: const TextStyle(
                  fontSize: AppTypography.fontCaptionSm,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            const Expanded(child: Divider(color: AppColors.border, height: 1)),
          ],
        ),
        const SizedBox(height: 20),
        if (!isSupported)
          Opacity(
            opacity: 0.65,
            child: Tooltip(
              message: l10n.authGoogleUnsupportedPlatform,
              child: Container(
                key: const Key('google_sign_in_unsupported'),
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.surfaceElevated.withValues(alpha: 0.4)
                      : AppColors.lightBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isDark ? AppColors.border : AppColors.lightBorder,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'G',
                      style: TextStyle(
                        fontSize: AppTypography.fontHeadingSm,
                        fontWeight: FontWeight.w700,
                        color: AppColors.googleBlue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l10n.authGoogleUnsupportedPlatform,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: AppTypography.fontCaption,
                          fontWeight: FontWeight.w500,
                          color: isDark
                              ? AppColors.textSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SizedBox(
            height: 46,
            child: OutlinedButton(
              key: const Key('google_sign_in_button'),
              onPressed: isLoading
                  ? null
                  : () {
                      widget.authController.clearError();
                      widget.authController.signInWithGoogle();
                    },
              style: OutlinedButton.styleFrom(
                backgroundColor: isDark
                    ? AppColors.surfaceElevated.withValues(alpha: 0.65)
                    : AppColors.lightBackground,
                side: BorderSide(
                  color: isDark ? AppColors.border : AppColors.lightBorder,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              child: isLoading && widget.authController.isAwaitingOAuth
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.googleBlue,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'G',
                          style: TextStyle(
                            fontSize: AppTypography.fontHeadingSm,
                            fontWeight: FontWeight.w700,
                            color: AppColors.googleBlue,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            l10n.authContinueWithGoogle,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: AppTypography.fontBody,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.textPrimary
                                  : AppColors.lightTextPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
      ],
    );
  }
}
