import '../core/sync/models/sync_conflict.dart';
import '../core/sync/models/sync_operation.dart';
import '../core/sync/services/sync_service.dart';

abstract class LocalDatabase implements SyncQueueStore {
  Future<void> upsertEntity({
    required String tableName,
    required String entityId,
    required Map<String, dynamic> data,
  });

  Future<Map<String, dynamic>?> findEntity({
    required String tableName,
    required String entityId,
  });
}

class InMemoryLocalDatabase implements LocalDatabase {
  final Map<String, Map<String, Map<String, dynamic>>> _tables = {};
  final List<SyncOperation> _queue = [];
  final Map<String, String> _cursors = {};
  final List<SyncConflict> _conflicts = [];

  @override
  Future<Map<String, dynamic>?> findEntity({
    required String tableName,
    required String entityId,
  }) async {
    return _tables[tableName]?[entityId];
  }

  @override
  Future<void> upsertEntity({
    required String tableName,
    required String entityId,
    required Map<String, dynamic> data,
  }) async {
    _tables.putIfAbsent(tableName, () => {});
    _tables[tableName]![entityId] = data;
  }

  @override
  Future<void> markAsSynced(List<String> queueIds) async {
    _queue.removeWhere((item) => queueIds.contains(item.entityId));
  }

  @override
  Future<String?> readCursor(String scope) async {
    return _cursors[scope];
  }

  @override
  Future<void> saveConflicts(List<SyncConflict> conflicts) async {
    _conflicts.addAll(conflicts);
  }

  @override
  Future<List<SyncOperation>> takePending({int limit = 100}) async {
    return _queue.take(limit).toList();
  }

  @override
  Future<void> writeCursor(String scope, String cursor) async {
    _cursors[scope] = cursor;
  }
}
