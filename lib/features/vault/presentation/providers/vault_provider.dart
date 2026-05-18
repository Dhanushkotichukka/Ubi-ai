import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../domain/repositories/vault_repository.dart';
import '../../data/repositories/vault_repository_impl.dart';
import '../../data/datasources/vault_remote_data_source.dart';

part 'vault_provider.g.dart';

@riverpod
VaultRemoteDataSource vaultRemoteDataSource(VaultRemoteDataSourceRef ref) {
  return VaultRemoteDataSourceImpl(const FlutterSecureStorage());
}

@riverpod
VaultRepository vaultRepository(VaultRepositoryRef ref) {
  return VaultRepositoryImpl(ref.watch(vaultRemoteDataSourceProvider));
}

@riverpod
class VaultNotifier extends _$VaultNotifier {
  @override
  FutureOr<Map<String, String>> build() async {
    return _fetchAllSecrets();
  }

  Future<Map<String, String>> _fetchAllSecrets() async {
    final repo = ref.read(vaultRepositoryProvider);
    final result = await repo.getAllSecrets();
    return result.fold(
      (failure) => throw failure, 
      (secrets) => secrets,
    );
  }

  Future<void> saveSecret(String key, String value) async {
    state = const AsyncValue.loading();
    final repo = ref.read(vaultRepositoryProvider);
    final result = await repo.saveSecret(key, value);
    
    await result.fold(
      (failure) async => state = AsyncValue.error(failure, StackTrace.current),
      (success) async => ref.invalidateSelf(), // Refresh list
    );
  }

  Future<void> deleteSecret(String key) async {
    state = const AsyncValue.loading();
    final repo = ref.read(vaultRepositoryProvider);
    final result = await repo.deleteSecret(key);
    
    await result.fold(
      (failure) async => state = AsyncValue.error(failure, StackTrace.current),
      (success) async => ref.invalidateSelf(),
    );
  }
}
