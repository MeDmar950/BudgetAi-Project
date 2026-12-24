import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/state/budget_ai_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/figma_components.dart';
import '../data/receipt_image_picker_service.dart';
import '../data/receipt_ocr_extractor.dart';
import '../domain/receipt_draft.dart';
import 'draft_review_screen.dart';

/// OCR Receipt Scanner screen with real `image_picker` intake, draft persistence
/// in `receipt_drafts` (`is_draft = true`), and explicit review before posting.
class OcrScannerScreen extends StatefulWidget {
  const OcrScannerScreen({
    super.key,
    this.imagePicker,
    this.ocrExtractor,
    this.scanDelay = const Duration(milliseconds: 500),
  });

  final ReceiptImagePicker? imagePicker;
  final ReceiptOcrExtractor? ocrExtractor;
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
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _imagePicker = widget.imagePicker ?? ImagePickerReceiptService();
    _ocrExtractor = widget.ocrExtractor ?? const ReceiptOcrExtractorService();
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
    // CRITICAL UX & ACCURACY FIX:
    // Never silently fall back to a random mock receipt when no image is selected.
    // Open the real camera first so the user captures a real receipt photo.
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

    final controller = BudgetAiScope.maybeOf(context);
    final ownerId = controller?.ownerId ?? 'demo-user-001';

    final ReceiptDraft savedDraft;
    try {
      final extractedDraft = await _ocrExtractor.extractDraft(
        ownerId: ownerId,
        image: _pickedImage,
      );

      // CRITICAL INVARIANT: Always persist OCR output in `receipt_drafts` with `is_draft = true`.
      // No balances or live transactions are modified until confirmed in DraftReviewScreen.
      savedDraft = controller != null
          ? await controller.saveReceiptDraft(extractedDraft)
          : extractedDraft.copyWith(
              isDraft: true,
              status: ReceiptDraftStatus.draft,
            );
    } finally {
      if (mounted) {
        setState(() => _isScanning = false);
      }
    }

