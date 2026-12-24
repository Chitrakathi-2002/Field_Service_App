import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/paging.dart';
import '../../../core/providers/core_providers.dart';
import '../../auth/data/auth_models.dart';
import '../data/admin_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(apiClient: ref.watch(apiClientProvider)),
);

/// Approved (active or deactivated) accounts, a page at a time. Pending and rejected requests
/// are listed apart.
final adminUsersPageProvider = FutureProvider.autoDispose.family<PagedList<UserProfile>, PageQuery>(
  (ref, query) => ref.read(adminRepositoryProvider).usersPage(query, status: UserStatus.active),
);

final adminPendingUsersProvider = FutureProvider.autoDispose
    .family<PagedList<UserProfile>, PageQuery>(
      (ref, query) =>
          ref.read(adminRepositoryProvider).usersPage(query, status: UserStatus.pending),
    );

final adminTeamsPageProvider = FutureProvider.autoDispose.family<PagedList<TeamSummary>, PageQuery>(
  (ref, query) => ref.read(adminRepositoryProvider).teamsPage(query),
);

/// All approved accounts and all teams, for the dropdowns in dialogs.
final adminUsersProvider = FutureProvider.autoDispose<List<UserProfile>>(
  (ref) => ref.read(adminRepositoryProvider).listUsers(),
);

final adminTeamsProvider = FutureProvider.autoDispose<List<TeamSummary>>(
  (ref) => ref.read(adminRepositoryProvider).listTeams(),
);

/// Call after a change to users or teams: memberships show on both.
void refreshUsersAndTeams(WidgetRef ref) {
  ref.invalidate(adminUsersPageProvider);
  ref.invalidate(adminPendingUsersProvider);
  ref.invalidate(adminTeamsPageProvider);
  ref.invalidate(adminUsersProvider);
  ref.invalidate(adminTeamsProvider);
}
