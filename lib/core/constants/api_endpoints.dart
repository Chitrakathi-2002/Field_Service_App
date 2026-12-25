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
  static const String people = '/teams/people';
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

  // ------------------------------------------------------------ premium features
  static String leadById(String id) => '/leads/$id';
  static String completeFollowUp(String id) => '/follow-ups/$id/complete';

  static const String customerDuplicates = '/customers/duplicates';
  static const String duplicateGroups = '/customers/duplicate-groups';
  static String mergeCustomer(String sourceId, String targetId) =>
      '/customers/$sourceId/merge-into/$targetId';

  static const String trackingStatus = '/tracking/status';
  static const String trackingConsent = '/tracking/consent';
  static const String trackingGeofences = '/tracking/geofences';
  static const String trackingEvents = '/tracking/events';
  static const String locationBatch = '/locations/batch';
  static const String locationsLive = '/locations/live';
  static const String locationHistory = '/locations/history';
  static const String checkIn = '/attendance/check-in';
  static const String checkOut = '/attendance/check-out';
  static const String markLeave = '/attendance/leave';
  static const String attendance = '/attendance';

  static const String targets = '/targets';
  static String targetById(String id) => '/targets/$id';
  static String targetRevisions(String id) => '/targets/$id/revisions';
  static String splitTarget(String id) => '/targets/$id/split';
  static const String copyTargets = '/targets/copy-previous';

  static const String analyticsKpis = '/analytics/kpis';
  static const String analyticsLeaderboard = '/analytics/leaderboard';
  static const String analyticsTeams = '/analytics/teams';
  static const String analyticsMembers = '/analytics/members';
  static const String analyticsFunnel = '/analytics/funnel';
  static const String analyticsTrend = '/analytics/trend';
  static const String analyticsAgeing = '/analytics/ageing';
  static const String analyticsCities = '/analytics/cities';
  static const String forecast = '/forecast';

  static const String alerts = '/alerts';
  static String acknowledgeAlert(String id) => '/alerts/$id/acknowledge';

  static const String notifications = '/notifications';
  static String readNotification(String id) => '/notifications/$id/read';
  static const String readAllNotifications = '/notifications/read-all';
  static const String notificationPreferences = '/notifications/preferences';
  static const String devices = '/devices';
  static String deviceByToken(String token) => '/devices/${Uri.encodeComponent(token)}';

  static const String reports = '/reports';
  static String reportFile(String key) => '/reports/$key';
  static String invoicePdf(String id) => '/invoices/$id/pdf';

  static const String workReports = '/work-reports';
  static const String workReportSummary = '/work-reports/summary';
  static String workReport(String userId, String day) => '/work-reports/$userId/day/$day';
  static String reviewWorkReport(String id) => '/work-reports/$id/review';

  static const String audit = '/audit';
  static const String auditActions = '/audit/actions';
  static const String auditExport = '/audit/export';
  static String entityHistory(String type, String id) => '/audit/entity/$type/$id';
  static const String settings = '/settings';
  static const String holidays = '/holidays';
  static String holidayById(String id) => '/holidays/$id';
  static const String automationTasks = '/automation/tasks';
  static String runAutomation(String task) => '/automation/run/$task';
}
