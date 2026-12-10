import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import 'visit_models.dart';

class VisitRepository {
  final ApiClient apiClient;

  VisitRepository({required this.apiClient});

  Future<List<VisitModel>> listVisits({String? visitDate}) async {
    final res = await apiClient.get(
      ApiEndpoints.visits,
      queryParameters: {
        'page_size': 50,
        'visit_date': ?visitDate,
      },
    );
    final raw = res['data'] as List<dynamic>? ?? const [];
    return raw.map((v) => VisitModel.fromJson(v as Map<String, dynamic>)).toList();
  }

  Future<VisitModel> createVisit(Map<String, dynamic> payload) async {
    final res = await apiClient.post(ApiEndpoints.visits, data: payload);
    return VisitModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<VisitModel> updateStatus(String visitId, String status) async {
    final res = await apiClient.patch(
      ApiEndpoints.visitStatus(visitId),
      data: {'status': status},
    );
    return VisitModel.fromJson(res['data'] as Map<String, dynamic>);
  }
}

final visitRepositoryProvider = Provider<VisitRepository>(
  (ref) => VisitRepository(apiClient: ref.watch(apiClientProvider)),
);

final visitsListProvider = FutureProvider.autoDispose<List<VisitModel>>((ref) async {
  return ref.read(visitRepositoryProvider).listVisits();
});
