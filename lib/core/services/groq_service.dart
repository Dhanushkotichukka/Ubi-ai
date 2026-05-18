import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class GroqService {
  static const String _baseUrl = 'https://api.groq.com/openai/v1/chat/completions';
  
  // Default fallback if not in .env
  static const String _defaultModel = 'llama3-8b-8192'; 

  List<String> _getApiKeys() {
    final keysString = dotenv.env['GROQ_API_KEYS'];
    if (keysString != null && keysString.isNotEmpty) {
      return keysString.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    }
    
    // Fallback to single key
    final singleKey = dotenv.env['GROQ_API_KEY'] ?? dotenv.env['AI_API_KEY'];
    if (singleKey != null && singleKey.isNotEmpty) {
      return [singleKey];
    }
    
    return [];
  }

  Future<String> generateCompletion({
    required String prompt,
    String? systemPrompt,
  }) async {
    final apiKeys = _getApiKeys();
    if (apiKeys.isEmpty) {
      throw Exception('GROQ_API_KEYS (or GROQ_API_KEY) is not set in .env');
    }

    final model = dotenv.env['AI_MODEL'] ?? _defaultModel;
    final messages = [
      if (systemPrompt != null)
        {'role': 'system', 'content': systemPrompt},
      {'role': 'user', 'content': prompt},
    ];

    // Try keys sequentially
    for (int i = 0; i < apiKeys.length; i++) {
      final apiKey = apiKeys[i];
      final isLastKey = i == apiKeys.length - 1;
      
      try {
        final response = await http.post(
          Uri.parse(_baseUrl),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode({
            'model': model,
            'messages': messages,
            'temperature': 0.7,
            'max_tokens': 1024,
          }),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          return data['choices'][0]['message']['content'].toString().trim();
        } else if (response.statusCode == 429) {
           debugPrint("⚠️ Groq Rate Limit (429) on Key ${i + 1}/${apiKeys.length}");
           
           if (!isLastKey) {
             debugPrint("🔄 Switching to next API key...");
             continue; // Try next key
           } else {
             // All keys exhausted
             return "My brain is tired. I tried all my connections, but they are all busy. Please wait a moment.";
           }
        } else {
          // Other error (400, 401, 500) - Throw immediately, don't rotate on bad request
          throw Exception('Groq API Error: ${response.statusCode} - ${response.body}');
        }
      } catch (e) {
        if (isLastKey) {
           throw Exception('Failed to connect to Groq (All keys failed): $e');
        }
        // If network error, maybe try next key? 
        // For now, let's assume network error might be transient or key specific? 
        // Safer to just retry if we have keys.
        debugPrint("❌ Error on Key ${i + 1}: $e. Retrying with next key...");
      }
    }
    
    throw Exception('Unexpected error in GroqService (Loop finished without return)');
  }

  Stream<String> generateStream({
    required String prompt,
    String? systemPrompt,
  }) async* {
    final apiKeys = _getApiKeys();
    if (apiKeys.isEmpty) {
      throw Exception('GROQ_API_KEYS (or GROQ_API_KEY) is not set in .env');
    }

    final model = dotenv.env['AI_MODEL'] ?? _defaultModel;
    final messages = [
      if (systemPrompt != null)
        {'role': 'system', 'content': systemPrompt},
      {'role': 'user', 'content': prompt},
    ];

    for (int i = 0; i < apiKeys.length; i++) {
      final apiKey = apiKeys[i];
      final isLastKey = i == apiKeys.length - 1;
      
      try {
        final request = http.Request('POST', Uri.parse(_baseUrl));
        request.headers.addAll({
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        });
        request.body = jsonEncode({
          'model': model,
          'messages': messages,
          'temperature': 0.7,
          'max_tokens': 1024,
          'stream': true,
        });

        final response = await http.Client().send(request);
        
        if (response.statusCode == 200) {
          final stream = response.stream.transform(utf8.decoder).transform(const LineSplitter());
          await for (final line in stream) {
            if (line.startsWith('data: ')) {
              final data = line.substring(6);
              if (data.trim() == '[DONE]') break;
              try {
                final json = jsonDecode(data);
                final content = json['choices'][0]['delta']['content'];
                if (content != null) {
                  yield content.toString();
                }
              } catch (e) {
                 // ignore parsing errors on partial chunks
              }
            }
          }
          return; // Success, exit stream
        } else if (response.statusCode == 429) {
          if (!isLastKey) continue;
          throw Exception('Rate limited on all keys');
        } else {
          throw Exception('Groq API Error: ${response.statusCode}');
        }
      } catch (e) {
        if (isLastKey) throw Exception('Stream failed: $e');
      }
    }
  }
}
