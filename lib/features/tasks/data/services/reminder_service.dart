import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/reminder_model.dart';
import 'package:uuid/uuid.dart';

class ReminderService {
  final supabase = Supabase.instance.client;
  final _uuid = const Uuid();

  /// Get or create user ID
  Future<String> _getUserId() async {
    return '00000000-0000-0000-0000-000000000001';
  }

  /// Schedule a reminder
  Future<void> scheduleReminder({
    required String taskId,
    required DateTime reminderTime,
    required String reminderText,
  }) async {
    try {
      final userId = await _getUserId();
      final reminderId = _uuid.v4();

      debugPrint('⏰ Scheduling reminder for task $taskId at $reminderTime');

      await supabase.from('reminders').insert({
        'id': reminderId,
        'task_id': taskId,
        'user_id': userId,
        'reminder_text': reminderText,
        'scheduled_time': reminderTime.toIso8601String(),
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      });
      
      // Also update the task's reminder info
      await supabase.from('tasks').update({
        'reminder_time': reminderTime.toIso8601String(),
      }).eq('id', taskId);
      
    } catch (e) {
      debugPrint('❌ Error scheduling reminder: $e');
    }
  }

  /// Get pending reminders that are due
  Future<List<Reminder>> checkDueReminders() async {
    try {
      final userId = await _getUserId();
      final now = DateTime.now();

      // Find pending reminders where scheduled_time <= now
      final response = await supabase
          .from('reminders')
          .select()
          .eq('user_id', userId)
          .eq('status', 'pending')
          .lte('scheduled_time', now.toIso8601String());

      return (response as List).map((json) => Reminder.fromJson(json)).toList();
    } catch (e) {
      debugPrint('❌ Error checking due reminders: $e');
      return [];
    }
  }

  /// Mark reminder as delivered
  Future<void> markDelivered(String reminderId) async {
    try {
      debugPrint('✅ Marking reminder $reminderId as delivered');
      await supabase.from('reminders').update({
        'status': 'delivered',
        'delivered_at': DateTime.now().toIso8601String(),
      }).eq('id', reminderId);
    } catch (e) {
      debugPrint('❌ Error marking reminder delivered: $e');
    }
  }
}
