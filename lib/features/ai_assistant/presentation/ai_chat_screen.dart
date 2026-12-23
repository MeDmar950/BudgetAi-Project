import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/glass_card.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/accounts_controller.dart';
import '../../budgets/domain/budget_model.dart';
import '../../budgets/presentation/budgets_controller.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/presentation/transactions_controller.dart';
import '../data/ai_client.dart';
import 'widgets/ai_insight_bubble.dart';

/// Assistive AI financial chat interface grounded in live [BalanceCalculator],
/// [AccountsController], [TransactionsController], and [BudgetsController]
/// state while strictly enforcing non-authoritative advisory guardrails.
class AiChatScreen extends StatefulWidget {
  const AiChatScreen({
    super.key,
    this.client,
    this.accountsController,
    this.transactionsController,
    this.budgetsController,
  });

  final AiClient? client;
  final AccountsController? accountsController;
  final TransactionsController? transactionsController;
  final BudgetsController? budgetsController;

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  late final AiClient _client;
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final List<AiChatMessage> _messages = [];
  bool _isTyping = false;
  bool _initialized = false;
  bool _showContextDetails = false;

  AccountsController? _accountsController;
  TransactionsController? _transactionsController;
  BudgetsController? _budgetsController;

  @override
  void initState() {
    super.initState();
    _client = widget.client ?? AiClient();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _accountsController =
        widget.accountsController ?? _tryWatch<AccountsController>(context);
    _transactionsController =
        widget.transactionsController ??
        _tryWatch<TransactionsController>(context);
    _budgetsController =
        widget.budgetsController ?? _tryWatch<BudgetsController>(context);

    if (!_initialized) {
      _initialized = true;
      final isArabic = Localizations.localeOf(context).languageCode == 'ar';
      final snapshot = _buildSnapshot();
      final initialInsights = _client.getInitialInsights(
        isArabic: isArabic,
        snapshot: snapshot,
      );
      final locale = isArabic ? 'ar' : 'en';

      final welcomeText = snapshot == null
          ? (isArabic
                ? 'أهلاً بك في مساعد BudgetAI الذكي! اسألني عن ميزانيتك أو طرق التوفير وسأقدم لك نصائح عملية.'
                : 'Welcome to BudgetAI Assistant! Ask me about your budget or savings tips and I will share practical guidance.')
          : (isArabic
                ? 'أهلاً بك في مساعد BudgetAI الذكي! تم ربط النصائح ببياناتك الحية: صافي رصيدك ${snapshot.totalBalance.format(locale)}، والمصروفات ${snapshot.monthlyExpense.format(locale)}، مع ${snapshot.alertBudgets.length} تنبيهات ميزانية.'
                : 'Welcome to BudgetAI Assistant! Advice is grounded in your live ledger: net balance ${snapshot.totalBalance.format(locale)}, expenses ${snapshot.monthlyExpense.format(locale)}, and ${snapshot.alertBudgets.length} budget alert(s).');

      _messages.add(
        AiChatMessage(
          id: 'welcome',
          isUser: false,
          timestamp: DateTime.now(),
          text: welcomeText,
          insight: initialInsights.isEmpty ? null : initialInsights.first,
        ),
      );
    }
  }

  T? _tryWatch<T>(BuildContext context) {
    try {
      return context.watch<T>();
    } catch (_) {
      return null;
    }
  }

  AiFinancialSnapshot? _buildSnapshot() {
    final accountsCtrl = _accountsController;
    final txCtrl = _transactionsController;
    final budgetsCtrl = _budgetsController;
    if (accountsCtrl == null && txCtrl == null && budgetsCtrl == null) {
      return null;
    }
    final accounts = accountsCtrl?.accounts ?? const <Account>[];
    final transactions = txCtrl?.transactions ?? const <Transaction>[];
    final budgets = budgetsCtrl?.budgets ?? const <BudgetModel>[];
    return AiFinancialSnapshot.fromState(
      accounts: accounts,
      transactions: transactions,
      budgets: budgets,
    );
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _inputController.text).trim();
    if (text.isEmpty || _isTyping) return;

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final snapshot = _buildSnapshot();
    _inputController.clear();

