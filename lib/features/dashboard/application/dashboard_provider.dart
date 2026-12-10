import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../data/dashboard_repository.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => DashboardRepository(apiClient: ref.watch(apiClientProvider)),
);

final dashboardDataProvider = FutureProvider.autoDispose<DashboardData>((ref) async {
  return ref.read(dashboardRepositoryProvider).fetchDashboard();
});
