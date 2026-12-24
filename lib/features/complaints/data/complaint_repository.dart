import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/network/paging.dart';
import '../../../core/providers/core_providers.dart';

class ComplaintCommentModel {
  final String? userName;
  final String comment;
  final DateTime? createdAt;

  const ComplaintCommentModel({this.userName, required this.comment, this.createdAt});

  factory ComplaintCommentModel.fromJson(Map<String, dynamic> json) => ComplaintCommentModel(
    userName: asStringOrNull(json['user_name']),
    comment: json['comment']?.toString() ?? '',
    createdAt: asDateTime(json['created_at']),
  );
}

class ComplaintModel {
  final String id;
  final String complaintNumber;
  final String? customerName;
  final String? userName;
  final DateTime? createdAt;
  final String? resolutionNotes;
  final List<ComplaintCommentModel> comments;
  final String productSku;
  final String batchNumber;
  final String complaintType;
  final String description;
  final String status;
  final bool isEscalated;

  const ComplaintModel({
    required this.id,
    required this.complaintNumber,
    this.customerName,
    this.userName,
    this.createdAt,
    this.resolutionNotes,
    this.comments = const [],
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
      customerName: asStringOrNull(json['customer_name']),
      userName: asStringOrNull(json['user_name']),
      createdAt: asDateTime(json['created_at']),
      resolutionNotes: asStringOrNull(json['resolution_notes']),
      comments: asMapList(json['comments']).map(ComplaintCommentModel.fromJson).toList(),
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

  Future<PagedList<ComplaintModel>> listComplaints(PageQuery query) =>
      fetchPage(apiClient, ApiEndpoints.complaints, ComplaintModel.fromJson, query);

  Future<ComplaintModel> createComplaint({
    required String customerId,
    required String productSku,
    required String batchNumber,
    required String type,
    required String description,
  }) async {
    final res = await apiClient.post(
      ApiEndpoints.complaints,
      data: {
        'customer_id': customerId,
        'product_sku': productSku,
        'batch_number': batchNumber,
        'complaint_type': type,
        'description': description,
      },
    );
    return ComplaintModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> addComment(String id, String comment) =>
      apiClient.post(ApiEndpoints.complaintComments(id), data: {'comment': comment});

  Future<ComplaintModel> updateStatus(
    String id,
    String status, {
    bool? isEscalated,
    String? resolutionNotes,
  }) async {
    final res = await apiClient.patch(
      ApiEndpoints.complaintStatus(id),
      data: {'status': status, 'is_escalated': ?isEscalated, 'resolution_notes': ?resolutionNotes},
    );
    return ComplaintModel.fromJson(res['data'] as Map<String, dynamic>);
  }
}

final complaintRepositoryProvider = Provider<ComplaintRepository>(
  (ref) => ComplaintRepository(apiClient: ref.watch(apiClientProvider)),
);

final complaintsListProvider = FutureProvider.autoDispose
    .family<PagedList<ComplaintModel>, PageQuery>(
      (ref, query) => ref.read(complaintRepositoryProvider).listComplaints(query),
    );