    setState(() {
      _messages.add(
        AiChatMessage(
          id: 'usr-${DateTime.now().microsecondsSinceEpoch}',
          text: text,
          isUser: true,
          timestamp: DateTime.now(),
        ),
      );
      _isTyping = true;
    });
    _scrollToBottom();

    final reply = await _client.sendMessage(
      text,
      isArabic: isArabic,
      snapshot: snapshot,
    );
    if (!mounted) return;

    setState(() {
      _messages.add(reply);
      _isTyping = false;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final textPrimary = isDark
        ? AppColors.textPrimary
        : AppColors.lightTextPrimary;
    final textSecondary = isDark
        ? AppColors.textSecondary
        : AppColors.lightTextSecondary;
    final surfaceColor = isDark
        ? AppColors.surfaceCard
        : AppColors.lightSurfaceCard;
    final borderColor = isDark ? AppColors.border : AppColors.lightBorder;
    final snapshot = _buildSnapshot();

    final quickPrompts = isArabic
        ? const [
            'ازاي أوفر أكتر؟',
            'أرصدة حساباتي',
            'حدود الميزانيات',
            'تحليل مصاريفي',
          ]
        : const [
            'How can I save more?',
            'My account balances',
            'Budget limits',
            'Analyze my spending',
          ];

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
        title: Text(
          isArabic ? 'المساعد المالي الذكي' : 'AI Financial Assistant',
        ),
        actions: [
          if (snapshot != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.mintContainer,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                    border: Border.all(color: AppColors.mintBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.mint,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isArabic ? 'بيانات حية' : 'Live',
                        style: const TextStyle(
                          color: AppColors.mint,
                          fontSize: AppTypography.fontMicro,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Prominent Non-Authoritative Disclaimer Banner (Guardrail)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warningContainer,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.shield_outlined,
                      color: AppColors.warning,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isArabic
                            ? 'تنبيه: المساعد استشاري فقط ولا يقوم بتعديل الأرصدة أو تنفيذ تحويلات مالية.'
                            : 'Disclaimer: Advisory only. AI cannot alter balances or execute financial transactions.',
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: AppTypography.fontCaption,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Live Grounded Financial Context Strip (BalanceCalculator + Budgets)
            if (snapshot != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                child: _LiveSnapshotStrip(
                  snapshot: snapshot,
                  isArabic: isArabic,
                  isExpanded: _showContextDetails,
                  onToggleExpand: () => setState(
                    () => _showContextDetails = !_showContextDetails,
                  ),
                  onQuickPrompt: _send,
                ),
              ),

            // Chat Messages
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                itemCount: _messages.length + (_isTyping ? 1 : 0),
                itemBuilder: (context, index) {
                  if (_isTyping && index == _messages.length) {
                    return Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          isArabic ? 'جاري التحليل...' : 'Analyzing...',
                          style: TextStyle(
                            color: textSecondary,
                            fontSize: AppTypography.fontCaption,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    );
                  }
                  return AiInsightBubble(message: _messages[index]);
                },
              ),
            ),

            // Quick Prompt Chips
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: quickPrompts.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final prompt = quickPrompts[index];
                  return ActionChip(
                    label: Text(
                      prompt,
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: AppTypography.fontCaption,
                      ),
                    ),
                    backgroundColor: surfaceColor,
                    side: BorderSide(color: borderColor),
                    onPressed: () => _send(prompt),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),

            // Input Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: isArabic
                            ? 'اسأل عن أرصدتك، مصروفاتك، أو ميزانيتك...'
                            : 'Ask about balances, spending, or budgets...',
                        filled: true,
                        fillColor: surfaceColor,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusMd,
                          ),
                          borderSide: BorderSide(color: borderColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusMd,
                          ),
                          borderSide: BorderSide(color: borderColor),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _isTyping ? null : _send,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      padding: const EdgeInsets.all(12),
                    ),
                    icon: const Icon(Icons.send_rounded, size: 20),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiveSnapshotStrip extends StatelessWidget {
  const _LiveSnapshotStrip({
    required this.snapshot,
    required this.isArabic,
    required this.isExpanded,
    required this.onToggleExpand,
    required this.onQuickPrompt,
  });

  final AiFinancialSnapshot snapshot;
  final bool isArabic;
  final bool isExpanded;
  final VoidCallback onToggleExpand;
  final ValueChanged<String> onQuickPrompt;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? AppColors.textPrimary
        : AppColors.lightTextPrimary;
    final textSecondary = isDark
        ? AppColors.textSecondary
        : AppColors.lightTextSecondary;
    final locale = isArabic ? 'ar' : 'en';
    final alertsCount = snapshot.alertBudgets.length;
    final alertsColor = alertsCount > 0 ? AppColors.warning : AppColors.mint;

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      borderColor: AppColors.aiCardBorder,
      onTap: onToggleExpand,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.analytics_outlined,
                size: 15,
                color: AppColors.primaryLight,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isArabic
                      ? 'سياق الحسابات والميزانية (BalanceCalculator)'
                      : 'Live Ledger Context (BalanceCalculator)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: AppTypography.fontCaptionSm,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                isExpanded
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: isArabic ? 'صافي الرصيد' : 'Net Balance',
                  value: snapshot.totalBalance.format(locale),
                  valueColor: textPrimary,
                  labelColor: textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricTile(
                  label: isArabic ? 'المصروفات' : 'Expenses',
                  value: snapshot.monthlyExpense.format(locale),
                  valueColor: AppColors.expense,
                  labelColor: textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricTile(
                  label: isArabic ? 'تنبيهات الميزانية' : 'Budget Alerts',
                  value: '$alertsCount / ${snapshot.budgets.length}',
                  valueColor: alertsColor,
                  labelColor: textSecondary,
                ),
              ),
            ],
          ),
          if (isExpanded) ...[
            const SizedBox(height: 10),
            Divider(
              height: 1,
              color: isDark ? AppColors.borderSubtle : AppColors.lightBorder,
            ),
            const SizedBox(height: 8),
            if (snapshot.accounts.isNotEmpty) ...[
              Text(
                isArabic ? 'الحسابات النشطة:' : 'Active Accounts:',
                style: TextStyle(
                  color: textSecondary,
                  fontSize: AppTypography.fontCaptionSm,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: snapshot.accounts
                    .take(4)
                    .map(
                      (acc) => InkWell(
                        onTap: () => onQuickPrompt(
                          isArabic ? 'أرصدة حساباتي' : 'My account balances',
                        ),
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusFull,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusFull,
                            ),
                          ),
                          child: Text(
                            '${acc.localizedName(isArabic)}: ${acc.balance.format(locale)}',
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: AppTypography.fontCaptionSm,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(growable: false),
              ),
            ],
            if (snapshot.alertBudgets.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                isArabic ? 'ميزانيات قريبة أو متجاوزة:' : 'Alert Budgets:',
                style: TextStyle(
                  color: textSecondary,
                  fontSize: AppTypography.fontCaptionSm,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: snapshot.alertBudgets
                    .take(4)
                    .map(
                      (b) => InkWell(
                        onTap: () => onQuickPrompt(
                          isArabic ? 'حدود الميزانيات' : 'Budget limits',
                        ),
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusFull,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: b.isOverLimit
                                ? AppColors.expenseContainer
                                : AppColors.warningContainer,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusFull,
                            ),
                          ),
                          child: Text(
                            '${b.category} (${b.percentRounded}%)',
                            style: TextStyle(
                              color: b.isOverLimit
                                  ? AppColors.expense
                                  : AppColors.warning,
                              fontSize: AppTypography.fontCaptionSm,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(growable: false),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.labelColor,
  });

  final String label;
  final String value;
  final Color valueColor;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: labelColor,
            fontSize: AppTypography.fontMicro,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            style: AppTypography.mono(
              fontSize: AppTypography.fontCaption,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}
