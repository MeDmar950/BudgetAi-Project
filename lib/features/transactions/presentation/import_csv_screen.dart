import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/money/money.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/state/budget_ai_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/figma_components.dart';
import '../domain/transaction.dart';

/// Import Transactions (CSV) screen matching BudgetAI Figma Image 8.
class ImportCsvScreen extends StatefulWidget {
  const ImportCsvScreen({super.key});

  @override
  State<ImportCsvScreen> createState() => _ImportCsvScreenState();
}

class _ImportCsvScreenState extends State<ImportCsvScreen> {
  String _dateMapping = 'Date';
  String _descMapping = 'Merchant';
  String _amountMapping = 'Amount';
  String _categoryMapping = 'Category (optional)';

  int _selectedFileIndex = 0;

  static const _sampleFiles = [
    (name: 'chase_nov_2026.csv', rows: 142, ready: 138, errors: 3, dupes: 1),
    (name: 'cib_egypt_oct.csv', rows: 64, ready: 62, errors: 1, dupes: 1),
  ];

  void _confirmImport(BuildContext context, BudgetAiController controller) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final file = _sampleFiles[_selectedFileIndex];
    final targetAccount = controller.activeAccounts.first.id;
    final now = DateTime.now();

    final imported = [
      Transaction(
        id: 'csv_${now.millisecondsSinceEpoch}_1',
        ownerId: 'demo-user-001',
        amount: Money.fromMinorUnits(8420),
        type: TransactionType.expense,
        accountId: targetAccount,
        category: 'Groceries',
        merchant: 'Whole Foods (CSV)',
        description: 'Imported from ${file.name}',
        dateTime: now.subtract(const Duration(days: 2)),
      ),
      Transaction(
        id: 'csv_${now.millisecondsSinceEpoch}_2',
        ownerId: 'demo-user-001',
        amount: Money.fromMinorUnits(145000),
        type: TransactionType.expense,
        accountId: targetAccount,
        category: 'Housing',
        merchant: 'Rent Payment (CSV)',
        description: 'Imported from ${file.name}',
        dateTime: now.subtract(const Duration(days: 3)),
      ),
    ];

