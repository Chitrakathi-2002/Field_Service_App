import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../data/dashboard_repository.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository(ref.watch(apiClientProvider));
});

final adminDashboardProvider = FutureProvider.autoDispose<AdminDashboardData>((ref) async {
  return ref.watch(dashboardRepositoryProvider).getAdminDashboard();
});

final supervisorDashboardProvider =
    FutureProvider.autoDispose<SupervisorDashboardData>((ref) async {
  return ref.watch(dashboardRepositoryProvider).getSupervisorDashboard();
});

final executiveDashboardProvider = FutureProvider.autoDispose<ExecutiveDashboardData>((ref) async {
  return ref.watch(dashboardRepositoryProvider).getExecutiveDashboard();
});
