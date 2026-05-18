import 'package:isar/isar.dart';
import '../models/conversation_entity.dart';
import 'package:flutter/material.dart';

class ConversationLocalDataSource {
  final Isar isar;
  String? _currentSessionId;

  ConversationLocalDataSource(this.isar);

  /// Get or create current session ID
  Future<String> getCurrentSessionId() async {
    if (_currentSessionId != null) return _currentSessionId!;
    
    // Session ID is based on app launch time (timestamp in seconds)
    _currentSessionId = (DateTime.now().millisecondsSinceEpoch ~/ 1000).toString();
    return _currentSessionId!;
  }

  /// Store a conversation
  Future<void> storeConversation(ConversationEntity conversation) async {
    await isar.writeTxn(() async {
      await isar.conversationEntitys.put(conversation);
    });
    debugPrint("Stored conversation: ${conversation.userMessage.substring(0, 20)}...");
  }

  /// Get recent conversations (last N)
  Future<List<ConversationEntity>> getRecentConversations({int limit = 10}) async {
    return await isar.conversationEntitys
        .where()
        .sortByTimestampDesc()
        .limit(limit)
        .findAll();
  }

  /// Get conversations from specific session
  Future<List<ConversationEntity>> getSessionConversations(String sessionId) async {
    return await isar.conversationEntitys
        .filter()
        .sessionIdEqualTo(sessionId)
        .sortByTimestamp()
        .findAll();
  }

  /// Search conversations by content
  Future<List<ConversationEntity>> searchConversations(String query) async {
    final lowerQuery = query.toLowerCase();
    return await isar.conversationEntitys
        .filter()
        .userMessageContains(lowerQuery, caseSensitive: false)
        .or()
        .aiResponseContains(lowerQuery, caseSensitive: false)
        .sortByTimestampDesc()
        .limit(20)
        .findAll();
  }

  /// Get conversations within a specific time range (Jarvis Session Support)
  Future<List<ConversationEntity>> getConversationsInRange(DateTime start, DateTime end) async {
    return await isar.conversationEntitys
        .filter()
        .timestampBetween(start, end)
        .sortByTimestamp()
        .findAll();
  }

  /// Clear old conversations
  Future<void> clearOldConversations({int daysToKeep = 30}) async {
    final cutoffDate = DateTime.now().subtract(Duration(days: daysToKeep));
    
    await isar.writeTxn(() async {
      final oldConversations = await isar.conversationEntitys
          .filter()
          .timestampLessThan(cutoffDate)
          .findAll();
      
      final ids = oldConversations.map((c) => c.id).toList();
      await isar.conversationEntitys.deleteAll(ids);
      
      debugPrint("Cleared ${ids.length} old conversations");
    });
  }

  /// Reset session (for new app launch)
  void resetSession() {
    _currentSessionId = null;
  }
}
