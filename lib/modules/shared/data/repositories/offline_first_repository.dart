import '../../../../core/sync/models/sync_operation.dart';
import '../../../../local_db/local_database.dart';
import '../../domain/entities/sync_entity.dart';
import '../local/local_store.dart';
import '../remote/remote_data_source.dart';

abstract class OfflineFirstRepository<T extends SyncEntity> {
  const OfflineFirstRepository({
    required this.localStore,
    required this.remoteDataSource,
    required this.localDatabase,
  });

  final LocalStore<T> localStore;
  final RemoteDataSource<T> remoteDataSource;
  final LocalDatabase localDatabase;

  Future<T?> findById(String id) => localStore.findById(id);

  Future<List<T>> findAll() => localStore.findAll();

  Future<void> saveOffline(
    T entity, {
    required String tableName,
    required SyncOperation operation,
  }) async {
    await localStore.save(entity);
    await localDatabase.upsertEntity(
      tableName: tableName,
      entityId: entity.syncMetadata.id,
      data: entity.toJson(),
    );
    await enqueue(operation);
  }

  Future<void> enqueue(SyncOperation operation);
}
