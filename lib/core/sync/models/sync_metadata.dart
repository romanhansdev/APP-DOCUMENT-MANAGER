class SyncMetadata {
  const SyncMetadata({
    required this.id,
    required this.tenantId,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.lastModifiedBy,
    this.lastModifiedDeviceId,
    this.clientUpdatedAt,
    this.serverUpdatedAt,
  });

  final String id;
  final String tenantId;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String? lastModifiedBy;
  final String? lastModifiedDeviceId;
  final DateTime? clientUpdatedAt;
  final DateTime? serverUpdatedAt;
}
