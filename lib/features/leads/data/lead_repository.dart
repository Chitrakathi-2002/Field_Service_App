import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';

class LeadModel {
  final String id;
  final String companyName;
  final String contactPerson;
  final String phone;
  final String segment;
  final double? dealValue;
  final String? notes;
  final String status;

  const LeadModel({
    required this.id,
    required this.companyName,
    required this.contactPerson,
    required this.phone,
    required this.segment,
    this.dealValue,
    this.notes,
    required this.status,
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
    );
  }
}

class LeadRepository {
  final ApiClient apiClient;

  LeadRepository({required this.apiClient});

  Future<List<LeadModel>> listLeads() async {
    final res = await apiClient.get(ApiEndpoints.leads);
    final raw = res['data'] as List<dynamic>? ?? const [];
    return raw.map((l) => LeadModel.fromJson(l as Map<String, dynamic>)).toList();
  }

  Future<LeadModel> createLead(Map<String, dynamic> payload) async {
    final res = await apiClient.post(ApiEndpoints.leads, data: payload);
    return LeadModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<LeadModel> updateStage(String leadId, String status) async {
    final res = await apiClient.patch(
      ApiEndpoints.leadStatus(leadId),
      data: {'status': status},
    );
    return LeadModel.fromJson(res['data'] as Map<String, dynamic>);
  }
}

final leadRepositoryProvider = Provider<LeadRepository>(
  (ref) => LeadRepository(apiClient: ref.watch(apiClientProvider)),
);

final leadsListProvider = FutureProvider.autoDispose<List<LeadModel>>((ref) async {
  return ref.read(leadRepositoryProvider).listLeads();
});
