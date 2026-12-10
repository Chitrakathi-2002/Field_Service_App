import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/presentation/teams_management_screen.dart';
import '../features/admin/presentation/users_management_screen.dart';
import '../features/auth/application/auth_notifier.dart';
import '../features/auth/data/auth_models.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/complaints/presentation/complaints_screen.dart';
import '../features/customers/data/customer_models.dart';
import '../features/customers/presentation/add_edit_customer_screen.dart';
import '../features/customers/presentation/customer_profile_screen.dart';
import '../features/customers/presentation/customers_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/expenses/presentation/expense_claims_screen.dart';
import '../features/invoices_payments/presentation/invoices_list_screen.dart';
import '../features/invoices_payments/presentation/payments_screen.dart';
import '../features/leads/presentation/lead_pipeline_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/team/presentation/my_team_screen.dart';
import '../features/visits/presentation/journey_plan_screen.dart';
import '../features/visits/presentation/log_visit_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (BuildContext context, GoRouterState state) {
      if (authState.isLoading && !authState.hasValue) {
        return null;
      }
      final user = authState.value;
      final isLoggedIn = user != null;
      final loc = state.matchedLocation;

      if (!isLoggedIn && loc != '/login') return '/login';
      if (isLoggedIn && loc == '/login') return '/dashboard';

      if (isLoggedIn && user.role != UserRole.salesAdministrator) {
        if (loc == '/users' || loc == '/teams') return '/dashboard';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/dashboard', builder: (_, _) => const DashboardScreen()),
      GoRoute(path: '/users', builder: (_, _) => const UsersManagementScreen()),
      GoRoute(path: '/teams', builder: (_, _) => const TeamsManagementScreen()),
      GoRoute(path: '/my-team', builder: (_, _) => const MyTeamScreen()),
      GoRoute(path: '/customers', builder: (_, _) => const CustomersScreen()),
      GoRoute(path: '/customers/new', builder: (_, _) => const AddEditCustomerScreen()),
      GoRoute(
        path: '/customers/detail',
        builder: (_, state) => CustomerProfileScreen(customer: state.extra! as CustomerModel),
      ),
      GoRoute(
        path: '/customers/edit',
        builder: (_, state) => AddEditCustomerScreen(existing: state.extra! as CustomerModel),
      ),
      GoRoute(path: '/visits', builder: (_, _) => const JourneyPlanScreen()),
      GoRoute(
        path: '/visits/log',
        builder: (_, state) => LogVisitScreen(customer: state.extra! as CustomerModel),
      ),
      GoRoute(path: '/leads', builder: (_, _) => const LeadPipelineScreen()),
      GoRoute(path: '/invoices', builder: (_, _) => const InvoicesListScreen()),
      GoRoute(path: '/payments', builder: (_, _) => const PaymentsScreen()),
      GoRoute(path: '/expenses', builder: (_, _) => const ExpenseClaimsScreen()),
      GoRoute(path: '/complaints', builder: (_, _) => const ComplaintsScreen()),
      GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
    ],
  );
});
