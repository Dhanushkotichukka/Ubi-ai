// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vault_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$vaultRemoteDataSourceHash() =>
    r'4b2a196e12ba4fb14145ab2dd9edebb910e424bc';

/// See also [vaultRemoteDataSource].
@ProviderFor(vaultRemoteDataSource)
final vaultRemoteDataSourceProvider =
    AutoDisposeProvider<VaultRemoteDataSource>.internal(
  vaultRemoteDataSource,
  name: r'vaultRemoteDataSourceProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$vaultRemoteDataSourceHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef VaultRemoteDataSourceRef
    = AutoDisposeProviderRef<VaultRemoteDataSource>;
String _$vaultRepositoryHash() => r'0d7e1af7eef9aea7758f996f76f4bb5b5d6896d5';

/// See also [vaultRepository].
@ProviderFor(vaultRepository)
final vaultRepositoryProvider = AutoDisposeProvider<VaultRepository>.internal(
  vaultRepository,
  name: r'vaultRepositoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$vaultRepositoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef VaultRepositoryRef = AutoDisposeProviderRef<VaultRepository>;
String _$vaultNotifierHash() => r'b5bd6cf5c5955ed6fc791188d9f33539480bbe57';

/// See also [VaultNotifier].
@ProviderFor(VaultNotifier)
final vaultNotifierProvider = AutoDisposeAsyncNotifierProvider<VaultNotifier,
    Map<String, String>>.internal(
  VaultNotifier.new,
  name: r'vaultNotifierProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$vaultNotifierHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$VaultNotifier = AutoDisposeAsyncNotifier<Map<String, String>>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member
