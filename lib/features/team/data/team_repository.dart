import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../auth/data/auth_models.dart';

class TeamDetail {
  final String id;
  final String name;
  final String? supervisorId;
  final bool isActive;
  final int memberCount;
  final List<UserProfile> members;

  const TeamDetail({
    required this.id,
    required this.name,
    this.supervisorId,
    required this.isActive,
    required this.memberCount,
    required this.members,
  });

  factory TeamDetail.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['members'] as List<dynamic>? ?? const [];
    return TeamDetail(
      id: json['id'].toString(),
      name: json['name']?.toString() ?? '',
      supervisorId: json['supervisor_id']?.toString(),
      isActive: json['is_active'] as bool? ?? true,
      memberCount: json['member_count'] as int? ?? 0,
      members: rawMembers.map((m) => UserProfile.fromJson(m as Map<String, dynamic>)).toList(),
    );
  }
}

class TeamRepository {
  final ApiClient apiClient;

  TeamRepository({required this.apiClient});

  Future<TeamDetail> fetchMyTeam() async {
    final res = await apiClient.get(ApiEndpoints.myTeam);
    return TeamDetail.fromJson(res['data'] as Map<String, dynamic>);
  }
}

final teamRepositoryProvider = Provider<TeamRepository>(
  (ref) => TeamRepository(apiClient: ref.watch(apiClientProvider)),
);

final myTeamProvider = FutureProvider.autoDispose<TeamDetail>((ref) async {
  return ref.read(teamRepositoryProvider).fetchMyTeam();
});
