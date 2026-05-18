import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../../features/voice/data/datasources/voice_service.dart';
import 'reminder_service.dart';

class ReminderChecker {
  final ReminderService _reminderService;
  final VoiceService _voiceService;
  Timer? _timer;

  ReminderChecker(this._reminderService, this._voiceService);

  /// Start checking for reminders periodically
  void startChecking() {
    debugPrint('⏰ Background reminder checker disabled (using local notifications)');
    // _timer = Timer.periodic(const Duration(minutes: 1), (_) => _checkReminders());
    // _checkReminders();
  }

  /// Stop checking
  void stopChecking() {
    _timer?.cancel();
    debugPrint('⏰ Stopped background reminder checker');
  }

  Future<void> _checkReminders() async {
    try {
      final dueReminders = await _reminderService.checkDueReminders();
      
      if (dueReminders.isNotEmpty) {
        debugPrint('⏰ Found ${dueReminders.length} due reminders');
        
        for (final reminder in dueReminders) {
          debugPrint('🗣️ Speaking reminder: ${reminder.reminderText}');
          
          // Speak the reminder
          await _voiceService.speak("Reminder: ${reminder.reminderText}");
          
          // Mark as delivered
          await _reminderService.markDelivered(reminder.id);
          
          // Small delay between reminders if multiple
          if (dueReminders.length > 1) {
            await Future.delayed(const Duration(seconds: 3));
          }
        }
      }
    } catch (e) {
      debugPrint('❌ Error in reminder checker: $e');
    }
  }
}
