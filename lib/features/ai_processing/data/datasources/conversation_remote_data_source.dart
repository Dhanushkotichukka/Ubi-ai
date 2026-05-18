import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/conversation_entity.dart';
import 'package:uuid/uuid.dart';

class ConversationRemoteDataSource {
  final supabase = Supabase.instance.client;
  final _uuid = const Uuid();

  /// Get or create user ID
  Future<String> _getUserId() async {
    return '00000000-0000-0000-0000-000000000001';
  }

  /// Store conversation in Supabase
  Future<void> storeConversation(ConversationEntity conversation) async {
    try {
      final userId = await _getUserId();
      // Generate a UUID for the remote record if not present (Isar uses int ID)
      final remoteId = _uuid.v4();

      debugPrint('☁️ Uploading conversation to Supabase...');

      await supabase.from('conversations').insert({
        'id': remoteId,
        'user_id': userId,
        'user_message': conversation.userMessage,
        'ai_response': conversation.aiResponse,
        'detected_intent': conversation.detectedIntent,
        'command_executed': conversation.commandExecuted,
        'session_id': conversation.sessionId,
        'module': conversation.module, // New Pillar 4 tracking
        'created_at': conversation.timestamp.toIso8601String(),
      });
      
      debugPrint('✅ Conversation uploaded to Supabase');
    } catch (e) {
      debugPrint('❌ Error uploading conversation to Supabase: $e');
      // Don't throw, just log. Local storage is primary.
    }
  }

  /// Get recent conversations from Supabase
  Future<List<ConversationEntity>> getRecentConversations({int limit = 20}) async {
    try {
      final userId = await _getUserId();
      debugPrint('☁️ Fetching recent conversations from Supabase...');
      
      final response = await supabase
          .from('conversations')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(limit);

      final List<ConversationEntity> conversations = [];
      
      for (final item in response) {
         conversations.add(ConversationEntity(
            userMessage: item['user_message'],
            aiResponse: item['ai_response'],
            detectedIntent: item['detected_intent'],
            commandExecuted: item['command_executed'],
            sessionId: item['session_id'].toString(),
            timestamp: DateTime.parse(item['created_at']),
            remoteId: item['id'], // Correctly mapping UUID to remoteId
            module: item['module'], // Pillar 4 tracking
         ));
      }
      
      debugPrint('✅ Fetched ${conversations.length} conversations from Supabase');
      return conversations;
    } catch (e) {
      debugPrint('❌ Error fetching conversations from Supabase: $e');
      return [];
    }
  }

  /// search conversations (optional, currently using local)
  Future<List<ConversationEntity>> searchConversations(String query) async {
    // Implement semantic search here if needed later
    return [];
  }
}
