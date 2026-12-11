import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../data/admin_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(ref.watch(apiClientProvider));
});

final adminSupervisorsProvider = FutureProvider.autoDispose<List<SupervisorListItem>>((ref) async {
  return ref.watch(adminRepositoryProvider).listSupervisors();
});

final adminExecutivesProvider = FutureProvider.autoDispose<List<ExecutiveListItem>>((ref) async {
  return ref.watch(adminRepositoryProvider).listExecutives();
});
