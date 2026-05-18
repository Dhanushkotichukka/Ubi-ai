import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:local_auth/local_auth.dart';
import '../../domain/usecases/authenticate_user.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/datasources/auth_remote_data_source.dart';

import '../../../../core/usecases/usecase.dart';
import '../../domain/repositories/auth_repository.dart';

part 'auth_provider.g.dart';

@riverpod
AuthRemoteDataSource authRemoteDataSource(AuthRemoteDataSourceRef ref) {
  return AuthRemoteDataSourceImpl(LocalAuthentication());
}

@riverpod
AuthRepository authRepository(AuthRepositoryRef ref) {
  return AuthRepositoryImpl(ref.watch(authRemoteDataSourceProvider));
}

@riverpod
AuthenticateUser authenticateUser(AuthenticateUserRef ref) {
  return AuthenticateUser(ref.watch(authRepositoryProvider));
}

@riverpod
class AuthNotifier extends _$AuthNotifier {
  @override
  FutureOr<bool> build() {
    return false; // Default: not authenticated
  }

  Future<void> authenticate() async {
    state = const AsyncValue.loading();
    final useCase = ref.read(authenticateUserProvider);
    final result = await useCase(const NoParams());
    
    result.fold(
      (failure) => state = AsyncValue.error(failure, StackTrace.current),
      (success) => state = AsyncValue.data(success),
    );
  }
}
