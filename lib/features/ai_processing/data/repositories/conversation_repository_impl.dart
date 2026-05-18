import 'package:fpdart/fpdart.dart';
import 'package:flutter/foundation.dart'; // Added for debugPrint
import '../../../../core/errors/failure.dart';
import '../../domain/repositories/conversation_repository.dart';
import '../datasources/conversation_local_data_source.dart';
import '../datasources/conversation_remote_data_source.dart';
import '../models/conversation_entity.dart';

class ConversationRepositoryImpl implements ConversationRepository {
  final ConversationLocalDataSource localDataSource;
  final ConversationRemoteDataSource? remoteDataSource; // Optional for now

  ConversationRepositoryImpl(this.localDataSource, {this.remoteDataSource});

  @override
  Future<Either<Failure, void>> storeConversation(ConversationEntity conversation) async {
    try {
      // Store locally (primary source of truth for UI)
      await localDataSource.storeConversation(conversation);
      
      // Store remotely (background sync)
      if (remoteDataSource != null) {
        // Fire and forget to not block UI
        remoteDataSource!.storeConversation(conversation);
      }
      
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, List<ConversationEntity>>> getRecentConversations({int limit = 10}) async {
    try {
      // 1. Try Local First
      var localResult = await localDataSource.getRecentConversations(limit: limit);
      
      // 2. If Local is empty and we have a remote source, try fetching from Remote (Restore)
      if (localResult.isEmpty && remoteDataSource != null) {
        try {
           final remoteResult = await remoteDataSource!.getRecentConversations(limit: limit);
           if (remoteResult.isNotEmpty) {
             // Cache them locally so next time it's fast
             for (var conv in remoteResult) {
               await localDataSource.storeConversation(conv);
             }
             localResult = remoteResult;
           }
        } catch (e) {
           debugPrint("Warning: Failed to fetch remote conversations: $e");
           // Continue with empty local result
        }
      }
      
      return Right(localResult);
    } catch (e) {
      return Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, List<ConversationEntity>>> getSessionConversations(String sessionId) async {
    try {
      final result = await localDataSource.getSessionConversations(sessionId);
      return Right(result);
    } catch (e) {
      return Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, List<ConversationEntity>>> getConversationsInRange(DateTime start, DateTime end) async {
    try {
      final result = await localDataSource.getConversationsInRange(start, end);
      return Right(result);
    } catch (e) {
      return Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, List<ConversationEntity>>> searchConversations(String query) async {
    try {
      final result = await localDataSource.searchConversations(query);
      return Right(result);
    } catch (e) {
      return Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, void>> clearOldConversations({int daysToKeep = 30}) async {
    try {
      await localDataSource.clearOldConversations(daysToKeep: daysToKeep);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, String>> getCurrentSessionId() async {
    try {
      final sessionId = await localDataSource.getCurrentSessionId();
      return Right(sessionId);
    } catch (e) {
      return Left(CacheFailure());
    }
  }
}
