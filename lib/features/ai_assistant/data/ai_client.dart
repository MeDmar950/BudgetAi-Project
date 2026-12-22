import '../../../core/money/money.dart';
import '../domain/ai_insight.dart';

/// Deterministic financial snapshot passed to [AiClient] so advice is grounded
/// in real balances and transactions computed by [BalanceCalculator].
final class AiFinancialSnapshot {
  const AiFinancialSnapshot({
    required this.totalBalance,
    required this.monthlyIncome,
    required this.monthlyExpense,
    this.overBudgetCategories = const [],
  });

  final Money totalBalance;
  final Money monthlyIncome;
  final Money monthlyExpense;
  final List<String> overBudgetCategories;

  Money get netSavings => monthlyIncome - monthlyExpense;
}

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

/// Mock advisory AI client.
///
/// Strictly enforces domain guardrails:
/// - Advisory only: never mutates accounts, budgets, or transactions.
/// - Never claims to have transferred money, paid bills, or cancelled subscriptions.
class AiClient {
  /// Returns initial proactive insights shown at the start of a chat session.
  List<AiInsight> getInitialInsights({required bool isArabic}) {
    final now = DateTime.now();
    if (isArabic) {
      return [
        AiInsight(
          id: 'ins-1',
          title: 'تنبيه ميزانية الطعام',
          message:
              'مصروفات الطعام والمطاعم وصلت 75% من الميزانية الشهرية. جرب تقليل الطلبات الخارجية هذا الأسبوع للحفاظ على الهدف.',
          generatedAt: now,
          actionableCategory: 'Food & Dining',
        ),
        AiInsight(
          id: 'ins-2',
          title: 'فرصة توفير في الاشتراكات',
          message:
              'لديك عدة اشتراكات متكررة نشطة. مراجعتها من شاشة الفواتير المتكررة قد توفر لك حتى 300 ج.م شهرياً.',
          generatedAt: now,
          actionableCategory: 'Subscriptions',
        ),
      ];
    }
    return [
      AiInsight(
        id: 'ins-1',
        title: 'Dining Budget Heads-Up',
        message:
            'Your Food & Dining spending is at 75% of the monthly cap. Cooking at home a few more days this week keeps you on track.',
        generatedAt: now,
        actionableCategory: 'Food & Dining',
      ),
      AiInsight(
        id: 'ins-2',
        title: 'Subscription Savings Idea',
        message:
            'You have multiple active recurring bills. Reviewing unused plans in Recurring Bills could save up to 300 EGP/month.',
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
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final lower = prompt.toLowerCase();
    final now = DateTime.now();

    // Guardrail: refuse any request to execute financial mutations directly.
    if (lower.contains('transfer') ||
        lower.contains('pay') ||
        lower.contains('cancel') ||
        lower.contains('حول') ||
        lower.contains('ادفع') ||
        lower.contains('الغي')) {
      return AiChatMessage(
        id: 'ai-${now.millisecondsSinceEpoch}',
        isUser: false,
        timestamp: now,
        text: isArabic
            ? 'أنا مساعد استشاري فقط ولا أستطيع تنفيذ تحويلات أو دفع فواتير أو إلغاء اشتراكات نيابةً عنك. يمكنك تنفيذ هذه الإجراءات بنفسك بأمان من شاشات المعاملات أو الفواتير المتكررة.'
            : 'I am an advisory assistant only and cannot execute transfers, pay bills, or cancel subscriptions on your behalf. You can safely perform those actions yourself from the Transactions or Recurring Bills screens.',
      );
    }

    if (lower.contains('save') ||
        lower.contains('وفر') ||
        lower.contains('توفير')) {
      return AiChatMessage(
        id: 'ai-${now.millisecondsSinceEpoch}',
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

    if (lower.contains('budget') ||
        lower.contains('ميزاني') ||
        lower.contains('مصاري')) {
      final summaryLine = snapshot == null
          ? ''
          : (isArabic
                ? '\n• صافي رصيدك الحالي: ${snapshot.totalBalance.format('ar')}\n• إجمالي الدخل: ${snapshot.monthlyIncome.format('ar')} | المصروف: ${snapshot.monthlyExpense.format('ar')}'
                : '\n• Current Net Balance: ${snapshot.totalBalance.format('en')}\n• Income: ${snapshot.monthlyIncome.format('en')} | Expense: ${snapshot.monthlyExpense.format('en')}');
      final alertLine =
          snapshot != null && snapshot.overBudgetCategories.isNotEmpty
          ? (isArabic
                ? '\n• فئات تجاوزت التنبيه: ${snapshot.overBudgetCategories.join('، ')}'
                : '\n• Categories near/over limit: ${snapshot.overBudgetCategories.join(', ')}')
          : '';
      return AiChatMessage(
        id: 'ai-${now.millisecondsSinceEpoch}',
        isUser: false,
        timestamp: now,
        text: isArabic
            ? 'ملخص ميزانيتك من بياناتك الفعلية:$summaryLine$alertLine\nراقب الفئات التي تتجاوز 80% من الحد الشهري مبكراً. (الأرقام محسوبة بدقة من دفتر المعاملات).'
            : 'Grounded summary from your live ledger:$summaryLine$alertLine\nWatch categories crossing 80% of their monthly cap. (Totals are computed deterministically by BalanceCalculator.)',
      );
    }

    return AiChatMessage(
      id: 'ai-${now.millisecondsSinceEpoch}',
      isUser: false,
      timestamp: now,
      text: isArabic
          ? 'فهمت سؤالك! كمساعد مالي استشاري، أنصحك بمراجعة توزيع مصروفاتك حسب الفئة في شاشة التحليلات وتحديد سقف شهري للفئات الأعلى إنفاقاً. هل تريد نصيحة مخصصة للتوفير أو الميزانية؟'
          : 'Got it! As your advisory financial assistant, I recommend checking your category breakdown in Analytics and setting monthly caps for your top spending categories. Would you like tailored tips on savings or budgeting?',
    );
  }
}
