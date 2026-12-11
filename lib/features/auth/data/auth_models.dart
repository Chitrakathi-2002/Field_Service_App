enum UserRole {
  salesAdministrator('SALES_ADMINISTRATOR', 'Sales Administrator', '/admin/dashboard'),
  salesSupervisor('SALES_SUPERVISOR', 'Sales Supervisor', '/supervisor/dashboard'),
  fieldSalesExecutive('FIELD_SALES_EXECUTIVE', 'Field Sales Executive', '/executive/dashboard');

  final String apiValue;
  final String displayName;
  final String dashboardRoute;

  const UserRole(this.apiValue, this.displayName, this.dashboardRoute);

  static UserRole fromApi(String? value) {
    return UserRole.values.firstWhere(
      (r) => r.apiValue == value,
      orElse: () => UserRole.fieldSalesExecutive,
    );
  }
}

class SupervisorBrief {
  final String id;
  final String fullName;
  final String email;
  final String mobileNumber;

  const SupervisorBrief({
    required this.id,
    required this.fullName,
    required this.email,
    required this.mobileNumber,
  });

  factory SupervisorBrief.fromJson(Map<String, dynamic> json) {
    return SupervisorBrief(
      id: json['id'].toString(),
      fullName: json['full_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      mobileNumber: json['mobile_number']?.toString() ?? '',
    );
  }
}

class UserProfile {
  final String id;
  final String fullName;
  final String email;
  final String mobileNumber;
  final UserRole role;
  final String accountStatus;
  final SupervisorBrief? assignedSupervisor;

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.mobileNumber,
    required this.role,
    required this.accountStatus,
    this.assignedSupervisor,
  });

  String get name => fullName;
  bool get isActive => accountStatus == 'ACTIVE';

  factory UserProfile.fromJson(
    Map<String, dynamic> json, {
    SupervisorBrief? assignedSupervisor,
  }) {
    return UserProfile(
      id: json['id'].toString(),
      fullName: json['full_name']?.toString() ?? 'User',
      email: json['email']?.toString() ?? '',
      mobileNumber: json['mobile_number']?.toString() ?? '',
      role: UserRole.fromApi(json['role']?.toString()),
      accountStatus: json['account_status']?.toString() ?? 'ACTIVE',
      assignedSupervisor: assignedSupervisor,
    );
  }
}

class AuthSession {
  final String accessToken;
  final String refreshToken;
  final UserProfile user;

  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      user: UserProfile.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}
