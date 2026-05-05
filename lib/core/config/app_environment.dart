class AppEnvironment {
  const AppEnvironment({
    required this.apiBaseUrl,
    required this.syncBatchSize,
    required this.enableVerboseSyncLogs,
  });

  final String apiBaseUrl;
  final int syncBatchSize;
  final bool enableVerboseSyncLogs;

  static const AppEnvironment development = AppEnvironment(
    apiBaseUrl: 'http://localhost:3000/api',
    syncBatchSize: 100,
    enableVerboseSyncLogs: true,
  );
}
