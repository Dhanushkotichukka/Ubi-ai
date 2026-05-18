import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import '../../domain/repositories/vault_repository.dart';
import '../datasources/vault_remote_data_source.dart';

class VaultRepositoryImpl implements VaultRepository {
  final VaultRemoteDataSource remoteDataSource;

  VaultRepositoryImpl(this.remoteDataSource);

  @override
  Future<Either<Failure, void>> saveSecret(String key, String value) async {
    try {
      await remoteDataSource.saveSecret(key, value);
      return const Right(null);
    } catch (e) {
      if (e is Failure) return Left(e);
      return Left(VaultFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String?>> getSecret(String key) async {
    try {
      final result = await remoteDataSource.getSecret(key);
      return Right(result);
    } catch (e) {
       if (e is Failure) return Left(e);
      return Left(VaultFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteSecret(String key) async {
    try {
      await remoteDataSource.deleteSecret(key);
      return const Right(null);
    } catch (e) {
       if (e is Failure) return Left(e);
      return Left(VaultFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Map<String, String>>> getAllSecrets() async {
    try {
      final result = await remoteDataSource.getAllSecrets();
      return Right(result);
    } catch (e) {
       if (e is Failure) return Left(e);
      return Left(VaultFailure(e.toString()));
    }
  }
}
