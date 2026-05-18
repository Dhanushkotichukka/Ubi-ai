import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../features/assistant/presentation/providers/assistant_provider.dart';
import '../../../../features/voice/data/datasources/voice_service.dart';
import '../../data/services/task_service.dart';
import '../../data/services/reminder_service.dart';
import '../../data/services/reminder_checker.dart';

// Service providers
final taskServiceProvider = Provider<TaskService>((ref) {
  return TaskService();
});

final reminderServiceProvider = Provider<ReminderService>((ref) {
  return ReminderService();
});

// Reminder checker provider
final reminderCheckerProvider = Provider<ReminderChecker>((ref) {
  final reminderService = ref.watch(reminderServiceProvider);
  final voiceService = ref.watch(voiceDataSourceProvider);
  
  final checker = ReminderChecker(reminderService, voiceService);
  
  // Start checking automatically when this provider is first read/alive
  // Note: ideally we should manage lifecycle better, but for now this ensures it runs
  checker.startChecking();
  
  ref.onDispose(() {
    checker.stopChecking();
  });
  
  return checker;
});
