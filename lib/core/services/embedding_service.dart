import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/foundation.dart';

/// Service for generating text embeddings using Google Gemini API
/// Model: text-embedding-004 (max 768 dimensions)
class EmbeddingService {
  static const String _baseUrl = 'https://generativelanguage.googleapis.com/v1beta/models/text-embedding-004:embedContent';
  // Gemini text-embedding-004 supports max 768 dimensions
  static const int _dimensions = 768;
  
  /// Generate embedding vector for given text
  Future<List<double>> getEmbedding(String text) async {
    try {
      final apiKey = dotenv.env['GEMINI_API_KEY'];
      
      if (apiKey == null || apiKey.isEmpty) {
        debugPrint('⚠️  GEMINI_API_KEY not configured, returning zero vector');
        return List.filled(_dimensions, 0.0);
      }
      
      final url = Uri.parse('$_baseUrl?key=$apiKey');
      
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "model": "models/text-embedding-004",
          "content": {
            "parts": [{"text": text}]
          },
          // Do NOT specify outputDimensionality - use model default (768)
        }),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final values = data['embedding']['values'];
        final embedding = List<double>.from(values);
        debugPrint('✅ Embedding generated: ${embedding.length} dims for "${text.substring(0, text.length.clamp(0, 40))}..."');
        return embedding;
      } else {
        debugPrint('❌ Gemini Embed API error: ${response.statusCode} - ${response.body}');
        return List.filled(_dimensions, 0.0); // Graceful fallback
      }
    } catch (e) {
      debugPrint('❌ Error getting embedding: $e');
      return List.filled(_dimensions, 0.0);
    }
  }
  
  /// Batch generate embeddings
  Future<List<List<double>>> getBatchEmbeddings(List<String> texts) async {
    final embeddings = <List<double>>[];
    for (final text in texts) {
      final embedding = await getEmbedding(text);
      embeddings.add(embedding);
    }
    return embeddings;
  }
}
