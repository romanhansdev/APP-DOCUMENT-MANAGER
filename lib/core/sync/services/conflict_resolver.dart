import '../models/sync_conflict.dart';

abstract class ConflictResolver {
  Future<Map<String, dynamic>> resolve(SyncConflict conflict);
}

class DefaultConflictResolver implements ConflictResolver {
  const DefaultConflictResolver();

  @override
  Future<Map<String, dynamic>> resolve(SyncConflict conflict) async {
    switch (conflict.strategy) {
      case SyncConflictStrategy.serverWins:
        return conflict.serverPayload;
      case SyncConflictStrategy.clientWins:
        return conflict.clientPayload;
      case SyncConflictStrategy.manualReview:
        return {
          'requiresManualReview': true,
          'serverPayload': conflict.serverPayload,
          'clientPayload': conflict.clientPayload,
        };
    }
  }
}
