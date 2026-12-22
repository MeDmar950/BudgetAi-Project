import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/categories_repository.dart';

/// Maps between Supabase `public.categories` rows and [CategoryItem].
abstract final class CategoryMapper {
  static CategoryItem fromRow(Map<String, dynamic> row) => CategoryItem(
    id: row['id'].toString(),
    ownerId: row['owner_id']?.toString(),
    nameKey: row['name_key']?.toString() ?? '',
    nameEn: row['name_en']?.toString() ?? '',
    nameAr: row['name_ar']?.toString() ?? '',
    transactionType: typeFromString(row['transaction_type']?.toString()),
    iconKey: row['icon_key']?.toString() ?? 'category',
    colorToken: row['color_token']?.toString() ?? 'slate',
    isArchived: row['is_archived'] == true,
  );

  static CategoryTransactionType typeFromString(String? value) =>
      switch (value) {
        'income' => CategoryTransactionType.income,
        'expense' => CategoryTransactionType.expense,
        'transfer' => CategoryTransactionType.transfer,
        _ => CategoryTransactionType.both,
      };

  static String typeToString(CategoryTransactionType type) => switch (type) {
    CategoryTransactionType.income => 'income',
    CategoryTransactionType.expense => 'expense',
    CategoryTransactionType.transfer => 'transfer',
    CategoryTransactionType.both => 'both',
  };
}

/// Supabase-backed implementation of [CategoriesRepository].
final class SupabaseCategoriesRepository implements CategoriesRepository {
  SupabaseCategoriesRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<CategoryItem>> getCategories({
    bool includeArchived = false,
  }) async {
    var query = _client.from('categories').select();
    if (!includeArchived) {
      query = query.eq('is_archived', false);
    }
    final rows = await query.order('name_en');
    return (rows as List)
        .whereType<Map>()
        .map((r) => CategoryMapper.fromRow(Map<String, dynamic>.from(r)))
        .toList(growable: false);
  }

  @override
  Future<CategoryItem> createCategory({
    required String ownerId,
    required String nameKey,
    required String nameEn,
    required String nameAr,
    required CategoryTransactionType transactionType,
    String iconKey = 'category',
    String colorToken = 'slate',
  }) async {
    final row = await _client
        .from('categories')
        .insert({
          'owner_id': ownerId,
          'name_key': nameKey.trim(),
          'name_en': nameEn.trim(),
          'name_ar': nameAr.trim(),
          'transaction_type': CategoryMapper.typeToString(transactionType),
          'icon_key': iconKey,
          'color_token': colorToken,
        })
        .select()
        .single();
    return CategoryMapper.fromRow(Map<String, dynamic>.from(row));
  }

  @override
  Future<void> archiveCategory({
    required String id,
    required String ownerId,
    required bool isArchived,
  }) async {
    await _client
        .from('categories')
        .update({'is_archived': isArchived})
        .eq('id', id)
        .eq('owner_id', ownerId);
  }
}

/// In-memory mock implementation of [CategoriesRepository] for tests/debug.
final class MockCategoriesRepository implements CategoriesRepository {
  final List<CategoryItem> _items = [
    const CategoryItem(
      id: 'sys-groceries',
      nameKey: 'groceries',
      nameEn: 'Groceries',
      nameAr: 'بقالة',
      transactionType: CategoryTransactionType.expense,
      iconKey: 'shopping_cart',
      colorToken: 'emerald',
    ),
    const CategoryItem(
      id: 'sys-transport',
      nameKey: 'transport',
      nameEn: 'Transport',
      nameAr: 'مواصلات',
      transactionType: CategoryTransactionType.expense,
      iconKey: 'directions_car',
      colorToken: 'blue',
    ),
    const CategoryItem(
      id: 'sys-salary',
      nameKey: 'salary',
      nameEn: 'Salary',
      nameAr: 'راتب',
      transactionType: CategoryTransactionType.income,
      iconKey: 'payments',
      colorToken: 'green',
    ),
  ];

  @override
  Future<List<CategoryItem>> getCategories({
    bool includeArchived = false,
  }) async => List.unmodifiable(
    includeArchived ? _items : _items.where((c) => !c.isArchived),
  );

  @override
  Future<CategoryItem> createCategory({
    required String ownerId,
    required String nameKey,
    required String nameEn,
    required String nameAr,
    required CategoryTransactionType transactionType,
    String iconKey = 'category',
    String colorToken = 'slate',
  }) async {
    final item = CategoryItem(
      id: 'mock-cat-${_items.length + 1}',
      ownerId: ownerId,
      nameKey: nameKey,
      nameEn: nameEn,
      nameAr: nameAr,
      transactionType: transactionType,
      iconKey: iconKey,
      colorToken: colorToken,
    );
    _items.add(item);
    return item;
  }

  @override
  Future<void> archiveCategory({
    required String id,
    required String ownerId,
    required bool isArchived,
  }) async {
    final idx = _items.indexWhere((c) => c.id == id && c.ownerId == ownerId);
    if (idx == -1) return;
    final current = _items[idx];
    _items[idx] = CategoryItem(
      id: current.id,
      ownerId: current.ownerId,
      nameKey: current.nameKey,
      nameEn: current.nameEn,
      nameAr: current.nameAr,
      transactionType: current.transactionType,
      iconKey: current.iconKey,
      colorToken: current.colorToken,
      isArchived: isArchived,
    );
  }
}
