enum SyncOperationType {
  create,
  update,
  delete,
}

class SyncOperation {
  const SyncOperation({
    required this.queueId,
    required this.entityName,
    required this.entityId,
    required this.tenantId,
    required this.operation,
    required this.version,
    required this.payload,
    required this.createdAt,
    required this.deviceId,
  });

  final String queueId;
  final String entityName;
  final String entityId;
  final String tenantId;
  final SyncOperationType operation;
  final int version;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final String deviceId;

  Map<String, dynamic> toJson() {
    return {
      'queueId': queueId,
      'entityName': entityName,
      'entityId': entityId,
      'tenantId': tenantId,
      'operation': operation.name,
      'version': version,
      'payload': payload,
      'createdAt': createdAt.toIso8601String(),
      'deviceId': deviceId,
    };
  }
}
