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
    // En un teléfono real: --dart-define=API_URL=https://tu-servidor/api
    apiBaseUrl: String.fromEnvironment(
      'API_URL',
      defaultValue: 'http://localhost:3000/api',
    ),
    syncBatchSize: 100,
    enableVerboseSyncLogs: true,
  );
}
