import 'transaction.dart';

final class TransactionAccountOption {
  const TransactionAccountOption({
    required this.id,
    required this.name,
    this.nameAr,
    required this.currencyCode,
    this.isArchived = false,
  });

  final String id;
  final String name;
  final String? nameAr;
  final String currencyCode;
  final bool isArchived;

  String localizedName(bool isArabic) =>
      isArabic && nameAr != null && nameAr!.trim().isNotEmpty
      ? nameAr!
      : name;
}

/// Contract for transaction data persistence and retrieval.
///
/// Implementations (e.g., Supabase Remote Datasource, Drift Local SQLite)
/// must enforce owner isolation and atomic database transactions.
abstract interface class TransactionRepository {
  /// Watches the stream of transactions for the authenticated user.
  Stream<List<Transaction>> watchTransactions({required String ownerId});

  /// Fetches all transactions for the authenticated user.
  Future<List<Transaction>> getTransactions({required String ownerId});

  /// Fetches one transaction by id for the authenticated owner.
  Future<Transaction?> getTransactionById({
    required String id,
    required String ownerId,
  });

  /// Fetches active accounts available to the transaction form.
  Future<List<TransactionAccountOption>> getAccountOptions({
    required String ownerId,
  });

  /// Inserts a new transaction record.
  Future<void> createTransaction(Transaction transaction);

  /// Updates an existing transaction.
  Future<void> updateTransaction(Transaction transaction);

  /// Creates an atomic transfer through the backend RPC.
  Future<Transaction> createTransfer({
    required String ownerId,
    required String sourceAccountId,
    required String destinationAccountId,
    required int amountMinor,
    required String category,
    required String description,
    required DateTime occurredAt,
    required String currencyCode,
  });

  /// Deletes a transaction by id.
  Future<void> deleteTransaction({required String id, required String ownerId});
}
