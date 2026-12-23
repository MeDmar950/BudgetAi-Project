import 'package:budget_ai/core/money/currency.dart';
import 'package:budget_ai/core/money/money.dart';
import 'package:budget_ai/features/accounts/domain/account.dart';
import 'package:budget_ai/features/ai_assistant/data/ai_client.dart';
import 'package:budget_ai/features/budgets/domain/budget_model.dart';
import 'package:budget_ai/features/transactions/domain/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 20, 10, 0);

  List<Account> sampleAccounts() => [
    Account(
      id: 'acc-bank',
      name: 'CIB Bank',
      nameAr: 'بنك CIB',
      type: AccountType.bank,
      initialBalance: Money.fromMajor(10000),
      createdAt: now,
    ),
    Account(
      id: 'acc-cash',
      name: 'Cash Wallet',
      nameAr: 'محفظة الكاش',
      type: AccountType.cash,
      initialBalance: Money.fromMajor(2000),
      createdAt: now,
    ),
    Account(
      id: 'acc-excluded',
      name: 'Emergency Reserve',
      nameAr: 'احتياطي الطوارئ',
      type: AccountType.savings,
      initialBalance: Money.fromMajor(5000),
      includeInTotal: false,
      createdAt: now,
    ),
    Account(
      id: 'acc-archived',
      name: 'Old Wallet',
      nameAr: 'محفظة قديمة',
      type: AccountType.vodafoneCash,
      initialBalance: Money.fromMajor(999),
      isArchived: true,
      createdAt: now,
    ),
  ];

  List<Transaction> sampleTransactions() => [
    Transaction(
      id: 't1',
      ownerId: 'u1',
      amount: Money.fromMajor(5000),
      type: TransactionType.income,
      accountId: 'acc-bank',
      category: 'Salary',
      description: 'Monthly salary',
      dateTime: now,
    ),
    Transaction(
      id: 't2',
      ownerId: 'u1',
      amount: Money.fromMajor(1500),
      type: TransactionType.expense,
      accountId: 'acc-bank',
      category: 'Housing',
      description: 'Rent',
      dateTime: now,
    ),
    Transaction(
      id: 't3',
      ownerId: 'u1',
      amount: Money.fromMajor(500),
      type: TransactionType.expense,
      accountId: 'acc-cash',
      category: 'Dining & Drinks',
      description: 'Dinner',
      dateTime: now,
    ),
    Transaction(
      id: 't4',
      ownerId: 'u1',
      amount: Money.fromMajor(1000),
      type: TransactionType.transfer,
      accountId: 'acc-bank',
      destinationAccountId: 'acc-cash',
      category: 'Transfer',
      description: 'ATM withdrawal',
      dateTime: now,
    ),
    // Draft OCR transaction must be excluded from balances & expenses.
    Transaction(
      id: 't5-draft',
      ownerId: 'u1',
      amount: Money.fromMajor(9000),
      type: TransactionType.expense,
      accountId: 'acc-bank',
      category: 'Shopping',
      description: 'Unconfirmed OCR draft',
      dateTime: now,
      isDraft: true,
    ),
  ];

  List<BudgetModel> sampleBudgets() => [
    BudgetModel(
      id: 'b1',
      category: 'Dining & Drinks',
      limit: Money.fromMajor(400),
      spent: Money.fromMajor(500), // 125% -> exceeded100
    ),
    BudgetModel(
      id: 'b2',
      category: 'Housing',
      limit: Money.fromMajor(1800),
      spent: Money.fromMajor(1500), // 83% -> warning80
    ),
    BudgetModel(
      id: 'b3',
      category: 'Shopping',
      limit: Money.fromMajor(1000),
      spent: Money.fromMajor(200), // 20% -> safe
    ),
  ];

  group('AiFinancialSnapshot', () {
    test('computes BalanceCalculator balances and excludes drafts, transfers, and archived accounts', () {
      final snapshot = AiFinancialSnapshot.fromState(
        accounts: sampleAccounts(),
        transactions: sampleTransactions(),
        budgets: sampleBudgets(),
      );

      // CIB Bank: 10000 + 5000 - 1500 - 1000 = 12500
      // Cash Wallet: 2000 - 500 + 1000 = 2500
      // Emergency Reserve excluded from total; Old Wallet archived.
      expect(snapshot.totalBalance, Money.fromMajor(15000, Currency.egp));
      expect(snapshot.accounts.length, 3);
      expect(snapshot.accounts.first.id, 'acc-bank');
      expect(snapshot.accounts.first.balance, Money.fromMajor(12500));

      // CashFlow excludes transfer (1000) and draft (9000).
      expect(snapshot.monthlyIncome, Money.fromMajor(5000));
      expect(snapshot.monthlyExpense, Money.fromMajor(2000));
      expect(snapshot.netSavings, Money.fromMajor(3000));
      expect(snapshot.transferCount, 1);
      expect(snapshot.totalTransferred, Money.fromMajor(1000));
      expect(snapshot.draftCount, 1);

      // Top expense category is Housing (1500 of 2000 = 75%).
      expect(snapshot.topExpenseCategory?.category, 'Housing');
      expect(snapshot.topExpenseCategory?.sharePercentRounded, 75);

      // Alert budgets are Dining & Drinks (125%) and Housing (83%).
      expect(snapshot.alertBudgets.length, 2);
      expect(snapshot.overBudgetCategories, ['Dining & Drinks', 'Housing']);
    });
  });

  group('AiClient grounded responses & guardrails', () {
    late AiClient client;
    late AiFinancialSnapshot snapshot;

    setUp(() {
      client = AiClient();
      snapshot = AiFinancialSnapshot.fromState(
        accounts: sampleAccounts(),
        transactions: sampleTransactions(),
        budgets: sampleBudgets(),
      );
    });

    test(
      'getInitialInsights surfaces real over-budget alert and top expense',
      () {
        final insightsEn = client.getInitialInsights(
          isArabic: false,
          snapshot: snapshot,
        );
        expect(insightsEn.length, 2);
        expect(insightsEn.first.title, contains('Dining & Drinks'));
        expect(insightsEn.first.message, contains('125%'));
        expect(insightsEn.last.title, contains('Housing'));
        expect(insightsEn.last.message, contains('1500.00'));

        final insightsAr = client.getInitialInsights(
          isArabic: true,
          snapshot: snapshot,
        );
        expect(insightsAr.first.title, contains('Dining & Drinks'));
        expect(insightsAr.first.message, contains('125%'));
      },
    );

    test(
      'grounds account balance replies in BalanceCalculator figures',
      () async {
        final replyEn = await client.sendMessage(
          'Show my account balances',
          isArabic: false,
          snapshot: snapshot,
        );
        expect(replyEn.text, contains('15000.00'));
        expect(replyEn.text, contains('CIB Bank'));
        expect(replyEn.text, contains('12500.00'));
        expect(replyEn.text, contains('1 unconfirmed draft'));

        final replyAr = await client.sendMessage(
          'أرصدة حساباتي',
          isArabic: true,
          snapshot: snapshot,
        );
        expect(replyAr.text, contains('15000.00'));
        expect(replyAr.text, contains('بنك CIB'));
      },
    );

    test('grounds expense and budget replies in real snapshot data', () async {
      final expenseReply = await client.sendMessage(
        'Analyze my spending',
        isArabic: false,
        snapshot: snapshot,
      );
      expect(expenseReply.text, contains('5000.00'));
      expect(expenseReply.text, contains('2000.00'));
      expect(expenseReply.text, contains('Housing'));
      expect(expenseReply.text, contains('Excluded 1 internal transfer'));

      final budgetReply = await client.sendMessage(
        'Check budget limits',
        isArabic: true,
        snapshot: snapshot,
      );
      expect(budgetReply.text, contains('Dining & Drinks'));
      expect(budgetReply.text, contains('125%'));
      expect(budgetReply.text, contains('BalanceCalculator'));
    });

    test('grounds savings advice while keeping 50/30/20 guidance', () async {
      final reply = await client.sendMessage(
        'ازاي أوفر أكتر؟',
        isArabic: true,
        snapshot: snapshot,
      );
      expect(reply.text, contains('50/30/20'));
      expect(reply.text, contains('1000.00')); // 20% of 5000 salary
      expect(reply.text, contains('Housing'));
    });

    test(
      'enforces non-authoritative guardrail even with live snapshot',
      () async {
        for (final prompt in const [
          'Please transfer 500 EGP to Cash',
          'Pay my electricity bill now',
          'حول 500 جنيه من البنك للكاش',
          'ادفع فاتورة الكهرباء',
          'الغي الاشتراك',
        ]) {
          final isAr = RegExp(r'[\u0600-\u06FF]').hasMatch(prompt);
          final reply = await client.sendMessage(
            prompt,
            isArabic: isAr,
            snapshot: snapshot,
          );
          expect(reply.insight, isNull);
          if (isAr) {
            expect(reply.text, contains('لا أستطيع تنفيذ تحويلات'));
          } else {
            expect(reply.text, contains('cannot execute transfers'));
          }
        }
      },
    );
  });
}
