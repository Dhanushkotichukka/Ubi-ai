import 'package:isar/isar.dart';

part 'memory_entity.g.dart';

@collection
class MemoryEntity {
  Id id = Isar.autoIncrement;

  @Index(type: IndexType.value)
  late String type; // chat, idea, reminder, knowledge, system

  @Index(type: IndexType.value, caseSensitive: false)
  late String content;

  late DateTime timestamp;

  String? metadata; // JSON string or simple text

  late bool isSecure;
  
  @Index(type: IndexType.value)
  String? remoteId; // Supabase UUID

  String? manualEntryId; // To identify manual entries
  
  String? editHistory; // JSON string tracking modifications

  MemoryEntity copyWith({
    String? content,
    String? type,
    bool? isSecure,
    DateTime? timestamp,
    String? metadata,
    String? remoteId,
    String? manualEntryId,
    String? editHistory,
  }) {
    return MemoryEntity()
      ..id = id
      ..content = content ?? this.content
      ..type = type ?? this.type
      ..isSecure = isSecure ?? this.isSecure
      ..timestamp = timestamp ?? this.timestamp
      ..metadata = metadata ?? this.metadata
      ..remoteId = remoteId ?? this.remoteId
      ..manualEntryId = manualEntryId ?? this.manualEntryId
      ..editHistory = editHistory ?? this.editHistory;
  }
}
