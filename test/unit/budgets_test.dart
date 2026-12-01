import 'package:budget_ai/core/money/money.dart';
import 'package:budget_ai/features/budgets/data/mock_budgets_repository.dart';
import 'package:budget_ai/features/budgets/domain/budget_model.dart';
import 'package:flutter_test/flutter_test.dart';

BudgetModel _budget(int limit, int spent) => BudgetModel(
  id: 'x',
  category: 'Test',
  limit: Money.fromMinorUnits(limit),
  spent: Money.fromMinorUnits(spent),
);

void main() {
  group('BudgetModel.state', () {
    test(
      'green below 80%',
      () => expect(_budget(10000, 7900).state, BudgetState.safe),
    );
    test('yellow from 80% to 100%', () {
      expect(_budget(10000, 8000).state, BudgetState.warning);
      expect(_budget(10000, 10000).state, BudgetState.warning);
    });
    test(
      'red above 100%',
      () => expect(_budget(10000, 10001).state, BudgetState.over),
    );
    test(
      'zero limit does not crash',
      () => expect(_budget(0, 500).state, BudgetState.safe),
    );
  });

  group('MockBudgetsRepository', () {
    test('add, update and delete', () {
      final repo = MockBudgetsRepository();
      final start = repo.getAll().length;

      repo.add(
        category: 'Gym',
        limit: Money.fromMinorUnits(3000),
        spent: Money.zero(),
      );
      expect(repo.getAll().length, start + 1);

      final added = repo.getAll().last;
      repo.update(added.copyWith(category: 'Fitness'));
      expect(repo.getAll().last.category, 'Fitness');

      repo.delete(added.id);
      expect(repo.getAll().length, start);
    });
  });
}
