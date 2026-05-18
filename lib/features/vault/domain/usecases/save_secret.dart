import 'package:fpdart/fpdart.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/vault_repository.dart';

class SaveSecret implements UseCase<void, SaveSecretParams> {
  final VaultRepository repository;

  SaveSecret(this.repository);

  @override
  Future<Either<Failure, void>> call(SaveSecretParams params) async {
    return await repository.saveSecret(params.key, params.value);
  }
}

class SaveSecretParams extends Equatable {
  final String key;
  final String value;
  const SaveSecretParams({required this.key, required this.value});

  @override
  List<Object> get props => [key, value];
}
