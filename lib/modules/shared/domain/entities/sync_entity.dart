import '../../../../core/sync/models/sync_metadata.dart';

abstract class SyncEntity {
  const SyncEntity({
    required this.syncMetadata,
  });

  final SyncMetadata syncMetadata;

  Map<String, dynamic> toJson();
}
