import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../auth/data/auth_models.dart';

class DashboardMetric {
  final String key;
  final String label;
  final String value;

  const DashboardMetric({
    required this.key,
    required this.label,
    required this.value,
  });

  factory DashboardMetric.fromJson(Map<String, dynamic> json) {
    return DashboardMetric(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      value: json['value']?.toString() ?? '0',
    );
  }
}

class DashboardData {
  final UserRole role;
  final String scopeLabel;
  final List<DashboardMetric> metrics;

  const DashboardData({
    required this.role,
    required this.scopeLabel,
    required this.metrics,
  });

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    final rawMetrics = json['metrics'] as List<dynamic>? ?? const [];
    return DashboardData(
      role: UserRole.fromApi(json['role']?.toString()),
      scopeLabel: json['scope_label']?.toString() ?? '',
      metrics: rawMetrics
          .map((m) => DashboardMetric.fromJson(m as Map<String, dynamic>))
          .toList(),
    );
  }
}

class DashboardRepository {
  final ApiClient apiClient;

  DashboardRepository({required this.apiClient});

  Future<DashboardData> fetchDashboard() async {
    final res = await apiClient.get(ApiEndpoints.dashboard);
    return DashboardData.fromJson(res['data'] as Map<String, dynamic>);
  }
}
