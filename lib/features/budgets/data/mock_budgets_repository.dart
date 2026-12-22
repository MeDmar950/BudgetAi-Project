import '../../../core/money/money.dart';
import '../domain/budget_model.dart';

/// Mock in-memory repository for monthly category budgets.
class MockBudgetsRepository {
  int _nextId = 100;

  final List<BudgetModel> _items = [
    BudgetModel(
      id: '1',
      category: 'Food & Groceries',
      limit: Money.fromMinorUnits(60000),
      spent: Money.fromMinorUnits(45000),
    ),
    BudgetModel(
      id: '2',
      category: 'Transportation',
      limit: Money.fromMinorUnits(15000),
      spent: Money.fromMinorUnits(13000),
    ),
    BudgetModel(
      id: '3',
      category: 'Entertainment',
      limit: Money.fromMinorUnits(10000),
      spent: Money.fromMinorUnits(12000),
    ),
    BudgetModel(
      id: '4',
      category: 'Shopping',
      limit: Money.fromMinorUnits(20000),
      spent: Money.fromMinorUnits(6000),
    ),
    BudgetModel(
      id: '5',
      category: 'Bills & Utilities',
      limit: Money.fromMinorUnits(50000),
      spent: Money.fromMinorUnits(41000),
    ),
  ];

  List<BudgetModel> getAll() => List.unmodifiable(_items);

  void add({
    required String category,
    required Money limit,
    required Money spent,
  }) {
    _items.add(
      BudgetModel(
        id: '${_nextId++}',
        category: category,
        limit: limit,
        spent: spent,
      ),
    );
  }

  void update(BudgetModel budget) {
    final index = _items.indexWhere((b) => b.id == budget.id);
    if (index != -1) _items[index] = budget;
  }

  void delete(String id) {
    _items.removeWhere((b) => b.id == id);
  }

  void replaceAll(List<BudgetModel> items) {
    _items
      ..clear()
      ..addAll(items);
  }
}