    controller.importTransactionsBatch(imported);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic
              ? 'تم استيراد ${file.ready} صفاً بنجاح (تم تخطي الأخطاء)'
              : 'Imported ${file.ready} rows successfully (errors skipped)',
        ),
      ),
    );
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.transactions);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = BudgetAiScope.of(context);
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);
    final file = _sampleFiles[_selectedFileIndex];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            FigmaSubHeader(
              title: isArabic ? 'استيراد المعاملات' : 'Import Transactions',
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Step 2 of 3 + SECONDARY FEATURE pill
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isArabic
                              ? 'الخطوة 2 من 3 · مطابقة الأعمدة'
                              : 'Step 2 of 3 · Map columns',
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        StatusPill(
                          label: isArabic ? 'ميزة ثانوية' : 'SECONDARY FEATURE',
                          color: AppColors.warning,
                          fontSize: 10,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppColors.mint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppColors.adaptiveElevated(context),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // File Summary Card
                    FigmaCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: const BoxDecoration(
                              color: AppColors.mintContainer,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.description_outlined,
                              color: AppColors.mint,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  file.name,
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${file.rows} ${isArabic ? 'صف' : 'rows'} · 18 KB',
                                  style: TextStyle(
                                    color: textSecondary,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() {
                              _selectedFileIndex =
                                  (_selectedFileIndex + 1) %
                                  _sampleFiles.length;
                            }),
                            child: Text(
                              isArabic ? 'تغيير' : 'Change',
                              style: const TextStyle(
                                color: AppColors.primaryLight,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Column Mapping Card
                    FigmaCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isArabic
                                ? 'مطابقة أعمدة CSV مع الحقول'
                                : 'MATCH CSV COLUMNS TO FIELDS',
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _MappingRow(
                            source: 'Date',
                            value: _dateMapping,
                            options: const ['Date', 'Posted At'],
                            onChanged: (v) =>
                                setState(() => _dateMapping = v),
                          ),
                          const SizedBox(height: 10),
                          _MappingRow(
                            source: 'Description',
                            value: _descMapping,
                            options: const ['Merchant', 'Note'],
                            onChanged: (v) =>
                                setState(() => _descMapping = v),
                          ),
                          const SizedBox(height: 10),
                          _MappingRow(
                            source: 'Amount',
                            value: _amountMapping,
                            options: const ['Amount', 'Debit/Credit'],
                            onChanged: (v) =>
                                setState(() => _amountMapping = v),
                          ),
                          const SizedBox(height: 10),
                          _MappingRow(
                            source: 'Category',
                            value: _categoryMapping,
                            options: const ['Category (optional)', 'Skip'],
                            onChanged: (v) =>
                                setState(() => _categoryMapping = v),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      isArabic ? 'ملخص التحقق' : 'VALIDATION SUMMARY',
                      style: TextStyle(
                        color: textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Expanded(
                          child: _SummaryCountCard(
                            icon: Icons.check_rounded,
                            count: '${file.ready}',
                            label: isArabic ? 'جاهز' : 'Ready',
                            color: AppColors.mint,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SummaryCountCard(
                            icon: Icons.warning_amber_rounded,
                            count: '${file.errors}',
                            label: isArabic ? 'أخطاء' : 'Errors',
                            color: AppColors.expense,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SummaryCountCard(
                            icon: Icons.warning_amber_rounded,
                            count: '${file.dupes}',
                            label: isArabic ? 'تكرار محتمل' : 'Possible duplicate',
                            color: AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Preview Rows
                    FigmaCard(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: [
                          _PreviewRow(
                            date: 'Nov 6',
                            title: 'Whole Foods',
                            status: isArabic ? 'جاهز' : 'Ready',
                            statusIcon: Icons.check_rounded,
                            statusColor: AppColors.mint,
                            amount: controller.formatMoney(
                              -Money.fromMinorUnits(8420),
                              isArabic: isArabic,
                            ),
                          ),
                          Divider(
                            height: 1,
                            color: AppColors.adaptiveBorder(context),
                          ),
                          _PreviewRow(
                            date: 'Nov 5',
                            title: 'Rent Payment',
                            status: isArabic ? 'جاهز' : 'Ready',
                            statusIcon: Icons.check_rounded,
                            statusColor: AppColors.mint,
                            amount: controller.formatMoney(
                              -Money.fromMinorUnits(145000),
                              isArabic: isArabic,
                            ),
                          ),
                          Divider(
                            height: 1,
                            color: AppColors.adaptiveBorder(context),
                          ),
                          _PreviewRow(
                            date: 'Nov 4',
                            title: 'Amazon',
                            status: isArabic
                                ? 'مبلغ غير صالح'
                                : 'Invalid amount',
                            statusIcon: Icons.warning_amber_rounded,
                            statusColor: AppColors.expense,
                            amount: '—',
                          ),
                          Divider(
                            height: 1,
                            color: AppColors.adaptiveBorder(context),
                          ),
                          _PreviewRow(
                            date: 'Nov 3',
                            title: 'Blue Bottle',
                            status: isArabic
                                ? 'تكرار محتمل'
                                : 'Possible duplicate',
                            statusIcon: Icons.warning_amber_rounded,
                            statusColor: AppColors.warning,
                            amount: controller.formatMoney(
                              -Money.fromMinorUnits(675),
                              isArabic: isArabic,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    InfoBanner(
                      message: isArabic
                          ? 'يُعامل محتوى CSV كبيانات فقط. يتم تخطي الصفوف التي تحتوي على أخطاء ولا يُحفظ شيء حتى تؤكد.'
                          : 'CSV content is treated as data only. Rows with errors are skipped and nothing is saved until you confirm.',
                    ),
                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      child: FigmaGlowButton(
                        label: isArabic
                            ? 'استيراد ${file.ready} صفاً'
                            : 'Import ${file.ready} Rows',
                        icon: const Icon(Icons.check_rounded),
                        onPressed: () => _confirmImport(context, controller),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FigmaOutlineButton(
                        label: isArabic ? 'إلغاء' : 'Cancel',
                        onPressed: () => Navigator.of(context).pop(),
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
}

class _MappingRow extends StatelessWidget {
  const _MappingRow({
    required this.source,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String source;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: AppColors.adaptiveElevated(context),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.adaptiveBorder(context)),
            ),
            child: Text(
              source,
              style: TextStyle(color: textSecondary, fontSize: 13),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: textSecondary,
          ),
        ),
        Expanded(
          flex: 3,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.adaptiveSurface(context),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.adaptiveBorder(context)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                dropdownColor: AppColors.adaptiveCard(context),
                items: options
                    .map(
                      (o) => DropdownMenuItem(
                        value: o,
                        child: Text(
                          o,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: textPrimary, fontSize: 13),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) onChanged(v);
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryCountCard extends StatelessWidget {
  const _SummaryCountCard({
    required this.icon,
    required this.count,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String count;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FigmaCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 5),
              Text(
                count,
                style: TextStyle(
                  color: color,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.adaptiveTextSecondary(context),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({
    required this.date,
    required this.title,
    required this.status,
    required this.statusIcon,
    required this.statusColor,
    required this.amount,
  });

  final String date;
  final String title;
  final String status;
  final IconData statusIcon;
  final Color statusColor;
  final String amount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Text(
              date,
              style: TextStyle(
                color: AppColors.adaptiveTextSecondary(context),
                fontSize: 11.5,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.adaptiveTextPrimary(context),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(statusIcon, size: 12, color: statusColor),
                    const SizedBox(width: 4),
                    Text(
                      status,
                      style: TextStyle(color: statusColor, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              color: AppColors.adaptiveTextPrimary(context),
              fontSize: 13,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
