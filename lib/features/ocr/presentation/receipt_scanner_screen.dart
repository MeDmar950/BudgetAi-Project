import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/localization/localization_extensions.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../transactions/presentation/transactions_controller.dart';
import '../../transactions/presentation/transactions_provider.dart';
import '../data/receipt_draft_repository_impl.dart';
import '../data/receipt_image_picker_service.dart';
import '../data/receipt_ocr_extractor.dart';
import '../domain/receipt_draft.dart';
import 'draft_review_screen.dart';

/// BudgetAI AI Receipt Scanner screen matching Figma node `1:266`, powered by
/// real `image_picker` camera/gallery capture, on-device ML Kit OCR extraction,
/// and `receipt_drafts` persistence (`status = 'draft'`) before confirming.
class ReceiptScannerScreen extends StatefulWidget {
  const ReceiptScannerScreen({
    super.key,
    this.imagePicker,
    this.ocrExtractor,
    this.draftRepository,
  });

  final ReceiptImagePicker? imagePicker;
  final ReceiptOcrExtractor? ocrExtractor;
  final ReceiptDraftRepository? draftRepository;

  @override
  State<ReceiptScannerScreen> createState() => _ReceiptScannerScreenState();
}

class _ReceiptScannerScreenState extends State<ReceiptScannerScreen> {
  bool _flashOn = false;
  bool _itemsExpanded = true;
  bool _isProcessing = false;

  PickedReceiptImage? _pickedImage;
  ReceiptDraft? _activeDraft;
  List<ReceiptDraft> _savedDrafts = const [];

  late final ReceiptImagePicker _imagePicker;
  late final ReceiptOcrExtractor _ocrExtractor;
  late final ReceiptDraftRepository _draftRepository;

  @override
  void initState() {
    super.initState();
    _imagePicker = widget.imagePicker ?? ImagePickerReceiptService();
    _ocrExtractor = widget.ocrExtractor ?? const ReceiptOcrExtractorService();
    _draftRepository = widget.draftRepository ?? ReceiptDraftRepository();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSavedDrafts());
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

  Future<void> _loadSavedDrafts() async {
    if (!mounted) return;
    final drafts = await _draftRepository.getDrafts(ownerId: _resolveOwnerId());
    if (mounted) {
      setState(() => _savedDrafts = drafts);
    }
  }

