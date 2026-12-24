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

enum UserStatus {
  pending('pending'),
  active('active'),
  rejected('rejected');

  final String apiValue;
  const UserStatus(this.apiValue);

  static UserStatus fromApi(String? value) =>
      UserStatus.values.firstWhere((s) => s.apiValue == value, orElse: () => UserStatus.active);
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
  final UserStatus status;
  final DateTime? createdAt;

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
    this.status = UserStatus.active,
    this.createdAt,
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
      status: UserStatus.fromApi(json['status']?.toString()),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

class AuthSession {
  final String accessToken;
  final String refreshToken;
  final UserProfile user;

  const AuthSession({required this.accessToken, required this.refreshToken, required this.user});

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      user: UserProfile.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}
