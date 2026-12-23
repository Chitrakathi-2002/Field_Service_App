import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/providers/core_providers.dart';

const alertRuleLabels = {
  'low_visits': 'Low visit count',
  'revenue_decline': 'Revenue decline',
  'overdue_followups': 'Overdue follow-ups',
  'unverified_visits': 'Unverified visits',
  'attendance_late': 'Late check-ins',
  'stalled_pipeline': 'Stalled pipeline',
};

class PerformanceAlert {
  final String id;
  final String ruleKey;
  final String userId;
  final String userName;
  final DateTime periodStart;
  final DateTime periodEnd;
  final String message;
  final String status;
  final DateTime? openedAt;
  final DateTime? acknowledgedAt;
  final String? note;
  final bool escalated;

  const PerformanceAlert({
    required this.id,
    required this.ruleKey,
    required this.userId,
    required this.userName,
    required this.periodStart,
    required this.periodEnd,
    required this.message,
    required this.status,
    this.openedAt,
    this.acknowledgedAt,
    this.note,
    required this.escalated,
  });

  bool get isOpen => status == 'open';

  factory PerformanceAlert.fromJson(Map<String, dynamic> json) => PerformanceAlert(
    id: json['id'].toString(),
    ruleKey: json['rule_key']?.toString() ?? '',
    userId: json['user_id'].toString(),
    userName: json['user_name']?.toString() ?? '',
    periodStart: DateTime.parse(json['period_start'].toString()),
    periodEnd: DateTime.parse(json['period_end'].toString()),
    message: json['message']?.toString() ?? '',
    status: json['status']?.toString() ?? 'open',
    openedAt: asDateTime(json['opened_at']),
    acknowledgedAt: asDateTime(json['acknowledged_at']),
    note: asStringOrNull(json['note']),
    escalated: json['escalated'] == true,
  );
}

class AlertRepository {
  final ApiClient apiClient;

  AlertRepository({required this.apiClient});

  Future<List<PerformanceAlert>> list({required bool activeOnly}) async {
    final res = await apiClient.get(
      ApiEndpoints.alerts,
      queryParameters: {'status': activeOnly ? 'active' : 'all', 'page_size': 100},
    );
    return asMapList(res['data']).map(PerformanceAlert.fromJson).toList();
  }

  Future<void> acknowledge(String id, String? note) => apiClient.post(
    ApiEndpoints.acknowledgeAlert(id),
    data: {if (note != null && note.isNotEmpty) 'note': note},
  );
}

final alertRepositoryProvider = Provider<AlertRepository>(
  (ref) => AlertRepository(apiClient: ref.watch(apiClientProvider)),
);

final alertsProvider = FutureProvider.autoDispose.family<List<PerformanceAlert>, bool>(
  (ref, activeOnly) => ref.read(alertRepositoryProvider).list(activeOnly: activeOnly),
);