    if (!mounted) return;

    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => DraftReviewScreen(draft: savedDraft),
      ),
    );

    if (!mounted) return;
    setState(() => _pickedImage = null);
    if (confirmed == true) {
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        if (router.canPop()) {
          router.pop();
        }
      } else {
        await Navigator.of(context).maybePop();
      }
    }
  }

  Future<void> _openSavedDraftsSheet(
    BudgetAiController controller,
    bool isArabic,
  ) async {
    final pending = controller.pendingReceiptDrafts;
    final selected = await showModalBottomSheet<ReceiptDraft>(
      context: context,
      backgroundColor: AppColors.adaptiveCard(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final textPrimary = AppColors.adaptiveTextPrimary(ctx);
        final textSecondary = AppColors.adaptiveTextSecondary(ctx);
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.drafts_outlined,
                    color: AppColors.warning,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isArabic
                        ? 'المسودات المحفوظة (${pending.length})'
                        : 'Saved Drafts (${pending.length})',
                    style: TextStyle(
                      color: textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                isArabic
                    ? 'محفوظة في receipt_drafts (is_draft = true) ولا تؤثر على الرصيد.'
                    : 'Stored in receipt_drafts (is_draft = true) with zero balance impact.',
                style: TextStyle(color: textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 12),
              if (pending.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      isArabic
                          ? 'لا توجد مسودات بانتظار المراجعة'
                          : 'No pending drafts waiting for review',
                      style: TextStyle(color: textSecondary, fontSize: 13),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: pending.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      color: AppColors.adaptiveBorder(ctx),
                    ),
                    itemBuilder: (_, idx) {
                      final d = pending[idx];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.warningContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.receipt_long_outlined,
                            color: AppColors.warning,
                            size: 18,
                          ),
                        ),
                        title: Text(
                          d.detectedMerchant ??
                              (isArabic ? 'فاتورة مسودة' : 'Draft Receipt'),
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          controller.formatMoney(
                            d.extractedAmount,
                            isArabic: isArabic,
                          ),
                          style: TextStyle(color: textSecondary, fontSize: 12),
                        ),
                        trailing: const StatusPill(
                          label: 'is_draft',
                          color: AppColors.warning,
                          fontSize: 10,
                        ),
                        onTap: () => Navigator.of(ctx).pop(d),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );

    if (selected != null && mounted) {
      await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => DraftReviewScreen(draft: selected),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = BudgetAiScope.maybeOf(context);
    final pendingCount = controller?.pendingReceiptDrafts.length ?? 0;
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            FigmaSubHeader(
              title: l10n.ocrScannerTitle,
              onBack: () {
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
              trailing: controller != null && pendingCount > 0
                  ? InkWell(
                      onTap: () => _openSavedDraftsSheet(controller, isArabic),
                      borderRadius: BorderRadius.circular(999),
                      child: StatusPill(
                        icon: Icons.drafts_outlined,
                        label: isArabic
                            ? 'مسودات ($pendingCount)'
                            : 'Drafts ($pendingCount)',
                        color: AppColors.warning,
                        fontSize: 10.5,
                      ),
                    )
                  : StatusPill(
                      label: isArabic ? 'مسودة آمنة' : 'DRAFT',
                      color: AppColors.warning,
                      fontSize: 10,
                    ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                child: Column(
                  children: [
                    // Viewfinder / Image Preview Area
                    Expanded(
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: 3 / 4,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.adaptiveCard(context),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _isScanning
                                    ? AppColors.primary
                                    : (_pickedImage != null
                                          ? AppColors.mint
                                          : AppColors.adaptiveBorder(context)),
                                width: (_isScanning || _pickedImage != null)
                                    ? 2
                                    : 1,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Show picked receipt image if selected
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
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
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
                                          l10n.ocrScanning,
                                          style: const TextStyle(
                                            color: AppColors.primaryLight,
                                            fontSize: 16,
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
                                  // Filename + Clear overlay for selected image
                                  if (_pickedImage!.bytes == null)
                                    Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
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
                                        color: AppColors.background.withAlpha(
                                          215,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: AppColors.mint.withAlpha(110),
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
                                            visualDensity:
                                                VisualDensity.compact,
                                            tooltip: isArabic
                                                ? 'إزالة الصورة'
                                                : 'Remove image',
                                            icon: const Icon(
                                              Icons.close_rounded,
                                              color: AppColors.expense,
                                              size: 18,
                                            ),
                                            onPressed: () => setState(
                                              () => _pickedImage = null,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ] else
                                  Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(22),
                                          decoration: BoxDecoration(
                                            color: AppColors.adaptiveElevated(
                                              context,
                                            ),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: AppColors.adaptiveBorder(
                                                context,
                                              ),
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.receipt_long_outlined,
                                            size: 44,
                                            color: AppColors.primaryLight,
                                          ),
                                        ),
                                        const SizedBox(height: 18),
                                        Text(
                                          l10n.ocrPlaceReceipt,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: textPrimary,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          l10n.ocrDraftNotice,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: textSecondary,
                                            fontSize: 12.5,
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
                    const SizedBox(height: 14),

                    // Real image_picker buttons (Gallery & Camera)
                    Row(
                      children: [
                        Expanded(
                          child: FigmaOutlineButton(
                            label: isArabic ? 'اختيار من المعرض' : 'Gallery',
                            icon: const Icon(Icons.photo_library_outlined),
                            onPressed: (_isScanning || _isPicking)
                                ? null
                                : () => _pickReceiptImage(ImageSource.gallery),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FigmaOutlineButton(
                            label: isArabic ? 'الكاميرا' : 'Camera',
                            icon: const Icon(Icons.photo_camera_outlined),
                            onPressed: (_isScanning || _isPicking)
                                ? null
                                : () => _pickReceiptImage(ImageSource.camera),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Primary Scan / Extract Draft Button
                    SizedBox(
                      width: double.infinity,
                      child: FigmaGlowButton(
                        label: _isScanning
                            ? l10n.ocrScanning
                            : l10n.ocrScanReceipt,
                        onPressed: (_isScanning || _isPicking)
                            ? null
                            : _startScan,
                        isLoading: _isScanning,
                        icon: _isScanning
                            ? null
                            : const Icon(Icons.document_scanner_outlined),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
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
