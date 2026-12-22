import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/app_spacing.dart';
import '../../accounts/presentation/accounts_controller.dart';
import '../../budgets/presentation/budgets_controller.dart';
import '../../transactions/domain/balance_calculator.dart';
import '../../transactions/presentation/transactions_controller.dart';
import '../data/ai_client.dart';
import 'widgets/ai_insight_bubble.dart';

/// Assistive AI financial chat interface with prominent non-authoritative
/// disclaimers and quick category insight prompts.
class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key, this.client});

  final AiClient? client;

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

  @override
  void initState() {
    super.initState();
    _client = widget.client ?? AiClient();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final isArabic = Localizations.localeOf(context).languageCode == 'ar';
      final initialInsights = _client.getInitialInsights(isArabic: isArabic);
      _messages.add(
        AiChatMessage(
          id: 'welcome',
          isUser: false,
          timestamp: DateTime.now(),
          text: isArabic
              ? 'أهلاً بك في مساعد BudgetAI الذكي! اسألني عن ميزانيتك أو طرق التوفير وسأقدم لك نصائح عملية.'
              : 'Welcome to BudgetAI Assistant! Ask me about your budget or savings tips and I will share practical guidance.',
          insight: initialInsights.first,
        ),
      );
    }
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
    _inputController.clear();

    setState(() {
      _messages.add(
        AiChatMessage(
          id: 'usr-${DateTime.now().millisecondsSinceEpoch}',
          text: text,
          isUser: true,
          timestamp: DateTime.now(),
        ),
      );
      _isTyping = true;
    });
    _scrollToBottom();

    AiFinancialSnapshot? snapshot;
    try {
      final accountsCtrl = context.read<AccountsController>();
      final txCtrl = context.read<TransactionsController>();
      final budgetsCtrl = context.read<BudgetsController>();
      final txs = txCtrl.transactions;
      final cashFlow = BalanceCalculator.calculateCashFlow(transactions: txs);
      snapshot = AiFinancialSnapshot(
        totalBalance: accountsCtrl.totalBalance(txs),
        monthlyIncome: cashFlow.totalIncome,
        monthlyExpense: cashFlow.totalExpense,
        overBudgetCategories: budgetsCtrl.activeAlerts
            .map((a) => a.category)
            .toList(growable: false),
      );
    } catch (_) {
      snapshot = null;
    }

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
    final textPrimary = isDark ? AppColors.textPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.textSecondary : AppColors.lightTextSecondary;
    final surfaceColor = isDark ? AppColors.surfaceCard : AppColors.lightSurfaceCard;
    final borderColor = isDark ? AppColors.border : AppColors.lightBorder;

    final quickPrompts = isArabic
        ? const ['ازاي أوفر أكتر؟', 'نصيحة للميزانية', 'تحليل مصاريفي']
        : const ['How can I save more?', 'Budget tip', 'Analyze my spending'];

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
        title: Text(isArabic ? 'المساعد المالي الذكي' : 'AI Financial Assistant'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Prominent Non-Authoritative Disclaimer Banner
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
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

            // Chat Messages
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                itemCount: _messages.length + (_isTyping ? 1 : 0),
                itemBuilder: (context, index) {
                  if (_isTyping && index == _messages.length) {
                    return Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          isArabic ? 'جاري الكتابة...' : 'Thinking...',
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
                      style: TextStyle(color: textPrimary, fontSize: AppTypography.fontCaption),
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
                            ? 'اسأل عن ميزانيتك أو خطة توفير...'
                            : 'Ask about your budget or savings...',
                        filled: true,
                        fillColor: surfaceColor,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                          borderSide: BorderSide(color: borderColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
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
