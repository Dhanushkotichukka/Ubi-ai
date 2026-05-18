import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import '../../data/models/conversation_entity.dart';

abstract class ConversationRepository {
  /// Store a conversation interaction
  Future<Either<Failure, void>> storeConversation(ConversationEntity conversation);
  
  /// Retrieve recent conversations (last N messages)
  Future<Either<Failure, List<ConversationEntity>>> getRecentConversations({int limit = 10});
  
  /// Retrieve conversations from current session
  Future<Either<Failure, List<ConversationEntity>>> getSessionConversations(String sessionId);
  
  /// Search conversations by content
  Future<Either<Failure, List<ConversationEntity>>> searchConversations(String query);
  
  /// Retrieve conversations within a specific time range
  Future<Either<Failure, List<ConversationEntity>>> getConversationsInRange(DateTime start, DateTime end);
  
  /// Clear old conversations (older than X days)
  Future<Either<Failure, void>> clearOldConversations({int daysToKeep = 30});
  
  /// Get current session ID
  Future<Either<Failure, String>> getCurrentSessionId();
}
