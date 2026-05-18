import 'package:isar/isar.dart';
import '../models/memory_entity.dart';
import '../../../../core/errors/failure.dart';

abstract class MemoryLocalDataSource {
  Future<void> storeMemory(MemoryEntity memory);
  Future<List<MemoryEntity>> retrieveMemories({String? type});
  Future<List<MemoryEntity>> searchMemories(String query);
  Future<void> deleteMemory(int id);
}

class MemoryLocalDataSourceImpl implements MemoryLocalDataSource {
  final Isar isar;

  MemoryLocalDataSourceImpl(this.isar);

  @override
  Future<void> storeMemory(MemoryEntity memory) async {
    try {
      await isar.writeTxn(() async {
        await isar.memoryEntitys.put(memory);
      });
    } catch (e) {
      throw CacheFailure();
    }
  }

  @override
  Future<List<MemoryEntity>> retrieveMemories({String? type}) async {
    try {
      if (type != null) {
        return await isar.memoryEntitys.filter().typeEqualTo(type).sortByTimestampDesc().findAll();
      }
      return await isar.memoryEntitys.where().sortByTimestampDesc().findAll();
    } catch (e) {
      throw CacheFailure();
    }
  }

  @override
  Future<List<MemoryEntity>> searchMemories(String query) async {
    try {
      return await isar.memoryEntitys.filter().contentContains(query, caseSensitive: false).findAll();
    } catch (e) {
      throw CacheFailure();
    }
  }

   @override
  Future<void> deleteMemory(int id) async {
    try {
      await isar.writeTxn(() async {
        await isar.memoryEntitys.delete(id);
      });
    } catch (e) {
      throw CacheFailure();
    }
  }
}
