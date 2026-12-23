import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/providers/core_providers.dart';

const targetMetricLabels = {
  'revenue': 'Revenue invoiced',
  'collections': 'Collections',
  'visits': 'Visits',
  'verified_visits': 'GPS-verified visits',
  'new_customers': 'New customers',
  'conversions': 'Leads won',
};

bool isMoneyMetric(String metric) => metric == 'revenue' || metric == 'collections';

class SalesTarget {
  final String id;
  final String periodType;
  final DateTime periodStart;
  final DateTime periodEnd;
  final String metric;
  final String ownerType;
  final String? userId;
  final String? teamId;
  final String ownerName;
  final String? parentTargetId;
  final double targetValue;
  final double actual;
  final double progressPct;
  final double expectedToDate;
  final int workingDaysTotal;
  final int workingDaysElapsed;
  final String status;
  final bool locked;

  const SalesTarget({
    required this.id,
    required this.periodType,
    required this.periodStart,
    required this.periodEnd,
    required this.metric,
    required this.ownerType,
    this.userId,
    this.teamId,
    required this.ownerName,
    this.parentTargetId,
    required this.targetValue,
    required this.actual,
    required this.progressPct,
    required this.expectedToDate,
    required this.workingDaysTotal,
    required this.workingDaysElapsed,
    required this.status,
    required this.locked,
  });

  bool get isTeam => ownerType == 'team';
  bool get started => !DateTime.now().isBefore(periodStart);

  factory SalesTarget.fromJson(Map<String, dynamic> json) => SalesTarget(
    id: json['id'].toString(),
    periodType: json['period_type']?.toString() ?? 'month',
    periodStart: DateTime.parse(json['period_start'].toString()),
    periodEnd: DateTime.parse(json['period_end'].toString()),
    metric: json['metric']?.toString() ?? 'revenue',
    ownerType: json['owner_type']?.toString() ?? 'user',
    userId: asStringOrNull(json['user_id']),
    teamId: asStringOrNull(json['team_id']),
    ownerName: json['owner_name']?.toString() ?? '',
    parentTargetId: asStringOrNull(json['parent_target_id']),
    targetValue: asDouble(json['target_value']),
    actual: asDouble(json['actual']),
    progressPct: asDouble(json['progress_pct']),
    expectedToDate: asDouble(json['expected_to_date']),
    workingDaysTotal: asInt(json['working_days_total']),
    workingDaysElapsed: asInt(json['working_days_elapsed']),
    status: json['status']?.toString() ?? 'on_track',
    locked: json['locked'] == true,
  );
}

class TargetRepository {
  final ApiClient apiClient;

  TargetRepository({required this.apiClient});

  Future<List<SalesTarget>> list(String periodType, DateTime periodStart) async {
    final res = await apiClient.get(
      ApiEndpoints.targets,
      queryParameters: {'period_type': periodType, 'period_start': isoDate(periodStart)},
    );
    return asMapList(res['data']).map(SalesTarget.fromJson).toList();
  }

  Future<void> create({
    required String periodType,
    required DateTime periodStart,
    required String metric,
    required double value,
    String? userId,
    String? teamId,
  }) => apiClient.post(
    ApiEndpoints.targets,
    data: {
      'period_type': periodType,
      'period_start': isoDate(periodStart),
      'metric': metric,
      'target_value': value.toStringAsFixed(2),
      'user_id': ?userId,
      'team_id': ?teamId,
    },
  );

  Future<void> revise(String id, double value, String? reason) => apiClient.patch(
    ApiEndpoints.targetById(id),
    data: {
      'target_value': value.toStringAsFixed(2),
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    },
  );

  Future<void> delete(String id) => apiClient.delete(ApiEndpoints.targetById(id));

  Future<List<Map<String, dynamic>>> revisions(String id) async {
    final res = await apiClient.get(ApiEndpoints.targetRevisions(id));
    return asMapList(res['data']);
  }

  Future<void> split(String id, String method, {Map<String, double>? allocations}) =>
      apiClient.post(
        ApiEndpoints.splitTarget(id),
        data: {
          'method': method,
          if (allocations != null)
            'allocations': {
              for (final e in allocations.entries) e.key: e.value.toStringAsFixed(2),
            },
        },
      );

  Future<int> copyPrevious(String periodType, DateTime periodStart) async {
    final res = await apiClient.post(
      ApiEndpoints.copyTargets,
      data: {'period_type': periodType, 'period_start': isoDate(periodStart)},
    );
    return asInt(asMap(res['data'])['created']);
  }
}

final targetRepositoryProvider = Provider<TargetRepository>(
  (ref) => TargetRepository(apiClient: ref.watch(apiClientProvider)),
);

final targetsProvider = FutureProvider.autoDispose
    .family<List<SalesTarget>, (String, DateTime)>(
      (ref, k) => ref.read(targetRepositoryProvider).list(k.$1, k.$2),
    );

/// First day of the week (Monday) or month containing [day].
DateTime periodStartFor(String periodType, DateTime day) {
  final d = DateTime(day.year, day.month, day.day);
  return periodType == 'week' ? d.subtract(Duration(days: d.weekday - 1)) : DateTime(d.year, d.month);
}

DateTime shiftPeriod(String periodType, DateTime start, int by) => periodType == 'week'
    ? start.add(Duration(days: 7 * by))
    : DateTime(start.year, start.month + by);

/// Teams the signed-in manager can set targets for: all teams for an administrator, the
/// supervised teams for a supervisor. (id, name) pairs.
final targetTeamsProvider = FutureProvider.autoDispose.family<List<(String, String)>, bool>((
  ref,
  isAdmin,
) async {
  final api = ref.read(apiClientProvider);
  final res = isAdmin
      ? await api.get(ApiEndpoints.teams, queryParameters: {'page_size': 100})
      : await api.get(ApiEndpoints.myTeams);
  return [
    for (final t in asMapList(res['data'])) (t['id'].toString(), t['name']?.toString() ?? ''),
  ];
});
