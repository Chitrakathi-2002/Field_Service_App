import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/presentation/audit_screen.dart';
import '../features/admin/presentation/duplicates_screen.dart';
import '../features/admin/presentation/system_settings_screen.dart';
import '../features/admin/presentation/teams_management_screen.dart';
import '../features/admin/presentation/users_management_screen.dart';
import '../features/alerts/presentation/alerts_screen.dart';
import '../features/analytics/presentation/analytics_screen.dart';
import '../features/auth/application/auth_notifier.dart';
import '../features/auth/data/auth_models.dart';
import '../features/auth/presentation/forgot_password_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/auth/presentation/reset_password_screen.dart';
import '../features/complaints/presentation/complaints_screen.dart';
import '../features/customers/data/customer_models.dart';
import '../features/customers/presentation/add_edit_customer_screen.dart';
import '../features/customers/presentation/customer_loader.dart';
import '../features/customers/presentation/customer_profile_screen.dart';
import '../features/customers/presentation/customers_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/expenses/presentation/expense_claims_screen.dart';
import '../features/invoices_payments/presentation/invoices_list_screen.dart';
import '../features/invoices_payments/presentation/payments_screen.dart';
import '../features/leads/presentation/lead_pipeline_screen.dart';
import '../features/notifications/presentation/notifications_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/public/application/splash_controller.dart';
import '../features/public/presentation/splash_screen.dart';
import '../features/public/presentation/welcome_screen.dart';
import '../features/targets/presentation/targets_screen.dart';
import '../features/team/presentation/my_team_screen.dart';
import '../features/tracking/presentation/live_map_screen.dart';
import '../features/tracking/presentation/location_history_screen.dart';
import '../features/visits/presentation/journey_plan_screen.dart';
import '../features/visits/presentation/log_visit_screen.dart';

abstract final class AppRoutes {
  static const splash = '/splash';
  static const welcome = '/welcome';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';
  static const dashboard = '/dashboard';

  static String customer(String id) => '/customers/$id';
  static String editCustomer(String id) => '/customers/$id/edit';
  static String logVisit(String customerId) => '/customers/$customerId/visit';
  static const notifications = '/notifications';
  static const locationHistory = '/location-history';

  /// A person's route on a day (`/location-history?user_id=..&date=yyyy-mm-dd`).
  static String locationHistoryFor({String? userId, DateTime? day}) => Uri(
    path: locationHistory,
    queryParameters: {
      'user_id': ?userId,
      if (day != null)
        'date': '${day.year}-${day.month.toString().padLeft(2, '0')}-'
            '${day.day.toString().padLeft(2, '0')}',
    },
  ).toString();

  /// Reachable without signing in.
  static const public = {welcome, login, register, forgotPassword, resetPassword};

  /// Signed-in users are bounced from these to the dashboard. Reset stays reachable so a link
  /// from email works even on a device where someone is signed in.
  static const signedOutOnly = {welcome, login, register, forgotPassword};

  static const adminOnly = {
    '/users',
    '/teams',
    '/admin/audit',
    '/admin/settings',
    '/admin/duplicates',
  };

  /// Supervisors and administrators only (executives see their own data elsewhere).
  static const managersOnly = {'/live-map'};
}

/// Pings GoRouter whenever auth state changes, so redirects re-run without rebuilding the router
/// (rebuilding it would reset the navigation stack).
class _AuthRefresh extends ChangeNotifier {
  void ping() => notifyListeners();
}

