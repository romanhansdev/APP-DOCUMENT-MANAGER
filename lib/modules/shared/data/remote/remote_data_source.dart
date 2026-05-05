abstract class RemoteDataSource<T> {
  Future<T> create(T entity);

  Future<T> update(T entity);

  Future<void> delete(String id);

  Future<List<T>> fetchChanges({String? cursor});
}
