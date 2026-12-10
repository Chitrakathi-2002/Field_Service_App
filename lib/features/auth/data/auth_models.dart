enum UserRole {
  salesAdministrator('sales_administrator', 'Sales Administrator'),
  salesSupervisor('sales_supervisor', 'Sales Supervisor'),
  fieldSalesExecutive('field_sales_executive', 'Field Sales Executive');

  final String apiValue;
  final String displayName;

  const UserRole(this.apiValue, this.displayName);

  static UserRole fromApi(String? value) {
    return UserRole.values.firstWhere(
      (r) => r.apiValue == value,
      orElse: () => UserRole.fieldSalesExecutive,
    );
  }
}

class UserProfile {
  final String id;
  final String name;
  final String email;
  final String mobile;
  final UserRole role;
  final String? territoryId;
  final String? teamId;
  final String? region;
  final bool isActive;

  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.mobile,
    required this.role,
    this.territoryId,
    this.teamId,
    this.region,
    required this.isActive,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'].toString(),
      name: json['name']?.toString() ?? 'User',
      email: json['email']?.toString() ?? '',
      mobile: json['mobile']?.toString() ?? '',
      role: UserRole.fromApi(json['role']?.toString()),
      territoryId: json['territory_id']?.toString(),
      teamId: json['team_id']?.toString(),
      region: json['region']?.toString(),
      isActive: json['is_active'] as bool? ?? true,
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
