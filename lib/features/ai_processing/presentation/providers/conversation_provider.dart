import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../../core/data/database/isar_provider.dart';
import '../../../memory/presentation/providers/memory_provider.dart';
import '../../data/datasources/conversation_local_data_source.dart';
import '../../data/repositories/conversation_repository_impl.dart';
import '../../domain/repositories/conversation_repository.dart';
import '../../data/models/conversation_entity.dart';

import '../../data/datasources/conversation_remote_data_source.dart';

part 'conversation_provider.g.dart';

@riverpod
Future<ConversationRepository> conversationRepository(ConversationRepositoryRef ref) async {
  final isar = await ref.watch(isarDatabaseProvider.future);
  final localDataSource = ConversationLocalDataSource(isar);
  final remoteDataSource = ConversationRemoteDataSource();
  return ConversationRepositoryImpl(localDataSource, remoteDataSource: remoteDataSource);
}

@riverpod
class ConversationHistory extends _$ConversationHistory {
  @override
  FutureOr<List<ConversationEntity>> build() async {
    return _fetchRecentConversations();
  }

  Future<List<ConversationEntity>> _fetchRecentConversations() async {
    final repo = await ref.watch(conversationRepositoryProvider.future);
    final result = await repo.getRecentConversations(limit: 20); // Increased limit
    return result.fold(
      (failure) => [],
      (conversations) {
        // Enforce sorting: Newest First (Timestamp DESC)
        // This works with ListView(reverse: true)
        conversations.sort((a, b) => b.timestamp.compareTo(a.timestamp));
        return conversations;
      },
    );
  }

  Future<void> storeConversation({
    required String userMessage,
    required String aiResponse,
    String? detectedIntent,
    String? commandExecuted,
  }) async {
    final repo = await ref.read(conversationRepositoryProvider.future);
    final sessionIdResult = await repo.getCurrentSessionId();
    
    final sessionId = sessionIdResult.fold(
      (failure) => (DateTime.now().millisecondsSinceEpoch ~/ 1000).toString(),
      (id) => id,
    );

    final conversation = ConversationEntity(
      timestamp: DateTime.now(),
      userMessage: userMessage,
      aiResponse: aiResponse,
      detectedIntent: detectedIntent,
      commandExecuted: commandExecuted,
      sessionId: sessionId,
    );

    await repo.storeConversation(conversation);
    ref.invalidateSelf(); // Refresh the conversation list
  }

  Future<List<ConversationEntity>> searchConversations(String query) async {
    final repo = await ref.read(conversationRepositoryProvider.future);
    final result = await repo.searchConversations(query);
    return result.fold(
      (failure) => [],
      (conversations) => conversations,
    );
  }
}
