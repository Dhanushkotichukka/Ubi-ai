import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';

abstract class VaultRepository {
  Future<Either<Failure, void>> saveSecret(String key, String value);
  Future<Either<Failure, String?>> getSecret(String key);
  Future<Either<Failure, void>> deleteSecret(String key);
  Future<Either<Failure, Map<String, String>>> getAllSecrets();
}
