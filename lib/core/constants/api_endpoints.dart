class ApiEndpoints {
  const ApiEndpoints._();

  static const String health = '/health';
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String changePassword = '/auth/change-password';

  static const String adminDashboard = '/dashboard/admin';
  static const String supervisorDashboard = '/dashboard/supervisor';
  static const String executiveDashboard = '/dashboard/executive';

  static const String adminSupervisors = '/admin/supervisors';
  static const String adminExecutives = '/admin/executives';
  static const String adminAssignments = '/admin/assignments';

  static const String supervisorMyTeam = '/supervisor/my-team';

  static const String customers = '/customers';
  static const String myCustomers = '/customers/my';
}
