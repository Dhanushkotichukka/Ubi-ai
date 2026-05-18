import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import '../../data/models/memory_entity.dart';

abstract class MemoryRepository {
  Future<Either<Failure, void>> storeMemory(MemoryEntity memory);
  Future<Either<Failure, List<MemoryEntity>>> retrieveMemories({String? type});
  Future<Either<Failure, List<MemoryEntity>>> searchMemories(String query);
  Future<Either<Failure, void>> deleteMemory(int id);
}
