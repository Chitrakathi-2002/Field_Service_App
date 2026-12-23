import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/providers/core_providers.dart';

class AuditEntry {
  final String id;
  final DateTime? createdAt;
  final String? actorName;
  final String? actorRole;
  final String action;
  final String entityType;
  final String? entityId;
  final Map<String, dynamic>? oldValues;
  final Map<String, dynamic>? newValues;
  final String? requestId;

  const AuditEntry({
    required this.id,
    this.createdAt,
    this.actorName,
    this.actorRole,
    required this.action,
    required this.entityType,
    this.entityId,
    this.oldValues,
    this.newValues,
    this.requestId,
  });

  factory AuditEntry.fromJson(Map<String, dynamic> json) => AuditEntry(
    id: json['id'].toString(),
    createdAt: asDateTime(json['created_at']),
    actorName: asStringOrNull(json['actor_name']),
    actorRole: asStringOrNull(json['actor_role']),
    action: json['action']?.toString() ?? '',
    entityType: json['entity_type']?.toString() ?? '',
    entityId: asStringOrNull(json['entity_id']),
    oldValues: json['old_values'] is Map<String, dynamic>
        ? json['old_values'] as Map<String, dynamic>
        : null,
    newValues: json['new_values'] is Map<String, dynamic>
        ? json['new_values'] as Map<String, dynamic>
        : null,
    requestId: asStringOrNull(json['request_id']),
  );
}

class AuditFilter {
  final String? action;
  final String? entityType;
  final DateTime? from;
  final DateTime? to;

  const AuditFilter({this.action, this.entityType, this.from, this.to});

  Map<String, dynamic> get query => {
    'action': ?action,
    'entity_type': ?entityType,
    if (from != null) 'from': isoDate(from!),
    if (to != null) 'to': isoDate(to!),
  };

  @override
  bool operator ==(Object other) =>
      other is AuditFilter &&
      other.action == action &&
      other.entityType == entityType &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(action, entityType, from, to);
}

class SettingItem {
  final String key;
  final String group;
  final String label;
  final String kind;
  final Object? value;
  final Object? defaultValue;
  final num? min;
  final num? max;

  const SettingItem({
    required this.key,
    required this.group,
    required this.label,
    required this.kind,
    this.value,
    this.defaultValue,
    this.min,
    this.max,
  });

  factory SettingItem.fromJson(Map<String, dynamic> json) => SettingItem(
    key: json['key'].toString(),
    group: json['group']?.toString() ?? 'other',
    label: json['label']?.toString() ?? json['key'].toString(),
    kind: json['kind']?.toString() ?? 'str',
    value: json['value'],
    defaultValue: json['default'],
    min: json['min'] as num?,
    max: json['max'] as num?,
  );
}

class AdminToolsRepository {
  final ApiClient apiClient;

  AdminToolsRepository({required this.apiClient});

  Future<(List<AuditEntry>, int)> audit(AuditFilter f, {int page = 1}) async {
    final res = await apiClient.get(
      ApiEndpoints.audit,
      queryParameters: {...f.query, 'page': page, 'page_size': 50},
    );
    return (
      asMapList(res['data']).map(AuditEntry.fromJson).toList(),
      asInt(asMap(res['meta'])['total']),
    );
  }

  Future<List<String>> auditActions() async {
    final res = await apiClient.get(ApiEndpoints.auditActions);
    return [for (final a in (res['data'] as List? ?? const [])) a.toString()];
  }

  Future<String> exportAudit(AuditFilter f) =>
      apiClient.getText(ApiEndpoints.auditExport, queryParameters: f.query);

  Future<List<AuditEntry>> entityHistory(String type, String id) async {
    final res = await apiClient.get(ApiEndpoints.entityHistory(type, id));
    return asMapList(res['data']).map(AuditEntry.fromJson).toList();
  }

  Future<List<SettingItem>> settings() async {
    final res = await apiClient.get(ApiEndpoints.settings);
    return asMapList(res['data']).map(SettingItem.fromJson).toList();
  }

  Future<void> updateSettings(Map<String, Object?> values) =>
      apiClient.put(ApiEndpoints.settings, data: {'values': values});

  Future<List<Map<String, dynamic>>> holidays() async {
    final res = await apiClient.get(ApiEndpoints.holidays);
    return asMapList(res['data']);
  }

  Future<void> addHoliday(DateTime day, String name) => apiClient.post(
    ApiEndpoints.holidays,
    data: {'holiday_date': isoDate(day), 'name': name},
  );

  Future<void> deleteHoliday(String id) => apiClient.delete(ApiEndpoints.holidayById(id));

  Future<List<(String, String)>> automationTasks() async {
    final res = await apiClient.get(ApiEndpoints.automationTasks);
    return [
      for (final t in asMapList(res['data'])) (t['task'].toString(), t['label']?.toString() ?? ''),
    ];
  }

  Future<Map<String, dynamic>> runTask(String task) async {
    final res = await apiClient.post(ApiEndpoints.runAutomation(task));
    return asMap(asMap(res['data'])['result']);
  }

  Future<List<(String, List<Map<String, dynamic>>)>> duplicateGroups() async {
    final res = await apiClient.get(ApiEndpoints.duplicateGroups);
    return [
      for (final g in asMapList(res['data']))
        (g['reason']?.toString() ?? '', asMapList(g['customers'])),
    ];
  }

  Future<void> merge(String sourceId, String targetId) =>
      apiClient.post(ApiEndpoints.mergeCustomer(sourceId, targetId));

  /// Check-as-you-type for the customer form.
  Future<List<Map<String, dynamic>>> findDuplicates({
    String? mobile,
    String? name,
    String? city,
    double? lat,
    double? lng,
    String? excludeId,
  }) async {
    final res = await apiClient.get(
      ApiEndpoints.customerDuplicates,
      queryParameters: {
        if (mobile != null && mobile.trim().length >= 8) 'mobile': mobile.trim(),
        if (name != null && name.trim().length >= 3) 'name': name.trim(),
        if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
        'lat': ?lat,
        'lng': ?lng,
        'exclude_id': ?excludeId,
      },
    );
    return asMapList(res['data']);
  }
}

final adminToolsRepositoryProvider = Provider<AdminToolsRepository>(
  (ref) => AdminToolsRepository(apiClient: ref.watch(apiClientProvider)),
);

final auditActionsProvider = FutureProvider.autoDispose<List<String>>(
  (ref) => ref.read(adminToolsRepositoryProvider).auditActions(),
);

final auditPageProvider = FutureProvider.autoDispose
    .family<(List<AuditEntry>, int), (AuditFilter, int)>(
      (ref, k) => ref.read(adminToolsRepositoryProvider).audit(k.$1, page: k.$2),
    );

final entityHistoryProvider = FutureProvider.autoDispose
    .family<List<AuditEntry>, (String, String)>(
      (ref, k) => ref.read(adminToolsRepositoryProvider).entityHistory(k.$1, k.$2),
    );

final settingsProvider = FutureProvider.autoDispose<List<SettingItem>>(
  (ref) => ref.read(adminToolsRepositoryProvider).settings(),
);

final holidaysProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) => ref.read(adminToolsRepositoryProvider).holidays(),
);

final automationTasksProvider = FutureProvider.autoDispose<List<(String, String)>>(
  (ref) => ref.read(adminToolsRepositoryProvider).automationTasks(),
);

final duplicateGroupsProvider =
    FutureProvider.autoDispose<List<(String, List<Map<String, dynamic>>)>>(
      (ref) => ref.read(adminToolsRepositoryProvider).duplicateGroups(),
    );
