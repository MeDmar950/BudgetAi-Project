import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/error_state_widget.dart';
import '../../../core/widgets/gradient_primary_button.dart';
import '../data/mock_ocr_data.dart';
import 'draft_review_screen.dart';

/// OCR Receipt Scanner screen simulating a receipt scan with mock data
/// before navigating to the Draft Review & Confirm screen.
class OcrScannerScreen extends StatefulWidget {
  const OcrScannerScreen({super.key});

  @override
  State<OcrScannerScreen> createState() => _OcrScannerScreenState();
}

class _OcrScannerScreenState extends State<OcrScannerScreen>
    with SingleTickerProviderStateMixin {
  bool _isScanning = false;
  bool _scanFailed = false;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _startScan() async {
    setState(() {
      _isScanning = true;
      _scanFailed = false;
    });
    _pulseController.repeat(reverse: true);

    try {
      await Future<void>.delayed(const Duration(seconds: 2));

      final draft = MockOcrData.simulateScan();

      if (!mounted) return;
      setState(() => _isScanning = false);

      final confirmed = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => DraftReviewScreen(draft: draft),
        ),
      );

      if (confirmed == true && mounted && context.canPop()) {
        context.pop();
      }
    } catch (_) {
      if (!mounted) return;
      // Scan/data failure: show the unified error state with Retry.
      setState(() {
        _isScanning = false;
        _scanFailed = true;
      });
    } finally {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final l10n = context.l10n;

    final cardColor = isDark
        ? AppColors.surfaceCard
        : AppColors.lightSurfaceCard;
    final elevatedColor = isDark
        ? AppColors.surfaceElevated
        : AppColors.lightBackground;
    final borderColor = isDark ? AppColors.border : AppColors.lightBorder;
    final textPrimary = isDark
        ? AppColors.textPrimary
        : AppColors.lightTextPrimary;
    final textSecondary = isDark
        ? AppColors.textSecondary
        : AppColors.lightTextSecondary;

    final titleText = isArabic ? 'ماسح الفواتير (OCR)' : 'OCR Receipt Scanner';
    final scanningText = isArabic
        ? 'جاري مسح الفاتورة...'
        : 'Scanning receipt...';
    final scanActionText = isArabic ? 'مسح فاتورة' : 'Scan Receipt';
    final placeReceiptText = isArabic
        ? 'ضع الفاتورة داخل الإطار لمسحها واستخراج البيانات'
        : 'Place the receipt inside the frame to scan and extract details';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.accounts);
            }
          },
        ),
        title: Text(titleText),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warningContainer,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  isArabic ? 'مسودة آمنة' : 'DRAFT',
                  style: const TextStyle(
                    color: AppColors.warning,
                    fontSize: AppTypography.fontCaptionSm,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 3 / 4,
                    child: Container(
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _isScanning ? AppColors.primary : borderColor,
                          width: _isScanning ? 2 : 1,
                        ),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          ..._buildCornerMarkers(),
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (_isScanning) ...[
                                  AnimatedBuilder(
                                    animation: _pulseAnimation,
                                    builder: (context, child) {
                                      return Transform.scale(
                                        scale: _pulseAnimation.value,
                                        child: child,
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(22),
                                      decoration: const BoxDecoration(
                                        color: AppColors.primaryContainer,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.document_scanner_outlined,
                                        size: 46,
                                        color: AppColors.primaryLight,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  Text(
                                    scanningText,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: AppColors.primaryLight,
                                      fontSize: AppTypography.fontTitleSm,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  const SizedBox(
                                    width: 140,
                                    child: LinearProgressIndicator(
                                      color: AppColors.primary,
                                      backgroundColor:
                                          AppColors.surfaceElevated,
                                    ),
                                  ),
                                ] else ...[
                                  Container(
                                    padding: const EdgeInsets.all(22),
                                    decoration: BoxDecoration(
                                      color: elevatedColor,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: borderColor),
                                    ),
                                    child: const Icon(
                                      Icons.receipt_long_outlined,
                                      size: 44,
                                      color: AppColors.primaryLight,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  Text(
                                    placeReceiptText,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontSize: AppTypography.fontBodyLg,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    l10n.ocrDraftNotice,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: textSecondary,
                                      fontSize: AppTypography.fontBodySm,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_scanFailed)
                ErrorStateWidget(
                  message: l10n.dataLoadError,
                  retryLabel: l10n.retry,
                  onRetry: _startScan,
                ),
              const SizedBox(height: 18),
              GradientPrimaryButton(
                label: _isScanning ? scanningText : scanActionText,
                onPressed: _isScanning ? null : _startScan,
                isLoading: _isScanning,
                leadingIcon: _isScanning
                    ? null
                    : const Icon(
                        Icons.camera_alt_outlined,
                        size: 20,
                        color: AppColors.onPrimary,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildCornerMarkers() {
    const markerSize = 24.0;
    const markerThickness = 3.0;
    final color = _isScanning ? AppColors.primary : AppColors.primaryLight;

    Widget corner({required Alignment alignment}) {
      return Positioned(
        top: alignment.y < 0 ? 14 : null,
        bottom: alignment.y > 0 ? 14 : null,
        left: alignment.x < 0 ? 14 : null,
        right: alignment.x > 0 ? 14 : null,
        child: Container(
          width: markerSize,
          height: markerSize,
          decoration: BoxDecoration(
            border: Border(
              top: alignment.y < 0
                  ? BorderSide(color: color, width: markerThickness)
                  : BorderSide.none,
              bottom: alignment.y > 0
                  ? BorderSide(color: color, width: markerThickness)
                  : BorderSide.none,
              left: alignment.x < 0
                  ? BorderSide(color: color, width: markerThickness)
                  : BorderSide.none,
              right: alignment.x > 0
                  ? BorderSide(color: color, width: markerThickness)
                  : BorderSide.none,
            ),
          ),
        ),
      );
    }

    return [
      corner(alignment: Alignment.topLeft),
      corner(alignment: Alignment.topRight),
      corner(alignment: Alignment.bottomLeft),
      corner(alignment: Alignment.bottomRight),
    ];
  }
}
