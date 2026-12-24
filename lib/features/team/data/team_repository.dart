import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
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

class TeamPerson {
  final String id;
  final String name;
  final UserRole role;

  const TeamPerson({required this.id, required this.name, required this.role});

  factory TeamPerson.fromJson(Map<String, dynamic> json) => TeamPerson(
    id: json['id'].toString(),
    name: json['name']?.toString() ?? '',
    role: UserRole.fromApi(json['role']?.toString()),
  );
}

class TeamRepository {
  final ApiClient apiClient;

  TeamRepository({required this.apiClient});

  /// The executive's team, or every team a supervisor leads.
  Future<List<TeamDetail>> fetchMyTeams() async {
    final res = await apiClient.get(ApiEndpoints.myTeams);
    return asMapList(res['data']).map(TeamDetail.fromJson).toList();
  }

  Future<List<TeamPerson>> fetchPeople() async {
    final res = await apiClient.get(ApiEndpoints.people);
    return asMapList(res['data']).map(TeamPerson.fromJson).toList();
  }
}

final teamRepositoryProvider = Provider<TeamRepository>(
  (ref) => TeamRepository(apiClient: ref.watch(apiClientProvider)),
);

final myTeamsProvider = FutureProvider.autoDispose<List<TeamDetail>>((ref) {
  return ref.read(teamRepositoryProvider).fetchMyTeams();
});

/// Active supervisors and executives the signed-in manager can assign work to or look at.
final peopleProvider = FutureProvider.autoDispose<List<TeamPerson>>((ref) {
  return ref.read(teamRepositoryProvider).fetchPeople();
});
