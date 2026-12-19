import 'dart:async';
import 'dart:typed_data';

import 'package:budget_ai/core/money/money.dart';

import '../domain/receipt_draft.dart';
import '../domain/receipt_draft_repository.dart';

/// Reactive in-memory implementation of [ReceiptDraftRepository] backed by a
/// `receipt_drafts` table structure storing exact column maps (`is_draft = true`).
class InMemoryReceiptDraftRepository implements ReceiptDraftRepository {
  InMemoryReceiptDraftRepository({List<ReceiptDraft> initialDrafts = const []}) {
    for (final draft in initialDrafts) {
      _rows[draft.id] = draft.toMap();
      if (draft.imageBytes != null) {
        _imageCache[draft.id] = draft.imageBytes!;
      }
    }
  }

  /// Internal table mirroring Postgres `public.receipt_drafts`.
  final Map<String, Map<String, dynamic>> _rows = {};
  final Map<String, Uint8List> _imageCache = {};
  final StreamController<List<ReceiptDraft>> _controller =
      StreamController<List<ReceiptDraft>>.broadcast();

  /// Read-only snapshot of raw `receipt_drafts` rows (for debugging and tests).
  List<Map<String, dynamic>> get rawRows => List.unmodifiable(
    _rows.values.map((row) => Map<String, dynamic>.unmodifiable(row)),
  );

  List<ReceiptDraft> _draftsForOwner(String ownerId) {
    final items = _rows.values
        .where((row) => row['owner_id'] == ownerId)
        .map(
          (row) => ReceiptDraft.fromMap(
            row,
            imageBytes: _imageCache[row['id'] as String],
          ),
        )
        .toList()
      ..sort((a, b) {
        final ad = a.createdAt ?? a.detectedDate;
        final bd = b.createdAt ?? b.detectedDate;
        return bd.compareTo(ad);
      });
    return List.unmodifiable(items);
  }

  void _emit(String ownerId) {
    if (!_controller.isClosed) {
      _controller.add(_draftsForOwner(ownerId));
    }
  }

  @override
  Stream<List<ReceiptDraft>> watchDrafts({required String ownerId}) async* {
    yield _draftsForOwner(ownerId);
    yield* _controller.stream.map(
      (list) => list.where((d) => d.ownerId == ownerId).toList(growable: false),
    );
  }

  @override
  Future<List<ReceiptDraft>> getDrafts({required String ownerId}) async {
    return _draftsForOwner(ownerId);
  }

  @override
  Future<ReceiptDraft?> getDraftById({
    required String id,
    required String ownerId,
  }) async {
    final row = _rows[id];
    if (row == null || row['owner_id'] != ownerId) return null;
    return ReceiptDraft.fromMap(row, imageBytes: _imageCache[id]);
  }

  @override
  Future<ReceiptDraft> saveDraft(ReceiptDraft draft) async {
    final now = DateTime.now().toUtc();
    // Invariant: newly saved OCR records MUST be persisted as drafts.
    final enforcedDraft = draft.copyWith(
      status: ReceiptDraftStatus.draft,
      isDraft: true,
      createdAt: draft.createdAt ?? now,
      updatedAt: now,
    );
    _rows[enforcedDraft.id] = enforcedDraft.toMap();
    if (enforcedDraft.imageBytes != null) {
      _imageCache[enforcedDraft.id] = enforcedDraft.imageBytes!;
    }
    _emit(enforcedDraft.ownerId);
    return enforcedDraft;
  }

  @override
  Future<ReceiptDraft> updateDraft(ReceiptDraft draft) async {
    final existing = _rows[draft.id];
    if (existing == null || existing['owner_id'] != draft.ownerId) {
      return saveDraft(draft);
    }
    final updated = draft.copyWith(updatedAt: DateTime.now().toUtc());
    _rows[updated.id] = updated.toMap();
    if (updated.imageBytes != null) {
      _imageCache[updated.id] = updated.imageBytes!;
    }
    _emit(updated.ownerId);
    return updated;
  }

  @override
  Future<ReceiptDraft> markConfirmed({
    required String id,
    required String ownerId,
    required String transactionId,
    required Money confirmedAmount,
    required String confirmedCategory,
    String? confirmedMerchant,
  }) async {
    final row = _rows[id];
    if (row == null || row['owner_id'] != ownerId) {
      throw StateError('Receipt draft $id not found for owner $ownerId');
    }
    final current = ReceiptDraft.fromMap(row, imageBytes: _imageCache[id]);
    if (current.status == ReceiptDraftStatus.confirmed) {
      throw StateError('Receipt draft $id has already been confirmed.');
    }

    final confirmed = current.copyWith(
      extractedAmount: confirmedAmount,
      suggestedCategory: confirmedCategory,
      detectedMerchant:
          (confirmedMerchant != null && confirmedMerchant.trim().isNotEmpty)
          ? confirmedMerchant.trim()
          : current.detectedMerchant,
      status: ReceiptDraftStatus.confirmed,
      isDraft: false,
      linkedTransactionId: transactionId,
      updatedAt: DateTime.now().toUtc(),
    );

    _rows[id] = confirmed.toMap();
    _emit(ownerId);
    return confirmed;
  }

  @override
  Future<ReceiptDraft> markDiscarded({
    required String id,
    required String ownerId,
  }) async {
    final row = _rows[id];
    if (row == null || row['owner_id'] != ownerId) {
      throw StateError('Receipt draft $id not found for owner $ownerId');
    }
    final current = ReceiptDraft.fromMap(row, imageBytes: _imageCache[id]);
    final discarded = current.copyWith(
      status: ReceiptDraftStatus.discarded,
      isDraft: false,
      updatedAt: DateTime.now().toUtc(),
    );
    _rows[id] = discarded.toMap();
    _emit(ownerId);
    return discarded;
  }

  @override
  Future<void> deleteDraft({
    required String id,
    required String ownerId,
  }) async {
    final row = _rows[id];
    if (row != null && row['owner_id'] == ownerId) {
      _rows.remove(id);
      _imageCache.remove(id);
      _emit(ownerId);
    }
  }

  void dispose() {
    _controller.close();
  }
}
