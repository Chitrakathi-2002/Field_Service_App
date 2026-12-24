import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/paging.dart';
import '../../auth/data/auth_models.dart';
import '../../team/data/team_repository.dart';

class TeamSummary {
  final String id;
  final String name;
  final String? territoryId;
  final String? supervisorId;
  final bool isActive;
  final int memberCount;

  const TeamSummary({
    required this.id,
    required this.name,
    this.territoryId,
    this.supervisorId,
    required this.isActive,
    required this.memberCount,
  });

  factory TeamSummary.fromJson(Map<String, dynamic> json) {
    return TeamSummary(
      id: json['id'].toString(),
      name: json['name']?.toString() ?? '',
      territoryId: json['territory_id']?.toString(),
      supervisorId: json['supervisor_id']?.toString(),
      isActive: json['is_active'] as bool? ?? true,
      memberCount: json['member_count'] as int? ?? 0,
    );
  }
}

class AdminRepository {
  final ApiClient apiClient;

  AdminRepository({required this.apiClient});

  /// Every approved account, for dropdowns.
  Future<List<UserProfile>> listUsers() => fetchAllPages(
    apiClient,
    ApiEndpoints.users,
    UserProfile.fromJson,
    query: {'status': UserStatus.active.apiValue},
  );

  Future<PagedList<UserProfile>> usersPage(PageQuery query, {required UserStatus status}) =>
      fetchPage(
        apiClient,
        ApiEndpoints.users,
        UserProfile.fromJson,
        query,
        fixed: {'status': status.apiValue},
      );

  Future<UserProfile> createUser({
    required String name,
    required String email,
    required String mobile,
    required String password,
    required UserRole role,
    String? teamId,
    String? region,
  }) async {
    final res = await apiClient.post(
      ApiEndpoints.users,
      data: {
        'name': name.trim(),
        'email': email.trim(),
        'mobile': mobile.trim(),
        'password': password,
        'role': role.apiValue,
        if (teamId != null && teamId.isNotEmpty) 'team_id': teamId,
        if (region != null && region.trim().isNotEmpty) 'region': region.trim(),
      },
    );
    return UserProfile.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<UserProfile> toggleUserActive(String userId, bool isActive) async {
    final res = await apiClient.patch(ApiEndpoints.userById(userId), data: {'is_active': isActive});
    return UserProfile.fromJson(res['data'] as Map<String, dynamic>);
  }

  /// Every team, for dropdowns.
  Future<List<TeamSummary>> listTeams() =>
      fetchAllPages(apiClient, ApiEndpoints.teams, TeamSummary.fromJson);

  Future<PagedList<TeamSummary>> teamsPage(PageQuery query) =>
      fetchPage(apiClient, ApiEndpoints.teams, TeamSummary.fromJson, query);

  Future<TeamDetail> getTeam(String id) async {
    final res = await apiClient.get(ApiEndpoints.teamById(id));
    return TeamDetail.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> updateTeam(
    String id, {
    required String name,
    required String? supervisorId,
    required bool isActive,
  }) => apiClient.patch(
    ApiEndpoints.teamById(id),
    data: {'name': name.trim(), 'supervisor_id': supervisorId, 'is_active': isActive},
  );

  Future<TeamSummary> createTeam({required String name, String? supervisorId}) async {
    final res = await apiClient.post(
      ApiEndpoints.teams,
      data: {
        'name': name.trim(),
        if (supervisorId != null && supervisorId.isNotEmpty) 'supervisor_id': supervisorId,
      },
    );
    return TeamSummary.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<UserProfile> assignTeamMember({required String teamId, required String userId}) async {
    final res = await apiClient.post(
      ApiEndpoints.assignTeamMember(teamId),
      data: {'user_id': userId},
    );
    return UserProfile.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<UserProfile> approveUser({
    required String userId,
    required UserRole role,
    String? teamId,
  }) async {
    final res = await apiClient.post(
      ApiEndpoints.approveUser(userId),
      data: {'role': role.apiValue, if (teamId != null && teamId.isNotEmpty) 'team_id': teamId},
    );
    return UserProfile.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<UserProfile> rejectUser({required String userId, required String reason}) async {
    final res = await apiClient.post(
      ApiEndpoints.rejectUser(userId),
      data: {'reason': reason.trim()},
    );
    return UserProfile.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<UserProfile> removeTeamMember({required String teamId, required String userId}) async {
    final res = await apiClient.delete(ApiEndpoints.removeTeamMember(teamId, userId));
    return UserProfile.fromJson(res['data'] as Map<String, dynamic>);
  }
}
