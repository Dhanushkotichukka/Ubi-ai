import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../../features/ai_processing/data/models/conversation_entity.dart';
import '../../../../features/memory/data/models/memory_entity.dart';

part 'isar_provider.g.dart';

@Riverpod(keepAlive: true)
Future<Isar> isarDatabase(IsarDatabaseRef ref) async {
  final dir = await getApplicationDocumentsDirectory();
  
  if (Isar.instanceNames.isEmpty) {
    return await Isar.open(
      [ConversationEntitySchema, MemoryEntitySchema],
      directory: dir.path,
    );
  }
  
  return Isar.getInstance()!;
}
