import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/providers/core_providers.dart';

class AttendanceRecord {
  final String id;
  final String userId;
  final DateTime workDate;
  final String status;
  final DateTime? checkInAt;
  final DateTime? checkOutAt;
  final int lateMinutes;
  final int? workedMinutes;
  final String? note;

  const AttendanceRecord({
    required this.id,
    required this.userId,
    required this.workDate,
    required this.status,
    this.checkInAt,
    this.checkOutAt,
    this.lateMinutes = 0,
    this.workedMinutes,
    this.note,
  });

  bool get onLeave => status == 'leave';
  bool get onDuty => checkInAt != null && checkOutAt == null;

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) => AttendanceRecord(
    id: json['id'].toString(),
    userId: json['user_id'].toString(),
    workDate: DateTime.parse(json['work_date'].toString()),
    status: json['status']?.toString() ?? 'present',
    checkInAt: asDateTime(json['check_in_at']),
    checkOutAt: asDateTime(json['check_out_at']),
    lateMinutes: asInt(json['late_minutes']),
    workedMinutes: json['worked_minutes'] == null ? null : asInt(json['worked_minutes']),
    note: asStringOrNull(json['note']),
  );
}

class TrackingStatus {
  final String policyVersion;
  final bool consentGranted;
  final bool onDuty;
  final bool trackingAllowed;
  final int intervalSeconds;
  final int nearCustomerIntervalSeconds;
  final int distanceFilterM;
  final int maxAccuracyM;
  final AttendanceRecord? attendance;

  const TrackingStatus({
    required this.policyVersion,
    required this.consentGranted,
    required this.onDuty,
    required this.trackingAllowed,
    required this.intervalSeconds,
    required this.nearCustomerIntervalSeconds,
    required this.distanceFilterM,
    required this.maxAccuracyM,
    this.attendance,
  });

  factory TrackingStatus.fromJson(Map<String, dynamic> json) => TrackingStatus(
    policyVersion: json['policy_version']?.toString() ?? '',
    consentGranted: json['consent_granted'] == true,
    onDuty: json['on_duty'] == true,
    trackingAllowed: json['tracking_allowed'] == true,
    intervalSeconds: asInt(json['interval_seconds'], 300),
    nearCustomerIntervalSeconds: asInt(json['near_customer_interval_seconds'], 30),
    distanceFilterM: asInt(json['distance_filter_m'], 100),
    maxAccuracyM: asInt(json['max_accuracy_m'], 50),
    attendance: json['attendance'] is Map<String, dynamic>
        ? AttendanceRecord.fromJson(json['attendance'] as Map<String, dynamic>)
        : null,
  );
}

class Geofence {
  final String customerId;
  final String name;
  final LatLng point;
  final double radiusM;
  final bool plannedToday;

  const Geofence({
    required this.customerId,
    required this.name,
    required this.point,
    required this.radiusM,
    required this.plannedToday,
  });

  factory Geofence.fromJson(Map<String, dynamic> json) => Geofence(
    customerId: json['customer_id'].toString(),
    name: json['company_name']?.toString() ?? '',
    point: LatLng(asDouble(json['latitude']), asDouble(json['longitude'])),
    radiusM: asDouble(json['radius_m'], 150),
    plannedToday: json['planned_today'] == true,
  );
}

/// Result of uploading a batch of fixes.
class PingUploadResult {
  final int accepted;
  final String? reason;
  final List<Map<String, dynamic>> arrivals;
  final List<Map<String, dynamic>> departures;

  const PingUploadResult({
    required this.accepted,
    this.reason,
    this.arrivals = const [],
    this.departures = const [],
  });
}

/// One person's day: route, stops, gaps, visits and geofence stays.
class DayHistory {
  final String userId;
  final String userName;
  final DateTime date;
  final List<(LatLng, DateTime?)> points;
  final List<Map<String, dynamic>> stops;
  final List<Map<String, dynamic>> gaps;
  final List<Map<String, dynamic>> visits;
  final List<Map<String, dynamic>> events;
  final double distanceKm;
  final int? dutyMinutes;
  final int minutesAtCustomers;
  final int pingCount;
  final AttendanceRecord? attendance;

  const DayHistory({
    required this.userId,
    required this.userName,
    required this.date,
    required this.points,
    required this.stops,
    required this.gaps,
    required this.visits,
    required this.events,
    required this.distanceKm,
    required this.dutyMinutes,
    required this.minutesAtCustomers,
    required this.pingCount,
    this.attendance,
  });

  factory DayHistory.fromJson(Map<String, dynamic> json) {
    final raw = json['points'] is List ? json['points'] as List : const [];
    return DayHistory(
      userId: json['user_id'].toString(),
      userName: json['user_name']?.toString() ?? '',
      date: DateTime.parse(json['date'].toString()),
      points: [
        for (final p in raw)
          if (p is List && p.length >= 2)
            (LatLng(asDouble(p[0]), asDouble(p[1])), p.length > 2 ? asDateTime(p[2]) : null),
      ],
      stops: asMapList(json['stops']),
      gaps: asMapList(json['gaps']),
      visits: asMapList(json['visits']),
      events: asMapList(json['geofence_events']),
      distanceKm: asDouble(json['distance_km']),
      dutyMinutes: json['duty_minutes'] == null ? null : asInt(json['duty_minutes']),
      minutesAtCustomers: asInt(json['minutes_at_customers']),
      pingCount: asInt(json['ping_count']),
      attendance: json['attendance'] is Map<String, dynamic>
          ? AttendanceRecord.fromJson(json['attendance'] as Map<String, dynamic>)
          : null,
    );
  }
}

