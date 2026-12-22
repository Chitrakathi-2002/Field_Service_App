import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../auth/data/auth_models.dart';
import '../data/admin_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(apiClient: ref.watch(apiClientProvider)),
);

/// Approved (active or deactivated) accounts. Pending and rejected requests are listed apart.
final adminUsersProvider = FutureProvider.autoDispose<List<UserProfile>>((ref) async {
  return ref.read(adminRepositoryProvider).listUsers(status: UserStatus.active);
});

final adminPendingUsersProvider = FutureProvider.autoDispose<List<UserProfile>>((ref) async {
  return ref.read(adminRepositoryProvider).listUsers(status: UserStatus.pending);
});

final adminTeamsProvider = FutureProvider.autoDispose<List<TeamSummary>>((ref) async {
  return ref.read(adminRepositoryProvider).listTeams();
});
