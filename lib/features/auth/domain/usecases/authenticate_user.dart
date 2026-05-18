import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/auth_repository.dart';

class AuthenticateUser implements UseCase<bool, NoParams> {
  final AuthRepository repository;

  AuthenticateUser(this.repository);

  @override
  Future<Either<Failure, bool>> call(NoParams params) async {
    return await repository.authenticate();
  }
}