class LivePosition {
  final String userId;
  final String name;

  /// Null when the person is checked in but no usable fix has arrived yet.
  final LatLng? point;
  final DateTime? recordedAt;
  final DateTime? checkedInAt;
  final double? accuracyM;
  final int? batteryPct;

  const LivePosition({
    required this.userId,
    required this.name,
    this.point,
    this.recordedAt,
    this.checkedInAt,
    this.accuracyM,
    this.batteryPct,
  });

  factory LivePosition.fromJson(Map<String, dynamic> json) {
    final lat = asDoubleOrNull(json['lat']);
    final lng = asDoubleOrNull(json['lng']);
    return LivePosition(
      userId: json['user_id'].toString(),
      name: json['name']?.toString() ?? '',
      point: lat == null || lng == null ? null : LatLng(lat, lng),
      recordedAt: asDateTime(json['recorded_at']),
      checkedInAt: asDateTime(json['checked_in_at']),
      accuracyM: asDoubleOrNull(json['accuracy_m']),
      batteryPct: json['battery_pct'] == null ? null : asInt(json['battery_pct']),
    );
  }
}

class TrackingRepository {
  final ApiClient apiClient;

  TrackingRepository({required this.apiClient});

  Future<TrackingStatus> status() async {
    final res = await apiClient.get(ApiEndpoints.trackingStatus);
    return TrackingStatus.fromJson(asMap(res['data']));
  }

  Future<TrackingStatus> setConsent({required bool granted, required String policyVersion}) async {
    final res = await apiClient.post(
      ApiEndpoints.trackingConsent,
      data: {'granted': granted, 'policy_version': policyVersion},
    );
    return TrackingStatus.fromJson(asMap(res['data']));
  }

  Future<AttendanceRecord> checkIn({double? lat, double? lng, double? accuracyM}) async {
    final res = await apiClient.post(
      ApiEndpoints.checkIn,
      data: {'lat': lat, 'lng': lng, 'accuracy_m': accuracyM},
    );
    return AttendanceRecord.fromJson(asMap(res['data']));
  }

  Future<AttendanceRecord> checkOut({double? lat, double? lng}) async {
    final res = await apiClient.post(ApiEndpoints.checkOut, data: {'lat': lat, 'lng': lng});
    return AttendanceRecord.fromJson(asMap(res['data']));
  }

  Future<AttendanceRecord> markLeave({
    String? userId,
    required DateTime day,
    String? note,
  }) async {
    final res = await apiClient.post(
      ApiEndpoints.markLeave,
      data: {
        'user_id': ?userId,
        'work_date': isoDate(day),
        if (note != null && note.isNotEmpty) 'note': note,
      },
    );
    return AttendanceRecord.fromJson(asMap(res['data']));
  }

  Future<List<AttendanceRecord>> attendance({
    String? userId,
    required DateTime from,
    required DateTime to,
  }) async {
    final res = await apiClient.get(
      ApiEndpoints.attendance,
      queryParameters: {'user_id': ?userId, 'from': isoDate(from), 'to': isoDate(to)},
    );
    return asMapList(res['data']).map(AttendanceRecord.fromJson).toList();
  }

  Future<List<Geofence>> geofences() async {
    final res = await apiClient.get(ApiEndpoints.trackingGeofences);
    return asMapList(res['data']).map(Geofence.fromJson).toList();
  }

  Future<PingUploadResult> uploadPings(List<Map<String, dynamic>> pings) async {
    final res = await apiClient.post(ApiEndpoints.locationBatch, data: {'pings': pings});
    final data = asMap(res['data']);
    return PingUploadResult(
      accepted: asInt(data['accepted']),
      reason: asStringOrNull(data['reason']),
      arrivals: asMapList(data['arrivals']),
      departures: asMapList(data['departures']),
    );
  }

  Future<List<LivePosition>> live() async {
    final res = await apiClient.get(ApiEndpoints.locationsLive);
    return asMapList(res['data']).map(LivePosition.fromJson).toList();
  }

  Future<DayHistory> history({required String userId, required DateTime day}) async {
    final res = await apiClient.get(
      ApiEndpoints.locationHistory,
      queryParameters: {'user_id': userId, 'date': isoDate(day)},
    );
    return DayHistory.fromJson(asMap(res['data']));
  }
}

final trackingRepositoryProvider = Provider<TrackingRepository>(
  (ref) => TrackingRepository(apiClient: ref.watch(apiClientProvider)),
);

final trackingStatusProvider = FutureProvider.autoDispose<TrackingStatus>(
  (ref) => ref.read(trackingRepositoryProvider).status(),
);

final liveLocationsProvider = FutureProvider.autoDispose<List<LivePosition>>(
  (ref) => ref.read(trackingRepositoryProvider).live(),
);

final dayHistoryProvider = FutureProvider.autoDispose
    .family<DayHistory, (String, DateTime)>(
      (ref, key) => ref.read(trackingRepositoryProvider).history(userId: key.$1, day: key.$2),
    );
