class ApiEndpoints {
  const ApiEndpoints._();

  static const String health = '/health';
  static const String login = '/auth/login';
  static const String refresh = '/auth/refresh';
  static const String me = '/auth/me';
  static const String changePassword = '/auth/change-password';
  static const String register = '/auth/register';
  static const String logout = '/auth/logout';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';

  static const String dashboard = '/dashboard';
  static const String users = '/users';
  static String userById(String id) => '/users/$id';
  static String approveUser(String id) => '/users/$id/approve';
  static String rejectUser(String id) => '/users/$id/reject';

  static const String teams = '/teams';
  static const String myTeam = '/teams/my-team';
  static const String territories = '/teams/territories';
  static String teamById(String id) => '/teams/$id';
  static String assignTeamMember(String teamId) => '/teams/$teamId/members';
  static String removeTeamMember(String teamId, String userId) => '/teams/$teamId/members/$userId';
  static const String myTeams = '/teams/my-teams';

  static const String products = '/products';
  static const String customers = '/customers';
  static String customerById(String id) => '/customers/$id';
  static String archiveCustomer(String id) => '/customers/$id/archive';
  static String restoreCustomer(String id) => '/customers/$id/restore';

  static const String visits = '/visits';
  static String visitStatus(String id) => '/visits/$id/status';
  static const String followUps = '/follow-ups';

  static const String leads = '/leads';
  static String leadStatus(String id) => '/leads/$id/status';
  static const String sampleTrials = '/sample-trials';

  static const String invoices = '/invoices';
  static const String payments = '/payments';
  static String collectPayment(String id) => '/payments/$id/collect';

  static const String expenses = '/expenses';
  static String decideExpense(String id) => '/expenses/$id/decide';

  static const String complaints = '/complaints';
  static String complaintStatus(String id) => '/complaints/$id/status';
  static String complaintComments(String id) => '/complaints/$id/comments';
}
