import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../admin/data/admin_repository.dart';

class TeamRepository {
  final ApiClient apiClient;

  TeamRepository(this.apiClient);

  Future<List<ExecutiveListItem>> getMyTeam() async {
    final res = await apiClient.get(ApiEndpoints.supervisorMyTeam);
    final list = res['data'] as List<dynamic>? ?? [];
    return list.map((e) => ExecutiveListItem.fromJson(e as Map<String, dynamic>)).toList();
  }
}

final teamRepositoryProvider = Provider<TeamRepository>((ref) {
  return TeamRepository(ref.watch(apiClientProvider));
});

final myTeamProvider = FutureProvider.autoDispose<List<ExecutiveListItem>>((ref) async {
  return ref.watch(teamRepositoryProvider).getMyTeam();
});
