import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';

abstract class AuthRepository {
  Future<Either<Failure, bool>> authenticate();
  Future<Either<Failure, bool>> isBiometricAvailable();
  Future<Either<Failure, void>> enableBiometric();
  Future<Either<Failure, void>> disableBiometric();
}
