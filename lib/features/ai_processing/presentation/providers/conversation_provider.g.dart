// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'conversation_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$conversationRepositoryHash() =>
    r'f4dfe9a5792c16fa363ac2ddef853fea1c627e02';

/// See also [conversationRepository].
@ProviderFor(conversationRepository)
final conversationRepositoryProvider =
    AutoDisposeFutureProvider<ConversationRepository>.internal(
  conversationRepository,
  name: r'conversationRepositoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$conversationRepositoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef ConversationRepositoryRef
    = AutoDisposeFutureProviderRef<ConversationRepository>;
String _$conversationHistoryHash() =>
    r'9a3567601f01a86666c87c3e89c4fa35ec5df043';

/// See also [ConversationHistory].
@ProviderFor(ConversationHistory)
final conversationHistoryProvider = AutoDisposeAsyncNotifierProvider<
    ConversationHistory, List<ConversationEntity>>.internal(
  ConversationHistory.new,
  name: r'conversationHistoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$conversationHistoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$ConversationHistory
    = AutoDisposeAsyncNotifier<List<ConversationEntity>>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member
