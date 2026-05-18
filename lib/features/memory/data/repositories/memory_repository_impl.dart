import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import '../../domain/repositories/memory_repository.dart';
import '../datasources/memory_local_data_source.dart';
import '../models/memory_entity.dart';

class MemoryRepositoryImpl implements MemoryRepository {
  final MemoryLocalDataSource localDataSource;

  MemoryRepositoryImpl(this.localDataSource);

  @override
  Future<Either<Failure, void>> storeMemory(MemoryEntity memory) async {
    try {
      await localDataSource.storeMemory(memory);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, List<MemoryEntity>>> retrieveMemories({String? type}) async {
    try {
      final result = await localDataSource.retrieveMemories(type: type);
      return Right(result);
    } catch (e) {
      return Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, List<MemoryEntity>>> searchMemories(String query) async {
    try {
      final result = await localDataSource.searchMemories(query);
      return Right(result);
    } catch (e) {
      return Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, void>> deleteMemory(int id) async {
    try {
      await localDataSource.deleteMemory(id);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure());
    }
  }
}
