import '../core/network/json.dart';

/// Every address in the app. Kept apart from the router, so a screen can link to another page
/// without importing all of them.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const welcome = '/welcome';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';

  static const dashboard = '/dashboard';
  static const profile = '/profile';
  static const notifications = '/notifications';

  static const customers = '/customers';
  static const newCustomer = '/customers/new';
  static String customer(String id) => '/customers/$id';
  static String editCustomer(String id) => '/customers/$id/edit';
  static String logVisit(String customerId) => '/customers/$customerId/visit';

  static const leads = '/leads';
  static const visits = '/visits';
  static const invoices = '/invoices';
  static const payments = '/payments';
  static const expenses = '/expenses';
  static const complaints = '/complaints';

  static const myTeam = '/my-team';
  static const liveMap = '/live-map';
  static const analytics = '/analytics';
  static const targets = '/targets';
  static const alerts = '/alerts';
  static const reports = '/reports';

  static const users = '/users';
  static const teams = '/teams';
  static const audit = '/admin/audit';
  static const settings = '/admin/settings';
  static const duplicates = '/admin/duplicates';

  static const workReports = '/work-reports';

  /// One person's days (`/work-reports?user_id=..`), or everyone's reports of one day.
  static String workReportsFor({String? userId, DateTime? day}) => Uri(
    path: workReports,
    queryParameters: {'user_id': ?userId, if (day != null) 'date': isoDate(day)},
  ).toString();
  static String workReport(String userId, DateTime day) =>
      '$workReports/$userId/day/${isoDate(day)}';

  static const locationHistory = '/location-history';

  /// A person's route on a day (`/location-history?user_id=..&date=yyyy-mm-dd`).
  static String locationHistoryFor({String? userId, DateTime? day}) => Uri(
    path: locationHistory,
    queryParameters: {'user_id': ?userId, if (day != null) 'date': isoDate(day)},
  ).toString();

  /// Reachable without signing in.
  static const public = {welcome, login, register, forgotPassword, resetPassword};

  /// Signed-in users are bounced from these to the dashboard. Reset stays reachable so a link
  /// from email works even on a device where someone is signed in.
  static const signedOutOnly = {welcome, login, register, forgotPassword};

  static const adminOnly = {users, teams, audit, settings, duplicates};

  /// Supervisors and administrators only (executives see their own data elsewhere).
  static const managersOnly = {liveMap};
}
