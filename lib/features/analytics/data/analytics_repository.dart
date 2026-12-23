import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/providers/core_providers.dart';

/// Date range shown on the analytics screen.
enum AnalyticsRange {
  thisMonth('This month'),
  lastMonth('Last month'),
  last30('Last 30 days'),
  last90('Last 90 days');

  final String label;
  const AnalyticsRange(this.label);

  (DateTime, DateTime) bounds(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return switch (this) {
      AnalyticsRange.thisMonth => (DateTime(today.year, today.month), today),
      AnalyticsRange.lastMonth => (
        DateTime(today.year, today.month - 1),
        DateTime(today.year, today.month, 0),
      ),
      AnalyticsRange.last30 => (today.subtract(const Duration(days: 29)), today),
      AnalyticsRange.last90 => (today.subtract(const Duration(days: 89)), today),
    };
  }
}

class Kpis {
  final Map<String, double> current;
  final Map<String, double> previous;
  final Map<String, double?> changePct;

  const Kpis({required this.current, required this.previous, required this.changePct});

  factory Kpis.fromJson(Map<String, dynamic> json) {
    Map<String, double> nums(Object? v) => {
      for (final e in asMap(v).entries) e.key: asDouble(e.value),
    };
    return Kpis(
      current: nums(json['current']),
      previous: nums(json['previous']),
      changePct: {for (final e in asMap(json['change_pct']).entries) e.key: asDoubleOrNull(e.value)},
    );
  }
}

class MemberRow {
  final String userId;
  final String name;
  final Map<String, dynamic> raw;

  const MemberRow({required this.userId, required this.name, required this.raw});

  double operator [](String key) => asDouble(raw[key]);

  factory MemberRow.fromJson(Map<String, dynamic> json) => MemberRow(
    userId: json['user_id'].toString(),
    name: json['name']?.toString() ?? '',
    raw: json,
  );
}

class ForecastMethod {
  final String key;
  final String label;
  final bool available;
  final double? value;
  final double? low;
  final double? high;
  final String? explanation;
  final String? reason;

  const ForecastMethod({
    required this.key,
    required this.label,
    required this.available,
    this.value,
    this.low,
    this.high,
    this.explanation,
    this.reason,
  });

  factory ForecastMethod.fromJson(Map<String, dynamic> json) => ForecastMethod(
    key: json['key']?.toString() ?? '',
    label: json['label']?.toString() ?? '',
    available: json['available'] == true,
    value: asDoubleOrNull(json['value']),
    low: asDoubleOrNull(json['low']),
    high: asDoubleOrNull(json['high']),
    explanation: asStringOrNull(json['explanation']),
    reason: asStringOrNull(json['reason']),
  );
}

class Forecast {
  final bool available;
  final String? reason;
  final double actualToDate;
  final double? target;
  final List<ForecastMethod> methods;
  final Map<String, dynamic> accuracy;

  const Forecast({
    required this.available,
    this.reason,
    required this.actualToDate,
    this.target,
    required this.methods,
    required this.accuracy,
  });

  factory Forecast.fromJson(Map<String, dynamic> json) => Forecast(
    available: json['available'] == true,
    reason: asStringOrNull(json['reason']),
    actualToDate: asDouble(json['actual_to_date']),
    target: asDoubleOrNull(json['target']),
    methods: asMapList(json['methods']).map(ForecastMethod.fromJson).toList(),
    accuracy: asMap(json['accuracy']),
  );
}

class AnalyticsRepository {
  final ApiClient apiClient;

  AnalyticsRepository({required this.apiClient});

  Map<String, dynamic> _range(AnalyticsRange r) {
    final (from, to) = r.bounds(DateTime.now());
    return {'from': isoDate(from), 'to': isoDate(to)};
  }

  Future<Kpis> kpis(AnalyticsRange r) async {
    final res = await apiClient.get(ApiEndpoints.analyticsKpis, queryParameters: _range(r));
    return Kpis.fromJson(asMap(res['data']));
  }

  Future<Map<String, dynamic>> leaderboard(AnalyticsRange r, String metric) async {
    final res = await apiClient.get(
      ApiEndpoints.analyticsLeaderboard,
      queryParameters: {..._range(r), 'metric': metric},
    );
    return asMap(res['data']);
  }

  Future<List<Map<String, dynamic>>> teams(AnalyticsRange r) async {
    final res = await apiClient.get(ApiEndpoints.analyticsTeams, queryParameters: _range(r));
    return asMapList(res['data']);
  }

  Future<List<MemberRow>> members(AnalyticsRange r) async {
    final res = await apiClient.get(ApiEndpoints.analyticsMembers, queryParameters: _range(r));
    return asMapList(res['data']).map(MemberRow.fromJson).toList();
  }

  Future<Map<String, dynamic>> funnel() async {
    final res = await apiClient.get(ApiEndpoints.analyticsFunnel);
    return asMap(res['data']);
  }

  Future<List<Map<String, dynamic>>> trend(String metric, {String grain = 'month'}) async {
    final res = await apiClient.get(
      ApiEndpoints.analyticsTrend,
      queryParameters: {'metric': metric, 'grain': grain, 'periods': 6},
    );
    return asMapList(asMap(res['data'])['points']);
  }

  Future<Map<String, dynamic>> ageing() async {
    final res = await apiClient.get(ApiEndpoints.analyticsAgeing);
    return asMap(res['data']);
  }

  Future<Forecast> forecast() async {
    final res = await apiClient.get(ApiEndpoints.forecast);
    return Forecast.fromJson(asMap(res['data']));
  }
}

final analyticsRepositoryProvider = Provider<AnalyticsRepository>(
  (ref) => AnalyticsRepository(apiClient: ref.watch(apiClientProvider)),
);

final kpisProvider = FutureProvider.autoDispose.family<Kpis, AnalyticsRange>(
  (ref, r) => ref.read(analyticsRepositoryProvider).kpis(r),
);

final leaderboardProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, (AnalyticsRange, String)>(
      (ref, k) => ref.read(analyticsRepositoryProvider).leaderboard(k.$1, k.$2),
    );

final teamComparisonProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, AnalyticsRange>(
      (ref, r) => ref.read(analyticsRepositoryProvider).teams(r),
    );

final memberActivityProvider = FutureProvider.autoDispose
    .family<List<MemberRow>, AnalyticsRange>(
      (ref, r) => ref.read(analyticsRepositoryProvider).members(r),
    );

/// The people a supervisor (or administrator) can look at, for pickers.
final teamMembersProvider = FutureProvider.autoDispose<List<MemberRow>>(
  (ref) => ref.read(analyticsRepositoryProvider).members(AnalyticsRange.thisMonth),
);

final funnelProvider = FutureProvider.autoDispose<Map<String, dynamic>>(
  (ref) => ref.read(analyticsRepositoryProvider).funnel(),
);

final trendProvider = FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>(
  (ref, metric) => ref.read(analyticsRepositoryProvider).trend(metric),
);

final ageingProvider = FutureProvider.autoDispose<Map<String, dynamic>>(
  (ref) => ref.read(analyticsRepositoryProvider).ageing(),
);

final forecastProvider = FutureProvider.autoDispose<Forecast>(
  (ref) => ref.read(analyticsRepositoryProvider).forecast(),
);
