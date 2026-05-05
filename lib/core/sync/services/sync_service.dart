import '../../network/api_client.dart';
import '../models/sync_conflict.dart';
import '../models/sync_operation.dart';
import 'conflict_resolver.dart';

abstract class SyncQueueStore {
  Future<List<SyncOperation>> takePending({int limit = 100});

  Future<void> markAsSynced(List<String> queueIds);

  Future<void> saveConflicts(List<SyncConflict> conflicts);

  Future<String?> readCursor(String scope);

  Future<void> writeCursor(String scope, String cursor);
}

class SyncService {
  SyncService({
    required this.apiClient,
    required this.queueStore,
    required this.conflictResolver,
  });

  final ApiClient apiClient;
  final SyncQueueStore queueStore;
  final ConflictResolver conflictResolver;

  Future<void> pushPendingChanges({
    required String tenantId,
    required String deviceId,
    required String userId,
    int limit = 100,
  }) async {
    final pending = await queueStore.takePending(limit: limit);
    if (pending.isEmpty) {
      return;
    }

    final response = await apiClient.post(
      '/sync/push',
      body: {
        'tenantId': tenantId,
        'deviceId': deviceId,
        'userId': userId,
        'changes': pending.map((item) => item.toJson()).toList(),
      },
    );

    final accepted = (response['accepted'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    final queueIds = accepted
        .map((item) => item['entityId'] as String?)
        .whereType<String>()
        .toList();

    if (queueIds.isNotEmpty) {
      await queueStore.markAsSynced(queueIds);
    }

    final conflicts = _parseConflicts(response['conflicts']);
    if (conflicts.isNotEmpty) {
      await queueStore.saveConflicts(conflicts);
    }
  }

  Future<List<Map<String, dynamic>>> pullChanges({
    required String tenantId,
    required String deviceId,
    String scope = 'all',
  }) async {
    final cursor = await queueStore.readCursor(scope) ?? '0';
    final response = await apiClient.get(
      '/sync/pull',
      queryParameters: {
        'tenantId': tenantId,
        'deviceId': deviceId,
        'cursor': cursor,
      },
    );

    final nextCursor = response['nextCursor'] as String?;
    if (nextCursor != null) {
      await queueStore.writeCursor(scope, nextCursor);
    }

    return (response['changes'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
  }

  List<SyncConflict> _parseConflicts(Object? rawConflicts) {
    if (rawConflicts is! List<dynamic>) {
      return const [];
    }

    return rawConflicts
        .whereType<Map<String, dynamic>>()
        .map(
          (item) => SyncConflict(
            id: item['id'] as String? ?? '',
            entityName: item['entityName'] as String? ?? '',
            entityId: item['entityId'] as String? ?? '',
            serverVersion: item['serverVersion'] as int? ?? 0,
            clientVersion: item['clientVersion'] as int? ?? 0,
            serverPayload:
                (item['serverPayload'] as Map<String, dynamic>?) ?? const {},
            clientPayload:
                (item['clientPayload'] as Map<String, dynamic>?) ?? const {},
            strategy: _parseStrategy(item['strategy'] as String?),
          ),
        )
        .toList();
  }

  SyncConflictStrategy _parseStrategy(String? value) {
    switch (value) {
      case 'server_wins':
        return SyncConflictStrategy.serverWins;
      case 'client_wins':
        return SyncConflictStrategy.clientWins;
      default:
        return SyncConflictStrategy.manualReview;
    }
  }
}
