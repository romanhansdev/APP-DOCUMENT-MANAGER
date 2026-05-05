class SyncConflict {
  const SyncConflict({
    required this.id,
    required this.entityName,
    required this.entityId,
    required this.serverVersion,
    required this.clientVersion,
    required this.serverPayload,
    required this.clientPayload,
    required this.strategy,
  });

  final String id;
  final String entityName;
  final String entityId;
  final int serverVersion;
  final int clientVersion;
  final Map<String, dynamic> serverPayload;
  final Map<String, dynamic> clientPayload;
  final SyncConflictStrategy strategy;
}

enum SyncConflictStrategy {
  serverWins,
  clientWins,
  manualReview,
}
