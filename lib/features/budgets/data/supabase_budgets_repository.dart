import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../domain/budget_model.dart';
import '../domain/budgets_repository.dart';

/// Maps between Supabase `public.budgets` / `budget_progress` rows and domain models.
abstract final class BudgetMapper {
  static BudgetProgress progressFromRow(Map<String, dynamic> row) {
    final limitMinor = _parseInt(row['limit_minor']);
    final spentMinor = _parseInt(row['spent_minor']);
    final remainingMinor = _parseInt(row['remaining_minor']);

    return BudgetProgress(
      budgetId: row['budget_id'].toString(),
      category: row['category']?.toString() ?? '',
      period: periodFromString(row['period']?.toString()),
      currencyCode: row['currency_code']?.toString() ?? 'EGP',
      limit: Money.fromMinorUnits(limitMinor, Currency.egp),
      spent: Money.fromMinorUnits(spentMinor, Currency.egp),
      remaining: Money.fromMinorUnits(remainingMinor, Currency.egp),
      alertThresholdPercent: _parseInt(row['alert_threshold_percent'], 80),
      state: stateFromString(row['progress_status']?.toString()),
    );
  }

  static BudgetModel budgetFromRow(Map<String, dynamic> row) {
    final limitMinor = _parseInt(row['limit_minor']);
    return BudgetModel(
      id: row['id'].toString(),
      category: row['category']?.toString() ?? '',
      limit: Money.fromMinorUnits(limitMinor, Currency.egp),
      spent: Money.zero(Currency.egp),
    );
  }

  static BudgetPeriod periodFromString(String? value) => switch (value) {
    'weekly' => BudgetPeriod.weekly,
    'yearly' => BudgetPeriod.yearly,
    _ => BudgetPeriod.monthly,
  };

  static String periodToString(BudgetPeriod period) => switch (period) {
    BudgetPeriod.weekly => 'weekly',
    BudgetPeriod.monthly => 'monthly',
    BudgetPeriod.yearly => 'yearly',
  };

  static BudgetState stateFromString(String? value) => switch (value) {
    'over' => BudgetState.over,
    'warning' => BudgetState.warning,
    _ => BudgetState.safe,
  };

  static String formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static int _parseInt(Object? raw, [int fallback = 0]) {
    if (raw is int) return raw;
    if (raw is String) return int.tryParse(raw) ?? fallback;
    return fallback;
  }
}

/// Supabase-backed implementation of [BudgetsRepository].
final class SupabaseBudgetsRepository implements BudgetsRepository {
  SupabaseBudgetsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<BudgetProgress>> getBudgetProgress({
    required DateTime periodStart,
    required DateTime periodEnd,
  }) async {
    final rows = await _client.rpc(
      'budget_progress',
      params: {
        'p_period_start': BudgetMapper.formatIsoDate(periodStart),
        'p_period_end': BudgetMapper.formatIsoDate(periodEnd),
      },
    );
    return (rows as List)
        .whereType<Map>()
        .map((r) => BudgetMapper.progressFromRow(Map<String, dynamic>.from(r)))
        .toList(growable: false);
  }

  @override
  Future<BudgetModel> createBudget({
    required String ownerId,
    required String category,
    required Money limit,
    BudgetPeriod period = BudgetPeriod.monthly,
    int alertThresholdPercent = 80,
  }) async {
    final row = await _client
        .from('budgets')
        .insert({
          'owner_id': ownerId,
          'category': category.trim(),
          'limit_minor': limit.minorUnits,
          'period': BudgetMapper.periodToString(period),
          'currency_code': limit.currency.code,
          'alert_threshold_percent': alertThresholdPercent,
        })
        .select()
        .single();
    return BudgetMapper.budgetFromRow(Map<String, dynamic>.from(row));
  }

  @override
  Future<BudgetModel> updateBudget({
    required String id,
    required String ownerId,
    required String category,
    required Money limit,
    BudgetPeriod period = BudgetPeriod.monthly,
    int alertThresholdPercent = 80,
  }) async {
    final row = await _client
        .from('budgets')
        .update({
          'category': category.trim(),
          'limit_minor': limit.minorUnits,
          'period': BudgetMapper.periodToString(period),
          'currency_code': limit.currency.code,
          'alert_threshold_percent': alertThresholdPercent,
        })
        .eq('id', id)
        .eq('owner_id', ownerId)
        .select()
        .single();
    return BudgetMapper.budgetFromRow(Map<String, dynamic>.from(row));
  }

  @override
  Future<void> deleteBudget({
    required String id,
    required String ownerId,
  }) async {
    await _client.from('budgets').delete().eq('id', id).eq('owner_id', ownerId);
  }
}
