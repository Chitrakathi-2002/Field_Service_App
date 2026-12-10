import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';

class ComplaintModel {
  final String id;
  final String complaintNumber;
  final String productSku;
  final String batchNumber;
  final String complaintType;
  final String description;
  final String status;
  final bool isEscalated;

  const ComplaintModel({
    required this.id,
    required this.complaintNumber,
    required this.productSku,
    required this.batchNumber,
    required this.complaintType,
    required this.description,
    required this.status,
    required this.isEscalated,
  });

  factory ComplaintModel.fromJson(Map<String, dynamic> json) {
    return ComplaintModel(
      id: json['id'].toString(),
      complaintNumber: json['complaint_number']?.toString() ?? '',
      productSku: json['product_sku']?.toString() ?? '',
      batchNumber: json['batch_number']?.toString() ?? '',
      complaintType: json['complaint_type']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'logged',
      isEscalated: json['is_escalated'] as bool? ?? false,
    );
  }
}

class ComplaintRepository {
  final ApiClient apiClient;

  ComplaintRepository({required this.apiClient});

  Future<List<ComplaintModel>> listComplaints() async {
    final res = await apiClient.get(ApiEndpoints.complaints);
    final raw = res['data'] as List<dynamic>? ?? const [];
    return raw.map((c) => ComplaintModel.fromJson(c as Map<String, dynamic>)).toList();
  }

  Future<ComplaintModel> updateStatus(String id, String status, {bool? isEscalated}) async {
    final res = await apiClient.patch(
      ApiEndpoints.complaintStatus(id),
      data: {'status': status, 'is_escalated': ?isEscalated},
    );
    return ComplaintModel.fromJson(res['data'] as Map<String, dynamic>);
  }
}

final complaintRepositoryProvider = Provider<ComplaintRepository>(
  (ref) => ComplaintRepository(apiClient: ref.watch(apiClientProvider)),
);

final complaintsListProvider = FutureProvider.autoDispose<List<ComplaintModel>>(
  (ref) => ref.read(complaintRepositoryProvider).listComplaints(),
);
