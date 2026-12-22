import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/ai_insight.dart';
import '../domain/ai_repository.dart';

/// Maps between Supabase `ai_insights` / `ai_chat_messages` rows and domain models.
abstract final class AiMapper {
  static AiInsight insightFromRow(Map<String, dynamic> row) => AiInsight(
    id: row['id'].toString(),
    title: row['title']?.toString() ?? '',
    message: row['message']?.toString() ?? '',
    generatedAt:
        DateTime.tryParse(row['created_at']?.toString() ?? '') ??
        DateTime.now(),
    actionableCategory: row['actionable_category']?.toString(),
  );

  static AiChatMessage messageFromRow(Map<String, dynamic> row) =>
      AiChatMessage(
        id: row['id'].toString(),
        ownerId: row['owner_id'].toString(),
        role: row['role']?.toString() == 'assistant'
            ? AiChatRole.assistant
            : AiChatRole.user,
        text: row['text']?.toString() ?? '',
        insightId: row['insight_id']?.toString(),
        createdAt:
            DateTime.tryParse(row['created_at']?.toString() ?? '') ??
            DateTime.now(),
      );

  static String insightStatusToString(AiInsightStatus status) =>
      switch (status) {
        AiInsightStatus.newInsight => 'new',
        AiInsightStatus.accepted => 'accepted',
        AiInsightStatus.dismissed => 'dismissed',
      };
}

/// Supabase-backed implementation of [AiRepository].
final class SupabaseAiRepository implements AiRepository {
  SupabaseAiRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<AiInsight>> getInsights({required String ownerId}) async {
    final rows = await _client
        .from('ai_insights')
        .select()
        .eq('owner_id', ownerId)
        .order('created_at', ascending: false);
    return (rows as List)
        .whereType<Map>()
        .map((r) => AiMapper.insightFromRow(Map<String, dynamic>.from(r)))
        .toList(growable: false);
  }

  @override
  Future<void> updateInsightStatus({
    required String id,
    required String ownerId,
    required AiInsightStatus status,
  }) async {
    await _client
        .from('ai_insights')
        .update({'status': AiMapper.insightStatusToString(status)})
        .eq('id', id)
        .eq('owner_id', ownerId);
  }

  @override
  Future<List<AiChatMessage>> getChatMessages({required String ownerId}) async {
    final rows = await _client
        .from('ai_chat_messages')
        .select()
        .eq('owner_id', ownerId)
        .order('created_at', ascending: true);
    return (rows as List)
        .whereType<Map>()
        .map((r) => AiMapper.messageFromRow(Map<String, dynamic>.from(r)))
        .toList(growable: false);
  }

  @override
  Future<AiChatMessage> sendUserMessage({
    required String ownerId,
    required String text,
    String? insightId,
  }) async {
    final row = await _client
        .from('ai_chat_messages')
        .insert({
          'owner_id': ownerId,
          'role': 'user',
          'text': text.trim(),
          'insight_id': ?insightId,
        })
        .select()
        .single();
    return AiMapper.messageFromRow(Map<String, dynamic>.from(row));
  }
}
