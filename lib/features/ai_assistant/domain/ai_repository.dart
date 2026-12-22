import 'ai_insight.dart';

/// Lifecycle status matching `public.ai_insights.status`.
enum AiInsightStatus { newInsight, accepted, dismissed }

/// Sender role matching `public.ai_chat_messages.role`.
enum AiChatRole { user, assistant }

/// Persisted chat message mirroring `public.ai_chat_messages`.
final class AiChatMessage {
  const AiChatMessage({
    required this.id,
    required this.ownerId,
    required this.role,
    required this.text,
    this.insightId,
    required this.createdAt,
  });

  final String id;
  final String ownerId;
  final AiChatRole role;
  final String text;
  final String? insightId;
  final DateTime createdAt;
}

/// Advisory AI repository contract.
///
/// Clients can only read insights/messages, update an insight's status, and
/// append `user` messages. Server-side Edge Functions author assistant replies
/// and generated insights.
abstract interface class AiRepository {
  Future<List<AiInsight>> getInsights({required String ownerId});

  Future<void> updateInsightStatus({
    required String id,
    required String ownerId,
    required AiInsightStatus status,
  });

  Future<List<AiChatMessage>> getChatMessages({required String ownerId});

  Future<AiChatMessage> sendUserMessage({
    required String ownerId,
    required String text,
    String? insightId,
  });
}
