import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../auth/data/auth_models.dart';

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

  Future<List<UserProfile>> listUsers({UserRole? role, String? search, UserStatus? status}) async {
    final res = await apiClient.get(
      ApiEndpoints.users,
      queryParameters: {
        'page_size': 100,
        if (role != null) 'role': role.apiValue,
        if (status != null) 'status': status.apiValue,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    final raw = res['data'] as List<dynamic>? ?? const [];
    return raw.map((u) => UserProfile.fromJson(u as Map<String, dynamic>)).toList();
  }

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

  Future<List<TeamSummary>> listTeams() async {
    final res = await apiClient.get(ApiEndpoints.teams, queryParameters: {'page_size': 100});
    final raw = res['data'] as List<dynamic>? ?? const [];
    return raw.map((t) => TeamSummary.fromJson(t as Map<String, dynamic>)).toList();
  }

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
