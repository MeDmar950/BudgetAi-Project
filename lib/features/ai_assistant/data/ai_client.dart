import '../../../core/money/money.dart';
import '../domain/ai_financial_snapshot.dart';
import '../domain/ai_insight.dart';

export '../domain/ai_financial_snapshot.dart';

/// Represents a single message in the AI advisory chat.
final class AiChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final AiInsight? insight;

  const AiChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.insight,
  });
}

/// Grounded advisory AI client.
///
/// Strictly enforces domain guardrails:
/// - Advisory only: never mutates accounts, budgets, or transactions.
/// - Never claims to have transferred money, paid bills, or cancelled subscriptions.
/// - Never invents balances or totals: all figures come deterministically from
///   [AiFinancialSnapshot] (backed by [BalanceCalculator] and [BudgetsController]).
class AiClient {
  /// Returns initial proactive insights shown at the start of a chat session.
  ///
  /// When [snapshot] is provided, insights are grounded in live balances,
  /// confirmed expenses, and budget threshold alerts.
  List<AiInsight> getInitialInsights({
    required bool isArabic,
    AiFinancialSnapshot? snapshot,
  }) {
    final now = DateTime.now();
    if (snapshot != null) {
      return _buildGroundedInitialInsights(
        snapshot: snapshot,
        isArabic: isArabic,
        now: now,
      );
    }

    if (isArabic) {
      return [
        AiInsight(
          id: 'ins-1',
          title: 'تنبيه ميزانية الطعام',
          message: 'راقب مصروفات الفئات المتغيرة مقارنة بالحد الشهري لتجنب تجاوز الميزانية مبكراً.',
          generatedAt: now,
          actionableCategory: 'Food & Dining',
        ),
        AiInsight(
          id: 'ins-2',
          title: 'فرصة توفير في الاشتراكات',
          message: 'مراجعة الاشتراكات والفواتير المتكررة قد تساعدك على تقليل المصروفات الشهرية الثابتة.',
          generatedAt: now,
          actionableCategory: 'Subscriptions',
        ),
      ];
    }
    return [
      AiInsight(
        id: 'ins-1',
        title: 'Dining Budget Heads-Up',
        message: 'Keep an eye on flexible spending categories relative to your monthly caps to stay on track.',
        generatedAt: now,
        actionableCategory: 'Food & Dining',
      ),
      AiInsight(
        id: 'ins-2',
        title: 'Subscription Savings Idea',
        message: 'Reviewing unused plans in Recurring Bills can help trim fixed monthly expenses.',
        generatedAt: now,
        actionableCategory: 'Subscriptions',
      ),
    ];
  }

