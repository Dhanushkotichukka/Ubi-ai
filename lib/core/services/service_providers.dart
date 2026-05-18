import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'groq_service.dart';
import 'intent_router.dart';
import 'action_executor.dart';
import 'notification_service.dart';
import '../../features/ai_processing/presentation/providers/conversation_provider.dart';
import 'supabase_memory_service.dart';

final groqServiceProvider = Provider<GroqService>((ref) {
  return GroqService();
});

final intentRouterProvider = Provider<IntentRouter>((ref) {
  final groqService = ref.read(groqServiceProvider);
  return IntentRouter(groqService);
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final supabaseMemoryServiceProvider = Provider<SupabaseMemoryService>((ref) {
  return SupabaseMemoryService();
});

final actionExecutorProvider = Provider<ActionExecutor>((ref) {
  final memoryService = ref.read(supabaseMemoryServiceProvider);
  final notificationService = ref.read(notificationServiceProvider);
  final groqService = ref.read(groqServiceProvider);
  // We need to read the repository to fetch context
  final conversationRepo = ref.read(conversationRepositoryProvider).asData?.value; 
  // Handling AsyncValue might be tricky here synchronously. 
  // Better to pass the container or ref to fetching inside execute?
  // Actually, let's just use ref inside ActionExecutor.
  return ActionExecutor(
    memoryService: memoryService,
    notificationService: notificationService,
    groqService: groqService,
    ref: ref,
  );
});
