import 'package:isar/isar.dart';

part 'conversation_entity.g.dart';

@collection
class ConversationEntity {
  Id id = Isar.autoIncrement;
  
  @Index()
  late DateTime timestamp;
  
  late String userMessage;
  late String aiResponse;
  
  String? detectedIntent; // "store_memory", "open_vault", "general_chat"
  String? commandExecuted; // "[COMMAND:OPEN_VAULT]"
  
  @Index()
  late String sessionId; // Group conversations by app session

  @Index()
  String? module; // "voice" or "text"

  @Index(type: IndexType.value)
  String? remoteId; // Supabase UUID
  
  // Constructor
  ConversationEntity({
    this.id = Isar.autoIncrement,
    required this.timestamp,
    required this.userMessage,
    required this.aiResponse,
    this.detectedIntent,
    this.commandExecuted,
    required this.sessionId,
    this.module,
    this.remoteId,
  });
}
