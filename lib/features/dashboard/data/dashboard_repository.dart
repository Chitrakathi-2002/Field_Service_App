import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../auth/data/auth_models.dart';

class AdminDashboardData {
  final int totalSupervisors;
  final int totalExecutives;
  final int totalCustomers;
  final int assignedExecutives;
  final int unassignedExecutives;

  const AdminDashboardData({
    required this.totalSupervisors,
    required this.totalExecutives,
    required this.totalCustomers,
    required this.assignedExecutives,
    required this.unassignedExecutives,
  });

  factory AdminDashboardData.fromJson(Map<String, dynamic> json) {
    return AdminDashboardData(
      totalSupervisors: json['total_supervisors'] as int? ?? 0,
      totalExecutives: json['total_executives'] as int? ?? 0,
      totalCustomers: json['total_customers'] as int? ?? 0,
      assignedExecutives: json['assigned_executives'] as int? ?? 0,
      unassignedExecutives: json['unassigned_executives'] as int? ?? 0,
    );
  }
}

class SupervisorDashboardData {
  final int totalAssignedExecutives;
  final int totalTeamCustomers;
  final int activeTeamMembers;
  final int inactiveOrPendingTeamMembers;

  const SupervisorDashboardData({
    required this.totalAssignedExecutives,
    required this.totalTeamCustomers,
    required this.activeTeamMembers,
    required this.inactiveOrPendingTeamMembers,
  });

  factory SupervisorDashboardData.fromJson(Map<String, dynamic> json) {
    return SupervisorDashboardData(
      totalAssignedExecutives: json['total_assigned_executives'] as int? ?? 0,
      totalTeamCustomers: json['total_team_customers'] as int? ?? 0,
      activeTeamMembers: json['active_team_members'] as int? ?? 0,
      inactiveOrPendingTeamMembers: json['inactive_or_pending_team_members'] as int? ?? 0,
    );
  }
}

class ExecutiveDashboardData {
  final int myTotalCustomers;
  final SupervisorBrief? assignedSupervisor;
  final UserProfile accountInfo;

  const ExecutiveDashboardData({
    required this.myTotalCustomers,
    required this.assignedSupervisor,
    required this.accountInfo,
  });

  factory ExecutiveDashboardData.fromJson(Map<String, dynamic> json) {
    final supJson = json['assigned_supervisor'] as Map<String, dynamic>?;
    return ExecutiveDashboardData(
      myTotalCustomers: json['my_total_customers'] as int? ?? 0,
      assignedSupervisor: supJson != null ? SupervisorBrief.fromJson(supJson) : null,
      accountInfo: UserProfile.fromJson(json['account_info'] as Map<String, dynamic>),
    );
  }
}

class DashboardRepository {
  final ApiClient apiClient;

  DashboardRepository(this.apiClient);

  Future<AdminDashboardData> getAdminDashboard() async {
    final res = await apiClient.get(ApiEndpoints.adminDashboard);
    return AdminDashboardData.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<SupervisorDashboardData> getSupervisorDashboard() async {
    final res = await apiClient.get(ApiEndpoints.supervisorDashboard);
    return SupervisorDashboardData.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<ExecutiveDashboardData> getExecutiveDashboard() async {
    final res = await apiClient.get(ApiEndpoints.executiveDashboard);
    return ExecutiveDashboardData.fromJson(res['data'] as Map<String, dynamic>);
  }
}
