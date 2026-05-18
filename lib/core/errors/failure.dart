import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  const Failure();

  @override
  List<Object?> get props => [];
}

class ServerFailure extends Failure {
  final String message;
  const ServerFailure(this.message);

  @override
  List<Object?> get props => [message];
}

class CacheFailure extends Failure {
    const CacheFailure();
}

class AuthFailure extends Failure {
  final String message;
  const AuthFailure(this.message);

  @override
  List<Object?> get props => [message];
}

class VaultFailure extends Failure {
  final String message;
  const VaultFailure(this.message);

  @override
  List<Object?> get props => [message];
}
