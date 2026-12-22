/// Allowed transaction scopes for a category row in `public.categories`.
enum CategoryTransactionType { income, expense, transfer, both }

/// System or user-owned category mirroring `public.categories`.
final class CategoryItem {
  const CategoryItem({
    required this.id,
    this.ownerId,
    required this.nameKey,
    required this.nameEn,
    required this.nameAr,
    required this.transactionType,
    required this.iconKey,
    required this.colorToken,
    this.isArchived = false,
  });

  final String id;
  final String? ownerId; // null for system categories
  final String nameKey;
  final String nameEn;
  final String nameAr;
  final CategoryTransactionType transactionType;
  final String iconKey;
  final String colorToken;
  final bool isArchived;

  bool get isSystem => ownerId == null;

  String localizedName(bool isArabic) => isArabic ? nameAr : nameEn;
}

/// Contract for reading system + custom categories and managing custom rows.
abstract interface class CategoriesRepository {
  Future<List<CategoryItem>> getCategories({bool includeArchived = false});

  Future<CategoryItem> createCategory({
    required String ownerId,
    required String nameKey,
    required String nameEn,
    required String nameAr,
    required CategoryTransactionType transactionType,
    String iconKey = 'category',
    String colorToken = 'slate',
  });

  Future<void> archiveCategory({
    required String id,
    required String ownerId,
    required bool isArchived,
  });
}
