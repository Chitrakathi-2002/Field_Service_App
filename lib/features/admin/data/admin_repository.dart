import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';

class SupervisorListItem {
  final String id;
  final String fullName;
  final String email;
  final String mobileNumber;
  final String accountStatus;
  final int assignedExecutivesCount;
  final int teamCustomersCount;

  const SupervisorListItem({
    required this.id,
    required this.fullName,
    required this.email,
    required this.mobileNumber,
    required this.accountStatus,
    required this.assignedExecutivesCount,
    required this.teamCustomersCount,
  });

  factory SupervisorListItem.fromJson(Map<String, dynamic> json) {
    return SupervisorListItem(
      id: json['id'].toString(),
      fullName: json['full_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      mobileNumber: json['mobile_number']?.toString() ?? '',
      accountStatus: json['account_status']?.toString() ?? 'ACTIVE',
      assignedExecutivesCount: json['assigned_executives_count'] as int? ?? 0,
      teamCustomersCount: json['team_customers_count'] as int? ?? 0,
    );
  }
}

class ExecutiveListItem {
  final String id;
  final String fullName;
  final String email;
  final String mobileNumber;
  final String accountStatus;
  final String? assignedSupervisorId;
  final String? assignedSupervisorName;
  final int totalCustomersAdded;

  const ExecutiveListItem({
    required this.id,
    required this.fullName,
    required this.email,
    required this.mobileNumber,
    required this.accountStatus,
    this.assignedSupervisorId,
    this.assignedSupervisorName,
    required this.totalCustomersAdded,
  });

  factory ExecutiveListItem.fromJson(Map<String, dynamic> json) {
    return ExecutiveListItem(
      id: json['id'].toString(),
      fullName: json['full_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      mobileNumber: json['mobile_number']?.toString() ?? '',
      accountStatus: json['account_status']?.toString() ?? 'ACTIVE',
      assignedSupervisorId: json['assigned_supervisor_id']?.toString(),
      assignedSupervisorName: json['assigned_supervisor_name']?.toString(),
      totalCustomersAdded: json['total_customers_added'] as int? ?? 0,
    );
  }
}

class AdminRepository {
  final ApiClient apiClient;

  AdminRepository(this.apiClient);

  Future<List<SupervisorListItem>> listSupervisors() async {
    final res = await apiClient.get(
      ApiEndpoints.adminSupervisors,
      queryParameters: {'page_size': 100},
    );
    final list = res['data'] as List<dynamic>? ?? [];
    return list.map((e) => SupervisorListItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<ExecutiveListItem>> listExecutives() async {
    final res = await apiClient.get(
      ApiEndpoints.adminExecutives,
      queryParameters: {'page_size': 100},
    );
    final list = res['data'] as List<dynamic>? ?? [];
    return list.map((e) => ExecutiveListItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> assignExecutiveToSupervisor({
    required String executiveId,
    required String supervisorId,
  }) async {
    await apiClient.post(
      ApiEndpoints.adminAssignments,
      data: {
        'executive_id': executiveId,
        'supervisor_id': supervisorId,
      },
    );
  }
}
