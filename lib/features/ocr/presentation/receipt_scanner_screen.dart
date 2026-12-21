import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/money/money.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';

/// BudgetAI AI Receipt Scanner screen matching Figma node `1:266`.
class ReceiptScannerScreen extends StatefulWidget {
  const ReceiptScannerScreen({super.key});

  @override
  State<ReceiptScannerScreen> createState() => _ReceiptScannerScreenState();
}

class _ReceiptScannerScreenState extends State<ReceiptScannerScreen> {
  bool _flashOn = false;
  bool _itemsExpanded = true;
  bool _confirmed = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localeCode = isArabic ? 'ar' : 'en';

    final items = [
      (
        isArabic ? 'حليب عضوي وخبز طازج' : 'Organic Milk & Sourdough',
        Money.fromMinorUnits(2850).format(localeCode),
      ),
      (
        isArabic ? 'خضروات وفواكه طازجة' : 'Fresh Produce Pack',
        Money.fromMinorUnits(3620).format(localeCode),
      ),
      (
        isArabic ? 'حبوب قهوة محمصة' : 'Artisan Coffee Beans',
        Money.fromMinorUnits(1962).format(localeCode),
      ),
    ];

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.background
          : AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            FigmaSubHeader(
              title: isArabic ? 'الماسح الذكي للإيصالات' : 'AI Receipt Scanner',
              onBack: () => context.pop(),
              trailing: Material(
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
                        color: _flashOn ? AppColors.primary : AppColors.border,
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
                            border: Border.all(color: AppColors.aiCardBorder),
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
                                // Subtle 3x3 Reticle Grid
                                Positioned.fill(
                                  child: CustomPaint(
                                    painter: _ScannerReticlePainter(),
                                  ),
                                ),
                                // Glowing Laser Beam
                                Positioned(
                                  left: 26,
                                  right: 26,
                                  top: 112,
                                  child: Container(
                                    height: 2,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          AppColors.mint.withValues(alpha: 0.0),
                                          AppColors.mint,
                                          AppColors.primaryLight,
                                          AppColors.mint.withValues(alpha: 0.0),
                                        ],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.mint.withValues(
                                            alpha: 0.65,
                                          ),
                                          blurRadius: 10,
                                        ),
                                      ],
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
                                      CopilotStatusChip(
                                        label: isArabic
                                            ? 'مسح مباشر'
                                            : 'LIVE OCR',
                                        compact: true,
                                      ),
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
                                          '98.4% OCR',
                                          style: AppTypography.mono(
                                            fontSize:
                                                AppTypography.fontCaptionSm,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primaryLight,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Center Mock Receipt Card Preview
                                Center(
                                  child: Container(
                                    width: 136,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.white.withValues(
                                        alpha: 0.06,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppColors.white.withValues(
                                          alpha: 0.12,
                                        ),
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          isArabic
                                              ? 'كارفور مصر'
                                              : 'WHOLE FOODS',
                                          style: AppTypography.mono(
                                            fontSize: AppTypography.fontMicro,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Container(
                                          height: 3,
                                          color: AppColors.white.withValues(
                                            alpha: 0.2,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Container(
                                          height: 3,
                                          width: 84,
                                          color: AppColors.white.withValues(
                                            alpha: 0.14,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          Money.fromMinorUnits(8432)
                                              .format(localeCode),
                                          style: AppTypography.mono(
                                            fontSize: AppTypography.fontCaption,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.mint,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                // Bottom Shutter Status Pill
                                Positioned(
                                  bottom: 12,
                                  left: 0,
                                  right: 0,
                                  child: Center(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.surface.withValues(
                                          alpha: 0.88,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        border: Border.all(
                                          color: AppColors.mintBorder,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.check_circle_outline_rounded,
                                            size: 13,
                                            color: AppColors.mint,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            isArabic
                                                ? 'تم التقاط الإيصال كمسودة آمنة'
                                                : 'Receipt Captured · Draft Ready',
                                            style: const TextStyle(
                                              fontSize:
                                                  AppTypography.fontCaption,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textPrimary,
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

                              // Primary Amount & Merchant Bento Row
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
                                        borderRadius: BorderRadius.circular(10),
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
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color:
                                                      AppColors.surfaceElevated,
                                                ),
                                                child: const Icon(
                                                  Icons.shopping_cart_outlined,
                                                  size: 16,
                                                  color: AppColors.primaryLight,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      isArabic
                                                          ? 'كارفور ماركت'
                                                          : 'Whole Foods',
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: AppTypography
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
                                                      isArabic
                                                          ? 'فرع المعادي'
                                                          : 'Cairo Branch',
                                                      style: const TextStyle(
                                                        fontSize: AppTypography
                                                            .fontCaptionSm,
                                                        color:
                                                            AppColors.textMuted,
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
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                isArabic ? 'الحالة' : 'Status',
                                                style: const TextStyle(
                                                  fontSize: AppTypography
                                                      .fontCaptionSm,
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                              Text(
                                                _confirmed
                                                    ? (isArabic
                                                          ? 'مؤكد'
                                                          : 'Confirmed')
                                                    : (isArabic
                                                          ? 'مسودة'
                                                          : 'Draft'),
                                                style: TextStyle(
                                                  fontSize: AppTypography
                                                      .fontCaptionSm,
                                                  fontWeight: FontWeight.w600,
                                                  color: _confirmed
                                                      ? AppColors.mint
                                                      : AppColors.warning,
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
                                        borderRadius: BorderRadius.circular(10),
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
                                              Money.fromMinorUnits(8432)
                                                  .format(localeCode),
                                              style: AppTypography.mono(
                                                fontSize:
                                                    AppTypography.fontHeadingSm,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.mint,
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
                                            isArabic
                                                ? 'شامل ضريبة 14%'
                                                : 'Incl. 14% VAT',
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

                              // Metadata Matrix (2-Column Grid)
                              Row(
                                children: [
                                  Expanded(
                                    child: _MicroInfoTile(
                                      icon: Icons.calendar_today_outlined,
                                      label: isArabic ? 'التاريخ' : 'Date',
                                      value: isArabic
                                          ? '6 نوفمبر · 6:15 م'
                                          : 'Nov 6 · 6:15 PM',
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _MicroInfoTile(
                                      icon: Icons.credit_card_outlined,
                                      label: isArabic ? 'الدفع' : 'Method',
                                      value: 'Visa · 4821',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Line Items Accordion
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
                                        () => _itemsExpanded = !_itemsExpanded,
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
                                              isArabic
                                                  ? 'الأصناف المستخرجة'
                                                  : 'Line Items',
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
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 1,
                                                  ),
                                              decoration: BoxDecoration(
                                                color:
                                                    AppColors.primaryContainer,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: const Text(
                                                '3',
                                                style: TextStyle(
                                                  fontSize: AppTypography
                                                      .fontCaptionSm,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.primaryLight,
                                                ),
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
                                      for (final item in items)
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 6,
                                                height: 6,
                                                decoration: const BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: AppColors.mint,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  item.$1,
                                                  style: const TextStyle(
                                                    fontSize: AppTypography
                                                        .fontBodySm,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                item.$2,
                                                style: AppTypography.mono(
                                                  fontSize:
                                                      AppTypography.fontBodySm,
                                                  color: isDark
                                                      ? AppColors.textPrimary
                                                      : AppColors
                                                            .lightTextPrimary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Primary Confirm CTA
                              GradientPrimaryButton(
                                label: _confirmed
                                    ? (isArabic
                                          ? 'تم حفظ الإيصال'
                                          : 'Receipt Confirmed')
                                    : (isArabic
                                          ? 'تأكيد وحفظ المعاملة'
                                          : 'Confirm & Save Expense'),
                                leadingIcon: const Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 18,
                                  color: AppColors.onPrimary,
                                ),
                                onPressed: _confirmed
                                    ? null
                                    : () {
                                        setState(() => _confirmed = true);
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  isArabic
                                                      ? 'تم تأكيد المسودة وإضافتها للمعاملات'
                                                      : 'Draft confirmed and added to Transactions',
                                                ),
                                              ),
                                            );
                                      },
                              ),
                              const SizedBox(height: 10),

                              // Dual Secondary Row
                              Row(
                                children: [
                                  Expanded(
                                    child: GlassCard(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      onTap: () => context.pushReplacement(
                                        AppRoutes.addTransaction,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Icon(
                                            Icons.edit_outlined,
                                            size: 15,
                                            color: AppColors.textSecondary,
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              isArabic
                                                  ? 'تعديل التفاصيل'
                                                  : 'Edit Details',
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
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: GlassCard(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      onTap: () {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  isArabic
                                                      ? 'تم تقسيم الإيصال على 2 بالتساوي بدقة القرش'
                                                      : 'Split evenly into 2 shares without rounding drift',
                                                ),
                                              ),
                                            );
                                      },
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Icon(
                                            Icons.call_split_rounded,
                                            size: 15,
                                            color: AppColors.primaryLight,
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              isArabic
                                                  ? 'تقسيم الفاتورة'
                                                  : 'Split Expense',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize:
                                                    AppTypography.fontCaption,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.primaryLight,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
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

class _MicroInfoTile extends StatelessWidget {
  const _MicroInfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.inputSurface : AppColors.lightBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: AppColors.primaryLight),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: AppTypography.fontCaptionSm,
                    color: AppColors.textMuted,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppTypography.fontCaption,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.textPrimary
                        : AppColors.lightTextPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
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

    final padX = 28.0;
    final padY = 24.0;
    final rect = Rect.fromLTRB(
      padX,
      padY,
      size.width - padX,
      size.height - padY,
    );

    // 3x3 grid lines
    for (var i = 1; i <= 2; i++) {
      final dx = rect.left + rect.width * (i / 3);
      final dy = rect.top + rect.height * (i / 3);
      canvas.drawLine(Offset(dx, rect.top), Offset(dx, rect.bottom), gridPaint);
      canvas.drawLine(Offset(rect.left, dy), Offset(rect.right, dy), gridPaint);
    }

    // Glowing Corner Brackets
    final cornerPaint = Paint()
      ..color = AppColors.primaryLight
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const c = 20.0;
    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(rect.left, rect.top + c)
        ..lineTo(rect.left, rect.top)
        ..lineTo(rect.left + c, rect.top),
      cornerPaint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(rect.right - c, rect.top)
        ..lineTo(rect.right, rect.top)
        ..lineTo(rect.right, rect.top + c),
      cornerPaint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(rect.left, rect.bottom - c)
        ..lineTo(rect.left, rect.bottom)
        ..lineTo(rect.left + c, rect.bottom),
      cornerPaint,
    );
    // Bottom-right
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
