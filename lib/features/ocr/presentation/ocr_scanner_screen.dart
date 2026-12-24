import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/gradient_primary_button.dart';
import '../../transactions/presentation/transactions_controller.dart';
import '../../transactions/presentation/transactions_provider.dart';
import '../data/receipt_draft_repository_impl.dart';
import '../data/receipt_image_picker_service.dart';
import '../data/receipt_ocr_extractor.dart';
import '../domain/receipt_draft.dart';
import 'draft_review_screen.dart';

/// OCR Receipt Scanner screen with real `image_picker` capture, on-device
/// ML Kit OCR extraction, and `receipt_drafts` (`status = 'draft'`) persistence.
class OcrScannerScreen extends StatefulWidget {
  const OcrScannerScreen({
    super.key,
    this.imagePicker,
    this.ocrExtractor,
    this.draftRepository,
    this.scanDelay = const Duration(milliseconds: 400),
  });

  final ReceiptImagePicker? imagePicker;
  final ReceiptOcrExtractor? ocrExtractor;
  final ReceiptDraftRepository? draftRepository;
  final Duration scanDelay;

  @override
  State<OcrScannerScreen> createState() => _OcrScannerScreenState();
}

class _OcrScannerScreenState extends State<OcrScannerScreen>
    with SingleTickerProviderStateMixin {
  bool _isScanning = false;
  bool _isPicking = false;
  PickedReceiptImage? _pickedImage;
  late final ReceiptImagePicker _imagePicker;
  late final ReceiptOcrExtractor _ocrExtractor;
  late final ReceiptDraftRepository _draftRepository;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _imagePicker = widget.imagePicker ?? ImagePickerReceiptService();
    _ocrExtractor = widget.ocrExtractor ?? const ReceiptOcrExtractorService();
    _draftRepository = widget.draftRepository ?? ReceiptDraftRepository();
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

  String _resolveOwnerId() {
    final inherited = TransactionsProvider.maybeOf(context);
    if (inherited != null && inherited.ownerId.isNotEmpty) {
      return inherited.ownerId;
    }
    try {
      final ownerId = context.read<TransactionsController>().ownerId;
      if (ownerId.isNotEmpty) return ownerId;
    } catch (_) {}
    return 'mock-user';
  }

  Future<bool> _pickReceiptImage(
    ImageSource source, {
    bool notifyIfCancelled = false,
  }) async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    setState(() => _isPicking = true);
    try {
      final picked = await _imagePicker.pickImage(source);
      if (!mounted) return false;
      if (picked != null) {
        ScaffoldMessenger.of(context).clearSnackBars();
        setState(() => _pickedImage = picked);
        return true;
      }
      if (notifyIfCancelled) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'لم يتم التقاط صورة — التقط الفاتورة بالكاميرا أو اخترها من المعرض'
                  : 'No photo captured — take a receipt photo or pick one from Gallery',
            ),
          ),
        );
      }
      return false;
    } on ReceiptImagePickerException catch (e) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تعذر فتح ${source == ImageSource.camera ? 'الكاميرا' : 'المعرض'}: ${e.message}'
                : 'Could not access ${source.name}: ${e.message}',
          ),
          backgroundColor: AppColors.expense,
        ),
      );
      return false;
    } catch (_) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تعذر تشغيل الكاميرا على هذا الجهاز — يمكنك الاختيار من المعرض'
                : 'Could not open camera on this device — try picking from Gallery',
          ),
          backgroundColor: AppColors.expense,
        ),
      );
      return false;
    } finally {
      if (mounted) {
        setState(() => _isPicking = false);
      }
    }
  }

  Future<void> _startScan() async {
    // Open the real camera if no image is selected yet — never simulate a fake receipt.
    if (_pickedImage == null) {
      final picked = await _pickReceiptImage(
        ImageSource.camera,
        notifyIfCancelled: true,
      );
      if (!picked || !mounted || _pickedImage == null) {
        return;
      }
    }

    setState(() => _isScanning = true);
    if (widget.scanDelay > Duration.zero) {
      _pulseController.repeat(reverse: true);
      await Future<void>.delayed(widget.scanDelay);
      _pulseController.stop();
      _pulseController.reset();
    }

    if (!mounted) return;
    final ownerId = _resolveOwnerId();

    final ReceiptDraft savedDraft;
    try {
      final extracted = await _ocrExtractor.extractDraft(
        ownerId: ownerId,
        image: _pickedImage,
      );
      savedDraft = await _draftRepository.saveDraft(extracted);
    } finally {
      if (mounted) {
        setState(() => _isScanning = false);
      }
    }

    if (!mounted) return;
    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => DraftReviewScreen(
          draft: savedDraft,
          draftRepository: _draftRepository,
        ),
      ),
    );

    if (!mounted) return;
    setState(() => _pickedImage = null);
    if (confirmed == true) {
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        if (router.canPop()) router.pop();
      } else {
        await Navigator.of(context).maybePop();
      }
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
        ? 'التقط صورة الفاتورة بالكاميرا أو اخترها من المعرض لقراءة بياناتها'
        : 'Take a photo of the receipt or pick one from Gallery to scan';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () {
            final router = GoRouter.maybeOf(context);
            if (router != null) {
              if (router.canPop()) {
                router.pop();
              } else {
                router.go(AppRoutes.accounts);
              }
            } else {
              Navigator.of(context).maybePop();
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
                          color: _isScanning
                              ? AppColors.primary
                              : (_pickedImage != null
                                    ? AppColors.mint
                                    : borderColor),
                          width: (_isScanning || _pickedImage != null) ? 2 : 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (_pickedImage?.bytes != null)
                            Positioned.fill(
                              child: Opacity(
                                opacity: _isScanning ? 0.35 : 0.92,
                                child: Image.memory(
                                  _pickedImage!.bytes!,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ..._buildCornerMarkers(),
                          if (_isScanning)
                            Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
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
                                ],
                              ),
                            )
                          else if (_pickedImage != null) ...[
                            if (_pickedImage!.bytes == null)
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.image_outlined,
                                    size: 52,
                                    color: AppColors.mint,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    _pickedImage!.name,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            Positioned(
                              bottom: 14,
                              left: 14,
                              right: 14,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.background.withValues(
                                    alpha: 0.85,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.mint.withValues(
                                      alpha: 0.45,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.check_circle_outline_rounded,
                                      color: AppColors.mint,
                                      size: 17,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _pickedImage!.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        color: AppColors.expense,
                                        size: 18,
                                      ),
                                      onPressed: () =>
                                          setState(() => _pickedImage = null),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ] else
                            Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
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
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: (_isScanning || _isPicking)
                          ? null
                          : () => _pickReceiptImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: Text(
                        isArabic ? 'اختيار من المعرض' : 'Gallery',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: (_isScanning || _isPicking)
                          ? null
                          : () => _pickReceiptImage(ImageSource.camera),
                      icon: const Icon(Icons.photo_camera_outlined, size: 18),
                      label: Text(
                        isArabic ? 'الكاميرا' : 'Camera',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GradientPrimaryButton(
                label: _isScanning ? scanningText : scanActionText,
                onPressed: (_isScanning || _isPicking) ? null : _startScan,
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
    final color = _isScanning
        ? AppColors.primary
        : (_pickedImage != null ? AppColors.mint : AppColors.primaryLight);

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
