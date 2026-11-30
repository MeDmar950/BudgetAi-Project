import 'package:budget_ai/core/money/money.dart';
import 'package:budget_ai/features/recurring/domain/recurring_bill.dart';

/// Mock data for recurring bills and subscriptions.
abstract final class MockRecurringData {
  static List<RecurringBill> get mockBills => [
    RecurringBill(
      id: 'rec-001',
      name: 'إيجار الشقة',
      amount: Money.fromMajor(5000),
      category: 'Housing & Utilities',
      frequency: BillFrequency.monthly,
      dayOfMonth: 1,
      isActive: true,
      nextDueDate: DateTime(2026, 12, 1),
    ),
    RecurringBill(
      id: 'rec-002',
      name: 'إنترنت WE',
      amount: Money.fromMajor(250),
      category: 'Housing & Utilities',
      frequency: BillFrequency.monthly,
      dayOfMonth: 15,
      isActive: true,
      nextDueDate: DateTime(2026, 12, 15),
    ),
    RecurringBill(
      id: 'rec-003',
      name: 'قسط السيارة',
      amount: Money.fromMajor(3500),
      category: 'Transportation',
      frequency: BillFrequency.monthly,
      dayOfMonth: 5,
      isActive: true,
      nextDueDate: DateTime(2026, 12, 5),
    ),
    RecurringBill(
      id: 'rec-004',
      name: 'اشتراك Netflix',
      amount: Money.fromMajor(250),
      category: 'Entertainment',
      frequency: BillFrequency.monthly,
      dayOfMonth: 10,
      isActive: true,
      nextDueDate: DateTime(2026, 12, 10),
    ),
    RecurringBill(
      id: 'rec-005',
      name: 'فاتورة الكهرباء',
      amount: Money.fromMajor(400),
      category: 'Housing & Utilities',
      frequency: BillFrequency.monthly,
      dayOfMonth: 20,
      isActive: true,
      nextDueDate: DateTime(2026, 12, 20),
    ),
    RecurringBill(
      id: 'rec-006',
      name: 'تأمين صحي',
      amount: Money.fromMajor(800),
      category: 'Health & Medical',
      frequency: BillFrequency.quarterly,
      dayOfMonth: 1,
      isActive: true,
      nextDueDate: DateTime(2027, 1, 1),
    ),
    RecurringBill(
      id: 'rec-007',
      name: 'اشتراك النادي',
      amount: Money.fromMajor(1500),
      category: 'Entertainment',
      frequency: BillFrequency.yearly,
      dayOfMonth: 1,
      isActive: false,
      nextDueDate: DateTime(2027, 3, 1),
    ),
  ];
}
