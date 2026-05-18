import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;

  AuthRepositoryImpl(this.remoteDataSource);

  @override
  Future<Either<Failure, bool>> authenticate() async {
    try {
      final result = await remoteDataSource.authenticate();
      return Right(result);
    } catch (e) {
      if (e is Failure) return Left(e);
      return Left(AuthFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> isBiometricAvailable() async {
    try {
      final result = await remoteDataSource.isBiometricAvailable();
      return Right(result);
    } catch (e) {
      if (e is Failure) return Left(e); // Cast failure properly
      return Left(AuthFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> disableBiometric() async {
    // TODO: implement disableBiometric
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> enableBiometric() async {
    // TODO: implement enableBiometric
    return const Right(null);
  }
}
