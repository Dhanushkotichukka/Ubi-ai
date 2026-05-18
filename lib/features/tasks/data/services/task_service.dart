import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/services/embedding_service.dart';
import '../models/task_model.dart';
import 'package:uuid/uuid.dart';

class TaskService {
  final supabase = Supabase.instance.client;
  final embeddingService = EmbeddingService();
  final _uuid = const Uuid();

  /// Get or create user ID based on device (simplified)
  Future<String> _getUserId() async {
    return '00000000-0000-0000-0000-000000000001';
  }

  /// Store a new task in Supabase
  Future<Task?> storeTask({
    required String title,
    String? description,
    DateTime? deadline,
    String priority = 'medium',
  }) async {
    try {
      final userId = await _getUserId();
      debugPrint('📝 Storing task: $title');

      // Generate embedding for semantic search
      final content = '$title ${description ?? ""}';
      final embedding = await embeddingService.getEmbedding(content);

      final taskId = _uuid.v4();
      final now = DateTime.now();

      final task = Task(
        id: taskId,
        userId: userId,
        title: title,
        description: description,
        deadline: deadline,
        priority: priority,
        status: 'pending',
        createdAt: now,
      );

      await supabase.from('tasks').insert({
        'id': taskId,
        'user_id': userId,
        'title': title,
        'description': description,
        'deadline': deadline?.toIso8601String(),
        'priority': priority,
        'status': 'pending',
        'created_at': now.toIso8601String(),
        'embedding': embedding,
      });

      debugPrint('✅ Task stored successfully: $taskId');
      return task;
    } catch (e) {
      debugPrint('❌ Error storing task: $e');
      return null;
    }
  }

  /// Get all pending tasks
  Future<List<Task>> getPendingTasks() async {
    try {
      final userId = await _getUserId();
      debugPrint('📚 Fetching pending tasks');

      final response = await supabase
          .from('tasks')
          .select()
          .eq('user_id', userId)
          .eq('status', 'pending')
          .order('deadline', ascending: true);

      return (response as List).map((json) => Task.fromJson(json)).toList();
    } catch (e) {
      debugPrint('❌ Error fetching pending tasks: $e');
      return [];
    }
  }

  /// Get tasks due today
  Future<List<Task>> getTasksDueToday() async {
    try {
      final userId = await _getUserId();
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

      debugPrint('📅 Fetching tasks due today');

      final response = await supabase
          .from('tasks')
          .select()
          .eq('user_id', userId)
          .eq('status', 'pending')
          .gte('deadline', startOfDay.toIso8601String())
          .lte('deadline', endOfDay.toIso8601String())
          .order('deadline', ascending: true);

      return (response as List).map((json) => Task.fromJson(json)).toList();
    } catch (e) {
      debugPrint('❌ Error fetching tasks due today: $e');
      return [];
    }
  }

  /// Mark task as completed
  Future<void> completeTask(String taskId) async {
    try {
      debugPrint('✅ Completing task: $taskId');
      await supabase.from('tasks').update({
        'status': 'completed',
        'completed_at': DateTime.now().toIso8601String(),
      }).eq('id', taskId);
    } catch (e) {
      debugPrint('❌ Error completing task: $e');
    }
  }

  /// Search tasks using semantic similarity
  Future<List<Task>> searchTasks(String query) async {
    try {
      final userId = await _getUserId();
      debugPrint('🔍 Searching tasks for: $query');

      // Get embedding for the search query
      final queryEmbedding = await embeddingService.getEmbedding(query);

      // Call RPC function for similarity search
      final response = await supabase.rpc('match_tasks', params: {
        'query_embedding': queryEmbedding,
        'match_user_id': userId,
        'match_threshold': 0.7,
        'match_count': 5,
      });

      return (response as List).map((item) => Task(
        id: item['id'],
        userId: userId, // Returned by RPC implicitly matched
        title: item['title'],
        description: item['description'],
        deadline: item['deadline'] != null ? DateTime.parse(item['deadline']) : null,
        priority: item['priority'],
        status: item['status'],
        createdAt: DateTime.now(), // Not returned by RPC usually for lightness, or we can add it
      )).toList();
    } catch (e) {
      debugPrint('❌ Error searching tasks: $e');
      // Fallback to simple text search if RPC fails or not setup
      try {
        final userId = await _getUserId();
        final response = await supabase
            .from('tasks')
            .select()
            .eq('user_id', userId)
            .ilike('title', '%$query%');
        return (response as List).map((json) => Task.fromJson(json)).toList();
      } catch (e2) {
         debugPrint('❌ Error fallback searching tasks: $e2');
         return [];
      }
    }
  }
}