  /// Generates a grounded, non-authoritative advisory reply for [prompt].
  Future<AiChatMessage> sendMessage(
    String prompt, {
    required bool isArabic,
    AiFinancialSnapshot? snapshot,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final lower = prompt.toLowerCase();
    final now = DateTime.now();
    final id = 'ai-${now.microsecondsSinceEpoch}';

    // Guardrail: refuse any request to execute financial mutations directly.
    if (_isMutationRequest(lower)) {
      return AiChatMessage(
        id: id,
        isUser: false,
        timestamp: now,
        text: isArabic
            ? 'أنا مساعد استشاري فقط ولا أستطيع تنفيذ تحويلات أو دفع فواتير أو تعديل أو حذف معاملات نيابةً عنك. يمكنك تنفيذ هذه الإجراءات بنفسك بأمان من شاشات المعاملات أو الفواتير المتكررة.'
            : 'I am an advisory assistant only and cannot execute transfers, pay bills, cancel subscriptions, or modify records on your behalf. You can safely perform those actions yourself from the Transactions or Recurring Bills screens.',
      );
    }

    if (_isBalanceQuery(lower)) {
      return _buildBalanceReply(
        id: id,
        now: now,
        isArabic: isArabic,
        snapshot: snapshot,
      );
    }

    if (_isBudgetQuery(lower)) {
      return _buildBudgetReply(
        id: id,
        now: now,
        isArabic: isArabic,
        snapshot: snapshot,
      );
    }

    if (_isExpenseQuery(lower)) {
      return _buildExpenseReply(
        id: id,
        now: now,
        isArabic: isArabic,
        snapshot: snapshot,
      );
    }

    if (_isSavingsQuery(lower)) {
      return _buildSavingsReply(
        id: id,
        now: now,
        isArabic: isArabic,
        snapshot: snapshot,
      );
    }

    return _buildOverviewReply(
      id: id,
      now: now,
      isArabic: isArabic,
      snapshot: snapshot,
    );
  }

  List<AiInsight> _buildGroundedInitialInsights({
    required AiFinancialSnapshot snapshot,
    required bool isArabic,
    required DateTime now,
  }) {
    final locale = isArabic ? 'ar' : 'en';
    final insights = <AiInsight>[];

    if (snapshot.alertBudgets.isNotEmpty) {
      final topAlert = snapshot.alertBudgets.first;
      final remainingText = topAlert.isOverLimit
          ? (isArabic
                ? 'تجاوزت الحد بـ ${(topAlert.spent - topAlert.limit).format(locale)}'
                : 'over cap by ${(topAlert.spent - topAlert.limit).format(locale)}')
          : (isArabic
                ? 'متبقي ${topAlert.remaining.format(locale)}'
                : '${topAlert.remaining.format(locale)} left');

      insights.add(
        AiInsight(
          id: 'ins-budget-alert',
          title: isArabic
              ? 'تنبيه ميزانية: ${topAlert.category}'
              : 'Budget Alert: ${topAlert.category}',
          message: isArabic
              ? 'وصلت نسبة الإنفاق إلى ${topAlert.percentRounded}% (${topAlert.spent.format(locale)} من ${topAlert.limit.format(locale)} — $remainingText).'
              : 'Spending reached ${topAlert.percentRounded}% (${topAlert.spent.format(locale)} of ${topAlert.limit.format(locale)} — $remainingText).',
          generatedAt: now,
          actionableCategory: topAlert.category,
        ),
      );
    } else if (snapshot.budgets.isNotEmpty) {
      final topBudget = snapshot.budgets.first;
      insights.add(
        AiInsight(
          id: 'ins-budget-health',
          title: isArabic ? 'الميزانيات ضمن المسار الآمن' : 'Budgets On Track',
          message: isArabic
              ? 'أعلى فئة استهلاكاً هي ${topBudget.category} بنسبة ${topBudget.percentRounded}% (${topBudget.spent.format(locale)} / ${topBudget.limit.format(locale)}).'
              : 'Highest budget usage is ${topBudget.category} at ${topBudget.percentRounded}% (${topBudget.spent.format(locale)} / ${topBudget.limit.format(locale)}).',
          generatedAt: now,
          actionableCategory: topBudget.category,
        ),
      );
    }

    final topCategory = snapshot.topExpenseCategory;
    if (topCategory != null) {
      insights.add(
        AiInsight(
          id: 'ins-top-spend',
          title: isArabic
              ? 'أكبر فئة مصروفات: ${topCategory.category}'
              : 'Top Expense: ${topCategory.category}',
          message: isArabic
              ? 'تمثل ${topCategory.sharePercentRounded}% من مصروفاتك المؤكدة (${topCategory.amount.format(locale)})، وصافي رصيدك الحالي ${snapshot.totalBalance.format(locale)}.'
              : 'Accounts for ${topCategory.sharePercentRounded}% of confirmed expenses (${topCategory.amount.format(locale)}). Net balance: ${snapshot.totalBalance.format(locale)}.',
          generatedAt: now,
          actionableCategory: topCategory.category,
        ),
      );
    } else {
      insights.add(
        AiInsight(
          id: 'ins-net-worth',
          title: isArabic ? 'ملخص الأرصدة الفعلي' : 'Live Net Worth Summary',
          message: isArabic
              ? 'إجمالي رصيدك عبر ${snapshot.accounts.length} حسابات هو ${snapshot.totalBalance.format(locale)} (محسوب بدقة من BalanceCalculator).'
              : 'Total balance across ${snapshot.accounts.length} active accounts is ${snapshot.totalBalance.format(locale)} (computed by BalanceCalculator).',
          generatedAt: now,
          actionableCategory: 'Accounts',
        ),
      );
    }

    return insights;
  }

  AiChatMessage _buildBalanceReply({
    required String id,
    required DateTime now,
    required bool isArabic,
    required AiFinancialSnapshot? snapshot,
  }) {
    final locale = isArabic ? 'ar' : 'en';
    if (snapshot == null) {
      return AiChatMessage(
        id: id,
        isUser: false,
        timestamp: now,
        text: isArabic
            ? 'لا تتوفر بيانات حسابات حالياً. يمكنك مراجعة أرصدتك المحسوبة بدقة عبر BalanceCalculator من شاشة الحسابات.'
            : 'Live account data is not attached right now. You can view your deterministic balances computed by BalanceCalculator on the Accounts screen.',
      );
    }

    final lines = snapshot.accounts
        .take(5)
        .map(
          (acc) =>
              '• ${acc.localizedName(isArabic)}: ${acc.balance.format(locale)}'
              '${acc.includeInTotal ? '' : (isArabic ? ' (مستبعد من الإجمالي)' : ' (excluded from total)')}',
        )
        .join('\n');

    final draftNote = snapshot.draftCount > 0
        ? (isArabic
              ? '\nملاحظة: هناك ${snapshot.draftCount} مسودة OCR غير مؤكدة مستبعدة من الأرصدة.'
              : '\nNote: ${snapshot.draftCount} unconfirmed draft(s) are excluded from balances.')
        : '';

    final topAccount = snapshot.topAccount;
    return AiChatMessage(
      id: id,
      isUser: false,
      timestamp: now,
      text: isArabic
          ? 'ملخص أرصدتك الفعلية من BalanceCalculator:\n• إجمالي صافي الرصيد: ${snapshot.totalBalance.format(locale)} (${snapshot.accounts.length} حسابات نشطة)\n${lines.isEmpty ? '• لا توجد حسابات نشطة بعد.' : lines}$draftNote'
          : 'Live account balances from BalanceCalculator:\n• Total Net Balance: ${snapshot.totalBalance.format(locale)} (${snapshot.accounts.length} active accounts)\n${lines.isEmpty ? '• No active accounts yet.' : lines}$draftNote',
      insight: topAccount == null
          ? null
          : AiInsight(
              id: 'ins-bal-${now.millisecondsSinceEpoch}',
              title: isArabic
                  ? 'الحساب الأعلى سيولة'
                  : 'Highest Liquidity Account',
              message: isArabic
                  ? 'حساب "${topAccount.localizedName(true)}" يحتوي حالياً على ${topAccount.balance.format(locale)}.'
                  : '"${topAccount.localizedName(false)}" currently holds ${topAccount.balance.format(locale)}.',
              generatedAt: now,
              actionableCategory: 'Accounts',
            ),
    );
  }

  AiChatMessage _buildExpenseReply({
    required String id,
    required DateTime now,
    required bool isArabic,
    required AiFinancialSnapshot? snapshot,
  }) {
    final locale = isArabic ? 'ar' : 'en';
    if (snapshot == null) {
      return AiChatMessage(
        id: id,
        isUser: false,
        timestamp: now,
        text: isArabic
            ? 'لتحليل مصروفاتك، راجع توزيع الفئات في شاشة التحليلات حيث تُستبعد التحويلات والمسودات تلقائياً.'
            : 'To review your spending, check the category breakdown in Analytics where transfers and drafts are automatically excluded.',
      );
    }

    final categoriesBlock = snapshot.topExpenseCategories.isEmpty
        ? (isArabic
              ? '• لا توجد مصروفات مؤكدة مسجلة في هذه الفترة.'
              : '• No confirmed expenses recorded in this period.')
        : snapshot.topExpenseCategories
              .take(4)
              .map(
                (c) =>
                    '• ${c.category}: ${c.amount.format(locale)} (${c.sharePercentRounded}%)',
              )
              .join('\n');

    final transferNote = snapshot.transferCount > 0
        ? (isArabic
              ? '\n• تم استبعاد ${snapshot.transferCount} تحويلات داخلية (${snapshot.totalTransferred.format(locale)}) من المصروفات.'
              : '\n• Excluded ${snapshot.transferCount} internal transfer(s) (${snapshot.totalTransferred.format(locale)}) from expenses.')
        : '';

    final topCat = snapshot.topExpenseCategory;
    return AiChatMessage(
      id: id,
      isUser: false,
      timestamp: now,
      text: isArabic
          ? 'تحليل مصروفاتك وتدفقك النقدي (BalanceCalculator):\n• إجمالي الدخل: ${snapshot.monthlyIncome.format(locale)}\n• إجمالي المصروفات: ${snapshot.monthlyExpense.format(locale)}\n• صافي التدفق: ${snapshot.netSavings.format(locale)}\n\nأعلى فئات الإنفاق:\n$categoriesBlock$transferNote'
          : 'Live spending & cash-flow breakdown (BalanceCalculator):\n• Income: ${snapshot.monthlyIncome.format(locale)}\n• Expenses: ${snapshot.monthlyExpense.format(locale)}\n• Net Cash Flow: ${snapshot.netSavings.format(locale)}\n\nTop expense categories:\n$categoriesBlock$transferNote',
      insight: topCat == null
          ? null
          : AiInsight(
              id: 'ins-exp-${now.millisecondsSinceEpoch}',
              title: isArabic
                  ? 'تركيز الإنفاق: ${topCat.category}'
                  : 'Spending Focus: ${topCat.category}',
              message: isArabic
                  ? 'فئة ${topCat.category} تمثل ${topCat.sharePercentRounded}% من مصروفاتك (${topCat.amount.format(locale)}).'
                  : '${topCat.category} represents ${topCat.sharePercentRounded}% of your confirmed spending (${topCat.amount.format(locale)}).',
              generatedAt: now,
              actionableCategory: topCat.category,
            ),
    );
  }

  AiChatMessage _buildBudgetReply({
    required String id,
    required DateTime now,
    required bool isArabic,
    required AiFinancialSnapshot? snapshot,
  }) {
    final locale = isArabic ? 'ar' : 'en';
    if (snapshot == null) {
      return AiChatMessage(
        id: id,
        isUser: false,
        timestamp: now,
        text: isArabic
            ? 'نصيحة لإدارة ميزانيتك: راقب الفئات التي تتجاوز 80% من الحد الشهري مبكراً، وحاول ترحيل أي مشتريات غير ضرورية للشهر القادم. (ملاحظة: الأرقام النهائية والأرصدة تُحسب دائماً من دفتر المعاملات).'
            : 'Budget tip: watch any category crossing 80% of its monthly cap and defer non-essential purchases to next month. (Note: official totals and balances are always computed by the ledger BalanceCalculator.)',
      );
    }

    final budgetLines = snapshot.budgets.isEmpty
        ? (isArabic
              ? '• لم تقم بإضافة حدود ميزانيات بعد.'
              : '• No category budget caps configured yet.')
        : snapshot.budgets
              .take(5)
              .map((b) {
                final statusTag = b.isOverLimit
                    ? (isArabic ? ' [متجاوز]' : ' [OVER]')
                    : (b.isNearOrOverLimit
                          ? (isArabic ? ' [تنبيه 80%+]' : ' [80%+ ALERT]')
                          : '');
                return '• ${b.category}: ${b.spent.format(locale)} / ${b.limit.format(locale)} (${b.percentRounded}%)$statusTag';
              })
              .join('\n');

    final alerts = snapshot.alertBudgets;
    final alertSummary = alerts.isEmpty
        ? (isArabic
              ? '\nكل الميزانيات الحالية تحت حد التنبيه (80%).'
              : '\nAll budgets are currently below the 80% warning threshold.')
        : (isArabic
              ? '\nفئات تحتاج انتباهاً (${alerts.length}): ${alerts.map((a) => '${a.category} (${a.percentRounded}%)').join('، ')}.'
              : '\nCategories needing attention (${alerts.length}): ${alerts.map((a) => '${a.category} (${a.percentRounded}%)').join(', ')}.');

    final topAlert = alerts.isNotEmpty
        ? alerts.first
        : (snapshot.budgets.isNotEmpty ? snapshot.budgets.first : null);

    return AiChatMessage(
      id: id,
      isUser: false,
      timestamp: now,
      text: isArabic
          ? 'حالة حدود الميزانيات الفعلية:\n• صافي رصيدك: ${snapshot.totalBalance.format(locale)} | المصروف: ${snapshot.monthlyExpense.format(locale)}\n• إجمالي الميزانيات: ${snapshot.totalBudgetSpent.format(locale)} من ${snapshot.totalBudgetLimit.format(locale)}\n$budgetLines$alertSummary\n(الأرقام محسوبة بدقة عبر BalanceCalculator).'
          : 'Live budget limits status:\n• Net Balance: ${snapshot.totalBalance.format(locale)} | Expenses: ${snapshot.monthlyExpense.format(locale)}\n• Total Budget Usage: ${snapshot.totalBudgetSpent.format(locale)} of ${snapshot.totalBudgetLimit.format(locale)}\n$budgetLines$alertSummary\n(Totals are computed deterministically by BalanceCalculator.)',
      insight: topAlert == null
          ? null
          : AiInsight(
              id: 'ins-bdg-${now.millisecondsSinceEpoch}',
              title: alerts.isNotEmpty
                  ? (isArabic
                        ? 'أولوية المراجعة: ${topAlert.category}'
                        : 'Priority Review: ${topAlert.category}')
                  : (isArabic ? 'استقرار الميزانية' : 'Budget Health'),
              message: topAlert.isOverLimit
                  ? (isArabic
                        ? 'تجاوزت ${topAlert.category} الحد بـ ${(topAlert.spent - topAlert.limit).format(locale)}. قلّل الصرف بها أو حدّث الحد يدوياً.'
                        : '${topAlert.category} exceeded its cap by ${(topAlert.spent - topAlert.limit).format(locale)}. Trim spend or adjust the cap manually.')
                  : (isArabic
                        ? 'متبقي ${topAlert.remaining.format(locale)} في ميزانية ${topAlert.category} (${topAlert.percentRounded}% مستهلك).'
                        : '${topAlert.remaining.format(locale)} remaining in ${topAlert.category} (${topAlert.percentRounded}% used).'),
              generatedAt: now,
              actionableCategory: topAlert.category,
            ),
    );
  }

  AiChatMessage _buildSavingsReply({
    required String id,
    required DateTime now,
    required bool isArabic,
    required AiFinancialSnapshot? snapshot,
  }) {
    final locale = isArabic ? 'ar' : 'en';
    if (snapshot == null) {
      return AiChatMessage(
        id: id,
        isUser: false,
        timestamp: now,
        text: isArabic
            ? 'لزيادة التوفير الشهري:\n1. خصص 20% من الدخل فور استلامه (قاعدة 50/30/20).\n2. راجع مصروفات الترفيه والمطاعم لأنها الأكثر مرونة.\n3. فعّل حدود الميزانية لكل فئة لمتابعة التنبيهات مبكراً.'
            : 'To boost your monthly savings:\n1. Set aside 20% of income right away (50/30/20 rule).\n2. Trim flexible categories like Entertainment and Dining first.\n3. Set category budget caps so you get early threshold warnings.',
        insight: AiInsight(
          id: 'ins-save-${now.millisecondsSinceEpoch}',
          title: isArabic ? 'خطة توفير مقترحة' : 'Suggested Savings Plan',
          message: isArabic
              ? 'الالتزام بحد أسبوعي للمطاعم يوفر متوسط 15% من مصروفك الشهري.'
              : 'Setting a weekly dining cap typically saves ~15% on monthly discretionary spend.',
          generatedAt: now,
          actionableCategory: 'Savings',
        ),
      );
    }

    final target20 = snapshot.monthlyIncome.isPositive
        ? Money.fromMinorUnits(
            (snapshot.monthlyIncome.minorUnits * 20) ~/ 100,
            snapshot.monthlyIncome.currency,
          )
        : Money.zero(snapshot.totalBalance.currency);

    final topCat = snapshot.topExpenseCategory;
    final trimSuggestion = topCat != null
        ? Money.fromMinorUnits(
            (topCat.amount.minorUnits * 15) ~/ 100,
            topCat.amount.currency,
          )
        : Money.zero(snapshot.totalBalance.currency);

    final alertText = snapshot.alertBudgets.isNotEmpty
        ? (isArabic
              ? '\n3. ابدأ بضبط الفئات القريبة من الحد (${snapshot.overBudgetCategories.join('، ')}).'
              : '\n3. Prioritize tightening alert categories (${snapshot.overBudgetCategories.join(', ')}).')
        : (isArabic
              ? '\n3. استمر على نفس الانضباط وحافظ على تنبيهات 80% للميزانيات.'
              : '\n3. Keep up the discipline and watch 80% budget threshold alerts.');

    final netStatus = snapshot.netSavings.isNegative
        ? (isArabic
              ? 'عجز حالي قدره ${snapshot.netSavings.abs().format(locale)}'
              : 'current deficit of ${snapshot.netSavings.abs().format(locale)}')
        : (isArabic
              ? 'فائض حالي قدره ${snapshot.netSavings.format(locale)} (${snapshot.savingsRatePercent.toStringAsFixed(0)}%)'
              : 'current surplus of ${snapshot.netSavings.format(locale)} (${snapshot.savingsRatePercent.toStringAsFixed(0)}%)');

    return AiChatMessage(
      id: id,
      isUser: false,
      timestamp: now,
      text: isArabic
          ? 'خطة التوفير المخصصة لبياناتك:\n• وضعك الحالي: دخل ${snapshot.monthlyIncome.format(locale)} مقابل مصروف ${snapshot.monthlyExpense.format(locale)} ($netStatus).\n1. هدف الادخار (قاعدة 50/30/20): خصص ${target20.format(locale)} شهرياً إذا أمكن.${topCat != null ? '\n2. أكبر فئة إنفاق هي ${topCat.category} (${topCat.amount.format(locale)}): تقليص 15% يوفر ~${trimSuggestion.format(locale)}.' : '\n2. راقب الفئات المرنة كالمطاعم والاشتراكات.'}$alertText'
          : 'Personalized savings plan from your data:\n• Current status: ${snapshot.monthlyIncome.format(locale)} income vs ${snapshot.monthlyExpense.format(locale)} expenses ($netStatus).\n1. Savings target (50/30/20 rule): aim to set aside ${target20.format(locale)}/month.${topCat != null ? '\n2. Your top spend is ${topCat.category} (${topCat.amount.format(locale)}): trimming 15% saves ~${trimSuggestion.format(locale)}.' : '\n2. Trim discretionary categories like Dining and Subscriptions.'}$alertText',
      insight: AiInsight(
        id: 'ins-save-${now.millisecondsSinceEpoch}',
        title: isArabic ? 'فرصة توفير فورية' : 'Immediate Savings Opportunity',
        message: topCat != null
            ? (isArabic
                  ? 'خفض 15% من ${topCat.category} يضيف ${trimSuggestion.format(locale)} إلى مدخراتك الشهرية.'
                  : 'Trimming 15% from ${topCat.category} adds ${trimSuggestion.format(locale)} to monthly savings.')
            : (isArabic
                  ? 'رصيدك الصافي ${snapshot.totalBalance.format(locale)} — خصص جزءاً منه لخزنة الادخار يدوياً.'
                  : 'Your net balance is ${snapshot.totalBalance.format(locale)} — consider moving a fixed share to savings manually.'),
        generatedAt: now,
        actionableCategory: topCat?.category ?? 'Savings',
      ),
    );
  }

  AiChatMessage _buildOverviewReply({
    required String id,
    required DateTime now,
    required bool isArabic,
    required AiFinancialSnapshot? snapshot,
  }) {
    final locale = isArabic ? 'ar' : 'en';
    if (snapshot == null) {
      return AiChatMessage(
        id: id,
        isUser: false,
        timestamp: now,
        text: isArabic
            ? 'فهمت سؤالك! كمساعد مالي استشاري، أنصحك بمراجعة توزيع مصروفاتك حسب الفئة في شاشة التحليلات وتحديد سقف شهري للفئات الأعلى إنفاقاً. هل تريد نصيحة مخصصة للتوفير أو الميزانية؟'
            : 'Got it! As your advisory financial assistant, I recommend checking your category breakdown in Analytics and setting monthly caps for your top spending categories. Would you like tailored tips on savings or budgeting?',
      );
    }

    return AiChatMessage(
      id: id,
      isUser: false,
      timestamp: now,
      text: isArabic
          ? 'ملخص وضعك المالي الحالي (من BalanceCalculator):\n• إجمالي الأرصدة: ${snapshot.totalBalance.format(locale)} (${snapshot.accounts.length} حسابات)\n• الدخل: ${snapshot.monthlyIncome.format(locale)} | المصروفات: ${snapshot.monthlyExpense.format(locale)}\n• تنبيهات الميزانية: ${snapshot.alertBudgets.length} من أصل ${snapshot.budgets.length}\n\nاسألني عن: "أرصدة حساباتي"، "تحليل مصاريفي"، "حدود الميزانيات"، أو "ازاي أوفر أكتر؟".'
          : 'Here is your live financial overview (from BalanceCalculator):\n• Total Net Balance: ${snapshot.totalBalance.format(locale)} (${snapshot.accounts.length} accounts)\n• Income: ${snapshot.monthlyIncome.format(locale)} | Expenses: ${snapshot.monthlyExpense.format(locale)}\n• Budget Alerts: ${snapshot.alertBudgets.length} of ${snapshot.budgets.length}\n\nAsk me about: "My account balances", "Analyze my spending", "Budget limits", or "How can I save more?".',
    );
  }

  static bool _isMutationRequest(String lower) {
    const triggers = [
      'transfer',
      'send money',
      'pay ',
      'pay bill',
      'cancel',
      'delete',
      'remove',
      'withdraw',
      'deposit',
      'حول',
      'ادفع',
      'سدد',
      'الغي',
      'إلغاء',
      'امسح',
      'احذف',
      'اسحب',
    ];
    if (lower.trim() == 'pay') return true;
    return triggers.any(lower.contains);
  }

  static bool _isBalanceQuery(String lower) {
    const keywords = [
      'balance',
      'account',
      'wallet',
      'net worth',
      'رصيد',
      'أرصد',
      'ارصد',
      'حساب',
      'محفظ',
    ];
    return keywords.any(lower.contains);
  }

  static bool _isBudgetQuery(String lower) {
    const keywords = [
      'budget',
      'limit',
      'cap',
      'alert',
      'over budget',
      'over-budget',
      'over limit',
      'ميزاني',
      'حدود',
      'حد ',
      'تجاوز',
      'تنبيه',
    ];
    return keywords.any(lower.contains);
  }

  static bool _isExpenseQuery(String lower) {
    const keywords = [
      'spend',
      'expense',
      'analy',
      'cashflow',
      'cash flow',
      'مصروف',
      'مصاري',
      'انفاق',
      'إنفاق',
      'تحليل',
      'صرف',
    ];
    return keywords.any(lower.contains);
  }

  static bool _isSavingsQuery(String lower) {
    const keywords = ['save', 'saving', 'plan', 'وفر', 'توفير', 'ادخار', 'خطة'];
    return keywords.any(lower.contains);
  }
}