  Future<void> _captureAndExtract(ImageSource source) async {
    if (_isProcessing) return;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    setState(() => _isProcessing = true);

    try {
      final picked = await _imagePicker.pickImage(source);
      if (!mounted) return;
      if (picked == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'لم يتم اختيار صورة — التقط الفاتورة بالكاميرا أو اخترها من المعرض'
                  : 'No photo selected — capture with Camera or pick from Gallery',
            ),
          ),
        );
        return;
      }

      setState(() => _pickedImage = picked);

      final extracted = await _ocrExtractor.extractDraft(
        ownerId: _resolveOwnerId(),
        image: picked,
      );
      final savedDraft = await _draftRepository.saveDraft(extracted);
      final refreshed = await _draftRepository.getDrafts(
        ownerId: _resolveOwnerId(),
      );

      if (!mounted) return;
      setState(() {
        _activeDraft = savedDraft;
        _savedDrafts = refreshed;
      });
    } on ReceiptImagePickerException catch (e) {
      if (!mounted) return;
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
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تعذر تشغيل الكاميرا — يمكنك اختيار صورة الفاتورة من المعرض'
                : 'Could not open camera — try picking a receipt photo from Gallery',
          ),
          backgroundColor: AppColors.expense,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _openDraftReview(ReceiptDraft draft) async {
    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            DraftReviewScreen(draft: draft, draftRepository: _draftRepository),
      ),
    );
    if (!mounted) return;
    await _loadSavedDrafts();
    if (!mounted) return;
    if (confirmed == true) {
      setState(() {
        _pickedImage = null;
        _activeDraft = null;
      });
      final router = GoRouter.maybeOf(context);
      if (router != null && router.canPop()) {
        router.pop();
      }
    } else if (confirmed == false) {
      setState(() {
        _pickedImage = null;
        _activeDraft = null;
      });
    }
  }

  Future<void> _openSavedDraftsSheet(bool isArabic) async {
    final selected = await showModalBottomSheet<ReceiptDraft>(
      context: context,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isArabic
                  ? 'مسودات الفواتير (${_savedDrafts.length})'
                  : 'Saved Receipt Drafts (${_savedDrafts.length})',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: AppTypography.fontTitleSm,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isArabic
                  ? 'محفوظة في receipt_drafts ولا تؤثر على الرصيد قبل التأكيد.'
                  : 'Saved in receipt_drafts as isolated drafts until confirmed.',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: AppTypography.fontCaption,
              ),
            ),
            const SizedBox(height: 12),
            if (_savedDrafts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text(
                    isArabic
                        ? 'لا توجد مسودات قيد المراجعة'
                        : 'No pending receipt drafts',
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _savedDrafts.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: AppColors.borderSubtle),
                  itemBuilder: (_, idx) {
                    final d = _savedDrafts[idx];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.receipt_long_outlined,
                        color: AppColors.warning,
                      ),
                      title: Text(
                        d.detectedMerchant ??
                            (isArabic ? 'فاتورة مسودة' : 'Draft Receipt'),
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                      subtitle: Text(
                        d.extractedAmount.isPositive
                            ? context.formatMoney(d.extractedAmount)
                            : (isArabic
                                  ? 'بانتظار إدخال المبلغ'
                                  : 'Amount pending'),
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      onTap: () => Navigator.of(ctx).pop(d),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      await _openDraftReview(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localeCode = isArabic ? 'ar' : 'en';
    final draft = _activeDraft;
    final previewBytes = draft?.imageBytes ?? _pickedImage?.bytes;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.background
          : AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            FigmaSubHeader(
              title: isArabic ? 'الماسح الذكي للإيصالات' : 'AI Receipt Scanner',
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
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_savedDrafts.isNotEmpty) ...[
                    InkWell(
                      onTap: () => _openSavedDraftsSheet(isArabic),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warningContainer,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.warning.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          isArabic
                              ? 'المسودات (${_savedDrafts.length})'
                              : 'Drafts (${_savedDrafts.length})',
                          style: const TextStyle(
                            color: AppColors.warning,
                            fontSize: AppTypography.fontCaptionSm,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Material(
                    color: _flashOn
                        ? AppColors.primaryContainer
                        : (isDark
                              ? AppColors.surfaceElevated
                              : AppColors.lightBackground),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => setState(() => _flashOn = !_flashOn),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _flashOn
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: Icon(
                          _flashOn
                              ? Icons.flash_on_rounded
                              : Icons.flash_off_rounded,
                          size: 16,
                          color: _flashOn
                              ? AppColors.primaryLight
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 448),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Outer Viewfinder Canvas
                        Container(
                          height: 244,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppColors.scannerBgTop,
                                AppColors.scannerBgMid,
                                AppColors.scannerBgBottom,
                              ],
                            ),
                            border: Border.all(
                              color: draft != null
                                  ? AppColors.mint
                                  : AppColors.aiCardBorder,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: AppColors.aiCardGlow,
                                blurRadius: 28,
                                spreadRadius: -6,
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Stack(
                              children: [
                                if (previewBytes != null)
                                  Positioned.fill(
                                    child: Opacity(
                                      opacity: _isProcessing ? 0.35 : 0.85,
                                      child: Image.memory(
                                        previewBytes,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                Positioned.fill(
                                  child: CustomPaint(
                                    painter: _ScannerReticlePainter(),
                                  ),
                                ),
                                if (_isProcessing)
                                  Positioned(
                                    left: 26,
                                    right: 26,
                                    top: 112,
                                    child: Container(
                                      height: 2,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            AppColors.mint.withValues(alpha: 0),
                                            AppColors.mint,
                                            AppColors.primaryLight,
                                            AppColors.mint.withValues(alpha: 0),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                // Top HUD Pills
                                Positioned(
                                  top: 12,
                                  left: 12,
                                  right: 12,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: CopilotStatusChip(
                                          label: _isProcessing
                                              ? (isArabic
                                                    ? 'جاري الفحص...'
                                                    : 'SCANNING...')
                                              : (isArabic
                                                    ? 'كاميرا + OCR'
                                                    : 'CAMERA OCR'),
                                          compact: true,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.surface.withValues(
                                            alpha: 0.85,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color: AppColors.border,
                                          ),
                                        ),
                                        child: Text(
                                          draft != null
                                              ? 'is_draft'
                                              : 'OCR READY',
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.mono(
                                            fontSize:
                                                AppTypography.fontCaptionSm,
                                            fontWeight: FontWeight.w600,
                                            color: draft != null
                                                ? AppColors.warning
                                                : AppColors.primaryLight,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_isProcessing)
                                  const Center(
                                    child: CircularProgressIndicator(
                                      color: AppColors.mint,
                                    ),
                                  )
                                else if (previewBytes == null)
                                  Center(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 28,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.camera_alt_outlined,
                                            size: 38,
                                            color: AppColors.primaryLight,
                                          ),
                                          const SizedBox(height: 10),
                                          Text(
                                            isArabic
                                                ? 'اضغط على الكاميرا أو المعرض لفحص الفاتورة الفعلية'
                                                : 'Tap Camera or Gallery to scan a real receipt',
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              color: AppColors.textPrimary,
                                              fontSize:
                                                  AppTypography.fontBodySm,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                // Bottom Status Pill
                                Positioned(
                                  bottom: 12,
                                  left: 12,
                                  right: 12,
                                  child: Center(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.surface.withValues(
                                          alpha: 0.9,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        border: Border.all(
                                          color: draft != null
                                              ? AppColors.mintBorder
                                              : AppColors.border,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            draft != null
                                                ? Icons
                                                      .check_circle_outline_rounded
                                                : Icons
                                                      .document_scanner_outlined,
                                            size: 13,
                                            color: draft != null
                                                ? AppColors.mint
                                                : AppColors.primaryLight,
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              draft != null
                                                  ? (isArabic
                                                        ? 'تم استخراج البيانات كمسودة آمنة'
                                                        : 'Extracted & Saved as Draft')
                                                  : (isArabic
                                                        ? 'جاهز لتصوير الفاتورة'
                                                        : 'Ready to capture receipt'),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize:
                                                    AppTypography.fontCaption,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Real Camera & Gallery Capture Controls
                        Row(
                          children: [
                            Expanded(
                              child: GlassCard(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                onTap: _isProcessing
                                    ? null
                                    : () => _captureAndExtract(
                                        ImageSource.camera,
                                      ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.photo_camera_outlined,
                                      size: 17,
                                      color: AppColors.mint,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      isArabic ? 'الكاميرا' : 'Camera',
                                      style: const TextStyle(
                                        fontSize: AppTypography.fontBodySm,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: GlassCard(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                onTap: _isProcessing
                                    ? null
                                    : () => _captureAndExtract(
                                        ImageSource.gallery,
                                      ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.photo_library_outlined,
                                      size: 17,
                                      color: AppColors.primaryLight,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      isArabic ? 'المعرض' : 'Gallery',
                                      style: const TextStyle(
                                        fontSize: AppTypography.fontBodySm,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Glassmorphic Extraction Sheet
                        GlassCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Center(
                                child: Container(
                                  width: 40,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: AppColors.border,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),

                              // AI Extraction Status Pill (Draft Guardrail)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.warningContainer.withValues(
                                    alpha: 0.35,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.warning.withValues(
                                      alpha: 0.35,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.shield_outlined,
                                      size: 16,
                                      color: AppColors.warning,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        l10n.ocrDraftNotice,
                                        style: const TextStyle(
                                          fontSize: AppTypography.fontCaption,
                                          height: 1.35,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),

                              if (draft != null) ...[
                                // Real Extracted Amount & Merchant Bento Row
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 7,
                                      child: Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? AppColors.inputSurface
                                              : AppColors.lightBackground,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color: AppColors.borderSubtle,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  width: 32,
                                                  height: 32,
                                                  decoration:
                                                      const BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        color: AppColors
                                                            .surfaceElevated,
                                                      ),
                                                  child: const Icon(
                                                    Icons.store_outlined,
                                                    size: 16,
                                                    color:
                                                        AppColors.primaryLight,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        draft.detectedMerchant ??
                                                            (isArabic
                                                                ? 'تاجر غير محدد'
                                                                : 'Unidentified Merchant'),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontSize:
                                                              AppTypography
                                                                  .fontBody,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: isDark
                                                              ? AppColors
                                                                    .textPrimary
                                                              : AppColors
                                                                    .lightTextPrimary,
                                                        ),
                                                      ),
                                                      Text(
                                                        draft.suggestedCategory ??
                                                            'Other',
                                                        style: const TextStyle(
                                                          fontSize: AppTypography
                                                              .fontCaptionSm,
                                                          color: AppColors
                                                              .textMuted,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 10),
                                            const Divider(
                                              color: AppColors.borderSubtle,
                                              height: 1,
                                            ),
                                            const SizedBox(height: 8),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  isArabic
                                                      ? 'الحالة'
                                                      : 'Status',
                                                  style: const TextStyle(
                                                    fontSize: AppTypography
                                                        .fontCaptionSm,
                                                    color: AppColors.textMuted,
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                Flexible(
                                                  child: Text(
                                                    isArabic
                                                        ? 'مسودة آمنة'
                                                        : 'Draft',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: AppTypography
                                                          .fontCaptionSm,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: AppColors.warning,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      flex: 5,
                                      child: Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? AppColors.inputSurface
                                              : AppColors.lightBackground,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color: AppColors.borderSubtle,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              isArabic ? 'الإجمالي' : 'TOTAL',
                                              style: const TextStyle(
                                                fontSize:
                                                    AppTypography.fontCaptionSm,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.textMuted,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: AlignmentDirectional
                                                  .centerStart,
                                              child: Text(
                                                draft.extractedAmount.isPositive
                                                    ? draft.extractedAmount
                                                          .format(localeCode)
                                                    : (isArabic
                                                          ? 'غير محدد'
                                                          : 'Enter manually'),
                                                style: AppTypography.mono(
                                                  fontSize: AppTypography
                                                      .fontHeadingSm,
                                                  fontWeight: FontWeight.w700,
                                                  color:
                                                      draft
                                                          .extractedAmount
                                                          .isPositive
                                                      ? AppColors.mint
                                                      : AppColors.warning,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            const Divider(
                                              color: AppColors.borderSubtle,
                                              height: 1,
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              draft.imageName ??
                                                  context.formatDate(
                                                    draft.detectedDate,
                                                  ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize:
                                                    AppTypography.fontCaptionSm,
                                                color: AppColors.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),

                                // Extracted Line Items or Raw Text Preview
                                Container(
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.inputSurface
                                        : AppColors.lightBackground,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppColors.borderSubtle,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      InkWell(
                                        onTap: () => setState(
                                          () =>
                                              _itemsExpanded = !_itemsExpanded,
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 10,
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.receipt_outlined,
                                                size: 15,
                                                color: AppColors.primaryLight,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                draft.lineItems.isNotEmpty
                                                    ? (isArabic
                                                          ? 'الأصناف المستخرجة'
                                                          : 'Extracted Line Items')
                                                    : (isArabic
                                                          ? 'النص المقروء من الفاتورة'
                                                          : 'Recognized Receipt Text'),
                                                style: TextStyle(
                                                  fontSize:
                                                      AppTypography.fontBodySm,
                                                  fontWeight: FontWeight.w600,
                                                  color: isDark
                                                      ? AppColors.textPrimary
                                                      : AppColors
                                                            .lightTextPrimary,
                                                ),
                                              ),
                                              const Spacer(),
                                              Icon(
                                                _itemsExpanded
                                                    ? Icons
                                                          .keyboard_arrow_up_rounded
                                                    : Icons
                                                          .keyboard_arrow_down_rounded,
                                                size: 18,
                                                color: AppColors.textMuted,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (_itemsExpanded) ...[
                                        const Divider(
                                          color: AppColors.borderSubtle,
                                          height: 1,
                                        ),
                                        if (draft.lineItems.isNotEmpty)
                                          for (final item in draft.lineItems)
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 8,
                                                  ),
                                              child: Row(
                                                children: [
                                                  Container(
                                                    width: 6,
                                                    height: 6,
                                                    decoration:
                                                        const BoxDecoration(
                                                          shape:
                                                              BoxShape.circle,
                                                          color: AppColors.mint,
                                                        ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Expanded(
                                                    child: Text(
                                                      item.label,
                                                      style: const TextStyle(
                                                        fontSize: AppTypography
                                                            .fontBodySm,
                                                        color: AppColors
                                                            .textSecondary,
                                                      ),
                                                    ),
                                                  ),
                                                  Text(
                                                    item.amount.format(
                                                      localeCode,
                                                    ),
                                                    style: AppTypography.mono(
                                                      fontSize: AppTypography
                                                          .fontBodySm,
                                                      color: isDark
                                                          ? AppColors
                                                                .textPrimary
                                                          : AppColors
                                                                .lightTextPrimary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            )
                                        else
                                          Padding(
                                            padding: const EdgeInsets.all(12),
                                            child: Text(
                                              draft.rawOcrText,
                                              style: const TextStyle(
                                                fontSize:
                                                    AppTypography.fontCaption,
                                                height: 1.5,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],

                              // Primary CTA: capture via Camera if no draft yet, else open DraftReviewScreen
                              GradientPrimaryButton(
                                label: draft == null
                                    ? (isArabic
                                          ? 'تصوير الفاتورة بالكاميرا'
                                          : 'Scan Receipt with Camera')
                                    : (isArabic
                                          ? 'مراجعة وتأكيد المعاملة'
                                          : 'Review & Confirm Expense'),
                                isLoading: _isProcessing,
                                leadingIcon: Icon(
                                  draft == null
                                      ? Icons.camera_alt_outlined
                                      : Icons.check_circle_outline_rounded,
                                  size: 18,
                                  color: AppColors.onPrimary,
                                ),
                                onPressed: _isProcessing
                                    ? null
                                    : (draft == null
                                          ? () => _captureAndExtract(
                                              ImageSource.camera,
                                            )
                                          : () => _openDraftReview(draft)),
                              ),
                              const SizedBox(height: 10),

                              GlassCard(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                onTap: () => context.pushReplacement(
                                  AppRoutes.addTransaction,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.edit_outlined,
                                      size: 15,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      isArabic
                                          ? 'إدخال يدوي بدلاً من ذلك'
                                          : 'Enter Manually Instead',
                                      style: const TextStyle(
                                        fontSize: AppTypography.fontCaption,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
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
          ],
        ),
      ),
    );
  }
}

class _ScannerReticlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppColors.white.withValues(alpha: 0.06)
      ..strokeWidth = 1;

    const padX = 28.0;
    const padY = 24.0;
    final rect = Rect.fromLTRB(
      padX,
      padY,
      size.width - padX,
      size.height - padY,
    );

    for (var i = 1; i <= 2; i++) {
      final dx = rect.left + rect.width * (i / 3);
      final dy = rect.top + rect.height * (i / 3);
      canvas.drawLine(Offset(dx, rect.top), Offset(dx, rect.bottom), gridPaint);
      canvas.drawLine(Offset(rect.left, dy), Offset(rect.right, dy), gridPaint);
    }

    final cornerPaint = Paint()
      ..color = AppColors.primaryLight
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const c = 20.0;
    canvas.drawPath(
      Path()
        ..moveTo(rect.left, rect.top + c)
        ..lineTo(rect.left, rect.top)
        ..lineTo(rect.left + c, rect.top),
      cornerPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(rect.right - c, rect.top)
        ..lineTo(rect.right, rect.top)
        ..lineTo(rect.right, rect.top + c),
      cornerPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(rect.left, rect.bottom - c)
        ..lineTo(rect.left, rect.bottom)
        ..lineTo(rect.left + c, rect.bottom),
      cornerPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(rect.right - c, rect.bottom)
        ..lineTo(rect.right, rect.bottom)
        ..lineTo(rect.right, rect.bottom - c),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
