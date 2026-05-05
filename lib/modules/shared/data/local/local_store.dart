abstract class LocalStore<T> {
  Future<void> save(T entity);

  Future<T?> findById(String id);

  Future<List<T>> findAll();
}
