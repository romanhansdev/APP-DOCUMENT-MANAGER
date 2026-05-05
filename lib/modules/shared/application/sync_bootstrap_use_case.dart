import '../../../core/network/api_client.dart';

class SyncBootstrapUseCase {
  const SyncBootstrapUseCase(this.apiClient);

  final ApiClient apiClient;

  Future<Map<String, dynamic>> execute(String tenantId) {
    return apiClient.get(
      '/sync/bootstrap',
      queryParameters: {
        'tenantId': tenantId,
      },
    );
  }
}