/// Pure redirect policy, kept separate so it can be unit-tested.
String? resolveRedirect({
  required AsyncValue<UserProfile?> auth,
  required Uri uri,
  required String matchedLocation,
  bool splashDone = true,
}) {
  final loc = matchedLocation;
  final starting = !splashDone || (auth.isLoading && !auth.hasValue && !auth.hasError);
  if (starting) {
    if (loc == AppRoutes.splash) return null;
    return Uri(path: AppRoutes.splash, queryParameters: {'from': uri.toString()}).toString();
  }

  final user = auth.value;
  if (user == null) {
    if (loc == AppRoutes.splash) {
      // Keep links that work signed out, above all the password-reset link from an email.
      final from = Uri.tryParse(uri.queryParameters['from'] ?? '');
      return from != null && !from.hasAuthority && AppRoutes.public.contains(from.path)
          ? from.toString()
          : AppRoutes.welcome;
    }
    return AppRoutes.public.contains(loc) ? null : AppRoutes.login;
  }

  if (loc == AppRoutes.splash) {
    final from = uri.queryParameters['from'];
    final safe = from != null && from.startsWith('/') && !from.startsWith('//');
    return safe && from != AppRoutes.splash ? from : AppRoutes.dashboard;
  }
  if (AppRoutes.signedOutOnly.contains(loc)) return AppRoutes.dashboard;
  if (user.role != UserRole.salesAdministrator && AppRoutes.adminOnly.contains(loc)) {
    return AppRoutes.dashboard;
  }
  if (user.role == UserRole.fieldSalesExecutive && AppRoutes.managersOnly.contains(loc)) {
    return AppRoutes.dashboard;
  }
  return null;
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefresh();
  ref.listen(authProvider, (_, _) => refresh.ping());
  ref.listen(splashDoneProvider, (_, _) => refresh.ping());

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) => resolveRedirect(
      auth: ref.read(authProvider),
      uri: state.uri,
      matchedLocation: state.matchedLocation,
      splashDone: ref.read(splashDoneProvider),
    ),
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: AppRoutes.welcome, builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(path: AppRoutes.register, builder: (_, _) => const RegisterScreen()),
      GoRoute(path: AppRoutes.forgotPassword, builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(
        path: AppRoutes.resetPassword,
        builder: (_, state) =>
            ResetPasswordScreen(initialToken: state.uri.queryParameters['token']),
      ),
      GoRoute(path: AppRoutes.dashboard, builder: (_, _) => const DashboardScreen()),
      GoRoute(path: '/users', builder: (_, _) => const UsersManagementScreen()),
      GoRoute(path: '/teams', builder: (_, _) => const TeamsManagementScreen()),
      GoRoute(path: '/my-team', builder: (_, _) => const MyTeamScreen()),
      // Reminders sent before 23 Dec 2026 link to the old address.
      GoRoute(path: '/team', redirect: (_, _) => '/my-team'),
      GoRoute(
        path: '/customers',
        builder: (_, _) => const CustomersScreen(),
        // Nested, so a page opened from a link or a browser refresh has the list to go back to.
        routes: [
          // Must precede ':id'.
          GoRoute(path: 'new', builder: (_, _) => const AddEditCustomerScreen()),
          GoRoute(
            path: ':id',
            builder: (_, state) => CustomerLoader(
              id: state.pathParameters['id']!,
              initial: state.extra is CustomerModel ? state.extra! as CustomerModel : null,
              builder: (c) => CustomerProfileScreen(customer: c),
            ),
            routes: [
              GoRoute(
                path: 'edit',
                builder: (_, state) => CustomerLoader(
                  id: state.pathParameters['id']!,
                  initial: state.extra is CustomerModel ? state.extra! as CustomerModel : null,
                  builder: (c) => AddEditCustomerScreen(existing: c),
                ),
              ),
              GoRoute(
                path: 'visit',
                builder: (_, state) => CustomerLoader(
                  id: state.pathParameters['id']!,
                  initial: state.extra is CustomerModel ? state.extra! as CustomerModel : null,
                  builder: (c) => LogVisitScreen(customer: c),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(path: '/visits', builder: (_, _) => const JourneyPlanScreen()),
      GoRoute(path: '/leads', builder: (_, _) => const LeadPipelineScreen()),
      GoRoute(path: '/invoices', builder: (_, _) => const InvoicesListScreen()),
      GoRoute(path: '/payments', builder: (_, _) => const PaymentsScreen()),
      GoRoute(path: '/expenses', builder: (_, _) => const ExpenseClaimsScreen()),
      GoRoute(path: '/complaints', builder: (_, _) => const ComplaintsScreen()),
      GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
      GoRoute(path: AppRoutes.notifications, builder: (_, _) => const NotificationsScreen()),
      GoRoute(
        path: AppRoutes.locationHistory,
        builder: (_, state) => LocationHistoryScreen(
          userId: state.uri.queryParameters['user_id'],
          day: DateTime.tryParse(state.uri.queryParameters['date'] ?? ''),
        ),
      ),
      GoRoute(path: '/live-map', builder: (_, _) => const LiveMapScreen()),
      GoRoute(path: '/analytics', builder: (_, _) => const AnalyticsScreen()),
      GoRoute(path: '/targets', builder: (_, _) => const TargetsScreen()),
      GoRoute(path: '/alerts', builder: (_, _) => const AlertsScreen()),
      GoRoute(path: '/admin/audit', builder: (_, _) => const AuditScreen()),
      GoRoute(path: '/admin/settings', builder: (_, _) => const SystemSettingsScreen()),
      GoRoute(path: '/admin/duplicates', builder: (_, _) => const DuplicatesScreen()),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
