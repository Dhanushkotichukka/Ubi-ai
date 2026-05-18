import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import '../../features/memory/data/models/memory_entity.dart';
import './embedding_service.dart';

/// Service for managing memories in Supabase with vector search
class SupabaseMemoryService {
  final supabase = Supabase.instance.client;
  final embeddingService = EmbeddingService();
  
  /// Get or create user ID based on device
  /// For now uses a fixed ID, can be improved with device_info_plus
  Future<String> _getUserId() async {
    // TODO: Use actual device ID or user authentication
    // using a valid UUID to prevent Postgres errors
    return '00000000-0000-0000-0000-000000000001';
  }
  
  /// Store a memory in Supabase with vector embedding
  Future<void> storeMemory(MemoryEntity memory) async {
    try {
      final userId = await _getUserId();
      
      debugPrint('📝 Storing memory: "${memory.content}" (secure: ${memory.isSecure})');
      
      // Get embedding for the memory content
      List<double>? embedding;
      try {
        embedding = await embeddingService.getEmbedding(memory.content);
        debugPrint('🧠 Embedding obtained: ${embedding.length} dims');
      } catch (e) {
        debugPrint('⚠️ Embedding failed, storing without vector: $e');
        embedding = null;
      }
      
      final insertData = {
        'user_id': userId,
        'content': memory.content,
        'type': memory.type,
        'created_at': memory.timestamp.toIso8601String(),
        'is_secure': memory.isSecure,
        'metadata': memory.metadata,
      };
      
      if (embedding != null) {
        insertData['embedding'] = embedding;
      }
      
      await supabase.from('memories').insert(insertData);
      debugPrint('✅ Memory saved to Supabase: "${memory.content}"');
    } catch (e, stackTrace) {
      debugPrint('❌ CRITICAL: Error storing memory to Supabase: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }
  
  /// Search memories using semantic similarity (vector search)
  Future<List<MemoryEntity>> searchMemories(String query) async {
    try {
      final userId = await _getUserId();
      
      debugPrint('🔍 Searching memories for: "$query"');
      
      // Get embedding for the search query
      List<double> queryEmbedding;
      try {
        queryEmbedding = await embeddingService.getEmbedding(query);
      } catch (e) {
        debugPrint('⚠️ Embedding failed during search, doing text search: $e');
        return _textSearchMemories(query);
      }
      
      // Semantic search using vector similarity
      final response = await supabase.rpc('match_memories', params: {
        'query_embedding': queryEmbedding,
        'match_threshold': 0.5,
        'match_count': 5,
      });
      
      final memories = (response as List).map((item) => MemoryEntity()
        ..content = item['content']
        ..type = item['type']
        ..timestamp = DateTime.parse(item['created_at'])
        ..isSecure = item['is_secure'] ?? false
        ..metadata = item['metadata']
        ..remoteId = item['id']?.toString()
      ).toList();
      
      debugPrint('✅ Found ${memories.length} matching memories');
      return memories;
    } catch (e) {
      debugPrint('❌ Vector search failed, falling back to text search: $e');
      return _textSearchMemories(query);
    }
  }

  /// Fallback: text-based search when vector search unavailable
  Future<List<MemoryEntity>> _textSearchMemories(String query) async {
    try {
      final response = await supabase
          .from('memories')
          .select()
          .ilike('content', '%$query%')
          .order('created_at', ascending: false)
          .limit(5);
      
      return (response as List).map((item) => MemoryEntity()
        ..content = item['content']
        ..type = item['type']
        ..timestamp = DateTime.parse(item['created_at'])
        ..isSecure = item['is_secure'] ?? false
        ..metadata = item['metadata']
        ..remoteId = item['id']?.toString()
      ).toList();
    } catch (e) {
      debugPrint('❌ Text search also failed: $e');
      return [];
    }
  }
  
  /// Get all memories for the user, sorted by timestamp
  Future<List<MemoryEntity>> getAllMemories() async {
    try {
      final userId = await _getUserId();
      
      debugPrint('📚 Fetching all memories from Supabase');
      
      final response = await supabase
          .from('memories')
          .select()
          .order('created_at', ascending: false); // Fixed column name
      
      final memories = (response as List).map((item) => MemoryEntity()
        ..content = item['content']
        ..type = item['type']
        ..timestamp = DateTime.parse(item['created_at'])
        ..isSecure = item['is_secure'] ?? false
        ..metadata = item['metadata']
        ..remoteId = item['id']
      ).toList();
      
      debugPrint('✅ Fetched ${memories.length} memories from Supabase');
      return memories;
    } catch (e) {
       // If table not found, return empty list instead of crashing
      debugPrint('❌ Error getting all memories: $e');
      return [];
    }
  }
  
  /// Delete a memory by ID
  Future<void> deleteMemory(String memoryId) async {
    try {
      await supabase.from('memories').delete().eq('id', memoryId);
      debugPrint('✅ Deleted memory: $memoryId');
    } catch (e) {
      debugPrint('❌ Error deleting memory: $e');
      rethrow;
    }
  }
}
