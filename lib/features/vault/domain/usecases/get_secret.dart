import 'package:fpdart/fpdart.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/vault_repository.dart';

class GetSecret implements UseCase<String?, GetSecretParams> {
  final VaultRepository repository;

  GetSecret(this.repository);

  @override
  Future<Either<Failure, String?>> call(GetSecretParams params) async {
    return await repository.getSecret(params.key);
  }
}

class GetSecretParams extends Equatable {
  final String key;
  const GetSecretParams({required this.key});

  @override
  List<Object> get props => [key];
}
