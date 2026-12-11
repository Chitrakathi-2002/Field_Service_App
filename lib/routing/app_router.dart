import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/presentation/assign_supervisor_screen.dart';
import '../features/admin/presentation/field_sales_executives_screen.dart';
import '../features/admin/presentation/sales_supervisors_screen.dart';
import '../features/auth/application/auth_notifier.dart';
import '../features/auth/data/auth_models.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/registration_screen.dart';
import '../features/customers/presentation/add_customer_screen.dart';
import '../features/customers/presentation/my_customers_screen.dart';
import '../features/dashboard/presentation/admin_dashboard_screen.dart';
import '../features/dashboard/presentation/executive_dashboard_screen.dart';
import '../features/dashboard/presentation/supervisor_dashboard_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/team/presentation/my_team_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (BuildContext context, GoRouterState state) {
      if (authState.isLoading && !authState.hasValue) {
        return null;
      }
      final user = authState.value;
      final isLoggedIn = user != null;
      final loc = state.matchedLocation;
      const publicRoutes = {'/', '/login', '/register'};

      if (!isLoggedIn && !publicRoutes.contains(loc)) {
        return '/login';
      }
      if (isLoggedIn && publicRoutes.contains(loc)) {
        return user.role.dashboardRoute;
      }
      if (isLoggedIn) {
        if (loc.startsWith('/admin') && user.role != UserRole.salesAdministrator) {
          return user.role.dashboardRoute;
        }
        if (loc.startsWith('/supervisor') && user.role != UserRole.salesSupervisor) {
          return user.role.dashboardRoute;
        }
        if (loc.startsWith('/executive') && user.role != UserRole.fieldSalesExecutive) {
          return user.role.dashboardRoute;
        }
      }
      return null;
    },
    routes: [
      // Public
      GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegistrationScreen()),

      // Sales Administrator
      GoRoute(path: '/admin/dashboard', builder: (_, _) => const AdminDashboardScreen()),
      GoRoute(path: '/admin/supervisors', builder: (_, _) => const SalesSupervisorsScreen()),
      GoRoute(path: '/admin/executives', builder: (_, _) => const FieldSalesExecutivesScreen()),
      GoRoute(
        path: '/admin/assign-supervisor',
        builder: (_, state) => AssignSupervisorScreen(
          preselectedExecutiveId: state.extra as String?,
        ),
      ),

      // Sales Supervisor
      GoRoute(
        path: '/supervisor/dashboard',
        builder: (_, _) => const SupervisorDashboardScreen(),
      ),
      GoRoute(path: '/supervisor/my-team', builder: (_, _) => const MyTeamScreen()),

      // Field Sales Executive
      GoRoute(path: '/executive/dashboard', builder: (_, _) => const ExecutiveDashboardScreen()),
      GoRoute(path: '/executive/customers', builder: (_, _) => const MyCustomersScreen()),
      GoRoute(path: '/executive/customers/add', builder: (_, _) => const AddCustomerScreen()),

      // Shared Authenticated Profile
      GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
    ],
  );
});
