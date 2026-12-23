import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/providers/core_providers.dart';

/// One reason a lead scored the way it did ("+20 Deal value ≥ ₹5L").
class ScoreFactor {
  final String key;
  final int points;
  final String label;

  const ScoreFactor({required this.key, required this.points, required this.label});

  factory ScoreFactor.fromJson(Map<String, dynamic> json) => ScoreFactor(
    key: json['key']?.toString() ?? '',
    points: asInt(json['points']),
    label: json['label']?.toString() ?? '',
  );
}

class LeadModel {
  final String id;
  final String companyName;
  final String contactPerson;
  final String phone;
  final String segment;
  final double? dealValue;
  final String? notes;
  final String status;
  final String? source;
  final DateTime? expectedCloseDate;

  /// 0–100, recalculated nightly and on every change; null for closed leads.
  final int? score;

  /// hot | warm | cold.
  final String? scoreBand;
  final List<ScoreFactor> scoreFactors;
  final DateTime? lastActivityAt;

  const LeadModel({
    required this.id,
    required this.companyName,
    required this.contactPerson,
    required this.phone,
    required this.segment,
    this.dealValue,
    this.notes,
    required this.status,
    this.source,
    this.expectedCloseDate,
    this.score,
    this.scoreBand,
    this.scoreFactors = const [],
    this.lastActivityAt,
  });

  factory LeadModel.fromJson(Map<String, dynamic> json) {
    return LeadModel(
      id: json['id'].toString(),
      companyName: json['company_name']?.toString() ?? '',
      contactPerson: json['contact_person']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      segment: json['segment']?.toString() ?? 'garment',
      dealValue: double.tryParse(json['deal_value']?.toString() ?? ''),
      notes: json['notes']?.toString(),
      status: json['status']?.toString() ?? 'new',
      source: asStringOrNull(json['source']),
      expectedCloseDate: asDateTime(json['expected_close_date']),
      score: (json['score'] as num?)?.toInt(),
      scoreBand: asStringOrNull(json['score_band']),
      scoreFactors: asMapList(json['score_factors']).map(ScoreFactor.fromJson).toList(),
      lastActivityAt: asDateTime(json['last_activity_at']),
    );
  }
}

/// Filter and order of the lead list.
typedef LeadQuery = ({String? band, String sort});

class LeadRepository {
  final ApiClient apiClient;

  LeadRepository({required this.apiClient});

  Future<List<LeadModel>> listLeads({String? band, String sort = 'created'}) async {
    final res = await apiClient.get(
      ApiEndpoints.leads,
      queryParameters: {'page_size': 100, 'sort': sort, 'band': ?band},
    );
    final raw = res['data'] as List<dynamic>? ?? const [];
    return raw.map((l) => LeadModel.fromJson(l as Map<String, dynamic>)).toList();
  }

  Future<LeadModel> createLead(Map<String, dynamic> payload) async {
    final res = await apiClient.post(ApiEndpoints.leads, data: payload);
    return LeadModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<LeadModel> updateStage(String leadId, String status) async {
    final res = await apiClient.patch(ApiEndpoints.leadStatus(leadId), data: {'status': status});
    return LeadModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<LeadModel> updateLead(String leadId, Map<String, dynamic> payload) async {
    final res = await apiClient.patch(ApiEndpoints.leadById(leadId), data: payload);
    return LeadModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  /// Schedules a follow-up against the lead (it counts as activity for its score).
  Future<void> scheduleFollowUp({
    required String leadId,
    required String type,
    required DateTime when,
    required String objective,
  }) async {
    String two(int n) => n.toString().padLeft(2, '0');
    await apiClient.post(
      ApiEndpoints.followUps,
      data: {
        'lead_id': leadId,
        'follow_up_type': type,
        'scheduled_date': isoDate(when),
        'scheduled_time': '${two(when.hour)}:${two(when.minute)}:00',
        'objective': objective,
      },
    );
  }
}

final leadRepositoryProvider = Provider<LeadRepository>(
  (ref) => LeadRepository(apiClient: ref.watch(apiClientProvider)),
);

/// All leads, newest first (used by other screens).
final leadsListProvider = FutureProvider.autoDispose<List<LeadModel>>((ref) async {
  return ref.read(leadRepositoryProvider).listLeads();
});

/// Leads for the pipeline screen with its band filter and sort order.
final leadsQueryProvider = FutureProvider.autoDispose.family<List<LeadModel>, LeadQuery>(
  (ref, q) => ref.read(leadRepositoryProvider).listLeads(band: q.band, sort: q.sort),
);
