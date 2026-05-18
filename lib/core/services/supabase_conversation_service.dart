import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import '../../features/ai_processing/data/models/conversation_entity.dart';
import './embedding_service.dart';

/// Service for managing conversation history in Supabase with vector search
class SupabaseConversationService {
  final supabase = Supabase.instance.client;
  final embeddingService = EmbeddingService();
  
  /// Get or create user ID based on device
  Future<String> _getUserId() async {
    return '00000000-0000-0000-0000-000000000001';
  }
  
  /// Store a conversation in Supabase with vector embedding
  Future<void> storeConversation(ConversationEntity conversation) async {
    try {
      final userId = await _getUserId();
      
      debugPrint('💾 Storing conversation to Supabase');
      
      // Get embedding for the conversation (combine user message and AI response)
      final conversationText = '${conversation.userMessage} ${conversation.aiResponse}';
      final embedding = await embeddingService.getEmbedding(conversationText);
      
      await supabase.from('conversations').insert({
        'user_id': userId,
        'user_message': conversation.userMessage,
        'ai_response': conversation.aiResponse,
        'intent': conversation.detectedIntent,
        'command_executed': conversation.commandExecuted,
        'session_id': conversation.sessionId,
        'timestamp': conversation.timestamp.toIso8601String(),
        'embedding': embedding,
      });
      
      debugPrint('✅ Stored conversation to Supabase');
    } catch (e, stackTrace) {
      debugPrint('❌ Error storing conversation: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }
  
  /// Get recent conversations, sorted by timestamp
  Future<List<ConversationEntity>> getRecentConversations({int limit = 10}) async {
    try {
      final userId = await _getUserId();
      
      debugPrint('📚 Fetching recent conversations from Supabase (limit: $limit)');
      
      final response = await supabase
          .from('conversations')
          .select()
          .eq('user_id', userId)
          .order('timestamp', ascending: false)
          .limit(limit);
      
      final conversations = (response as List).map((item) => ConversationEntity(
        timestamp: DateTime.parse(item['timestamp']),
        userMessage: item['user_message'],
        aiResponse: item['ai_response'],
        detectedIntent: item['intent'],
        commandExecuted: item['command_executed'],
        sessionId: item['session_id']?.toString() ?? 'unknown', // Ensure String
      )).toList();
      
      debugPrint('✅ Fetched ${conversations.length} conversations from Supabase');
      return conversations;
    } catch (e) {
      debugPrint('❌ Error getting conversations: $e');
      return [];
    }
  }
  
  /// Search conversations using semantic similarity
  Future<List<ConversationEntity>> searchConversations(String query) async {
    try {
      final userId = await _getUserId();
      
      debugPrint('🔍 Searching conversations for: $query');
      
      // Get embedding for the search query
      final queryEmbedding = await embeddingService.getEmbedding(query);
      
      // Semantic search using vector similarity
      final response = await supabase.rpc('match_conversations', params: {
        'query_embedding': queryEmbedding,
        'match_user_id': userId,
        'match_threshold': 0.7,
        'match_count': 5,
      });
      
      final conversations = (response as List).map((item) => ConversationEntity(
        timestamp: DateTime.parse(item['timestamp']),
        userMessage: item['user_message'],
        aiResponse: item['ai_response'],
        detectedIntent: null,
        commandExecuted: null,
        sessionId: 'unknown', // FIXED: Was 0 (int), now String
      )).toList();
      
      debugPrint('✅ Found ${conversations.length} matching conversations');
      return conversations;
    } catch (e) {
      debugPrint('❌ Error searching conversations: $e');
      return [];
    }
  }
  
  /// Get current session ID
  Future<String> getCurrentSessionId() async {
    return DateTime.now().millisecondsSinceEpoch.toString(); // FIXED: Return String
  }
}
