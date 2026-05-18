import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../ai_processing/data/models/conversation_entity.dart';
import '../../../ai_processing/presentation/providers/conversation_provider.dart';
import '../../../ai_processing/data/datasources/ai_service.dart';
import 'package:flutter/material.dart';

part 'chat_provider.g.dart';

@riverpod
class ChatNotifier extends _$ChatNotifier {
  @override
  FutureOr<List<ConversationEntity>> build() async {
    return _loadChatHistory();
  }

  Future<List<ConversationEntity>> _loadChatHistory() async {
    final conversationHistory = ref.watch(conversationHistoryProvider);
    return conversationHistory.when(
      data: (conversations) => conversations,
      loading: () => [],
      error: (_, __) => [],
    );
  }

  Future<void> sendMessage(String message) async {
    if (message.trim().isEmpty) return;

    // Get current conversation history
    final currentHistory = await ref.read(conversationHistoryProvider.future);

    // Get AI response
    final aiService = ref.read(aIServiceProvider);
    final response = await aiService.processQuery(
      message,
      currentScreen: 'Chat',
      conversationHistory: currentHistory.take(10).toList(),
    );

    // Store conversation
    await ref.read(conversationHistoryProvider.notifier).storeConversation(
      userMessage: message,
      aiResponse: response,
      detectedIntent: 'chat',
    );

    // Refresh chat history
    ref.invalidateSelf();
  }

  Future<void> clearChat() async {
    // TODO: Implement clear chat functionality
    debugPrint("Clear chat requested");
  }
}
