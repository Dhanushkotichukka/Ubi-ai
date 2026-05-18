import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/material.dart';
import 'system_prompt_builder.dart';
import '../models/conversation_entity.dart';

part 'ai_service.g.dart';

@riverpod
AIService aIService(AIServiceRef ref) => AIService();

class AIService {
  final Dio _dio = Dio();
  
  /// Process query with full context awareness
  Future<String> processQuery(
    String query, {
    String currentScreen = 'Home',
    List<ConversationEntity>? conversationHistory,
    List<String>? relevantMemories,
  }) async {
    try {
      final apiKey = dotenv.env['AI_API_KEY'];
      final model = dotenv.env['AI_MODEL'] ?? 'llama-3.3-70b-versatile';
      
      if (apiKey == null || apiKey.isEmpty) {
        return "Error: AI API Key not configured.";
      }

      // Build comprehensive system prompt with context
      final systemPrompt = SystemPromptBuilder.buildPrompt(
        currentScreen: currentScreen,
        recentConversations: conversationHistory,
        relevantMemories: relevantMemories,
      );

      // Build messages array with conversation history
      final messages = <Map<String, String>>[];
      
      // Add system prompt
      messages.add({
        'role': 'system',
        'content': systemPrompt,
      });
      
      // Add conversation history (if provided)
      if (conversationHistory != null && conversationHistory.isNotEmpty) {
        for (var conv in conversationHistory.reversed.take(5)) {
          messages.add({'role': 'user', 'content': conv.userMessage});
          messages.add({'role': 'assistant', 'content': conv.aiResponse});
        }
      }
      
      // Add current query
      messages.add({
        'role': 'user',
        'content': query,
      });

      final requestData = {
        'model': model,
        'messages': messages,
        'temperature': 0.7,
        'max_tokens': 200,
      };
        
      debugPrint("Sending AI Request with ${messages.length} messages");
      debugPrint("Current query: $query");

      final response = await _dio.post(
        'https://api.groq.com/openai/v1/chat/completions',
        options: Options(
          headers: {
            'Authorization': 'Bearer $apiKey',
            'Content-Type': 'application/json',
          },
        ),
        data: requestData,
      );

      if (response.statusCode == 200) {
        final content = response.data['choices'][0]['message']['content'];
        return content.toString();
      } else {
        return "I encountered an error connecting to my brain. (Status: ${response.statusCode})";
      }
    } on DioException catch (e) {
      debugPrint("AI Service Error: ${e.message}");
      if (e.response != null) {
        debugPrint("Response Data: ${e.response?.data}");
        return "Brain connection error: ${e.response?.statusCode} - ${e.response?.statusMessage}";
      }
      return "I can't reach my brain. Check your internet.";
    } catch (e, stackTrace) {
      debugPrint("AI Service Error: $e");
      debugPrint("Stack Trace: $stackTrace");
      return "I'm having trouble thinking right now. ($e)";
    }
  }
}
