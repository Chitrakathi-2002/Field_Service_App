import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../data/team_repository.dart';

class MyTeamScreen extends ConsumerWidget {
  const MyTeamScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teamAsync = ref.watch(myTeamProvider);

    return MainShellLayout(
      title: 'My Team',
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(myTeamProvider.future),
        child: teamAsync.when(
          skipLoadingOnRefresh: true,
          loading: () => const FsSkeletonList(count: 4),
          // A 404 here means "not assigned to a team yet", which is a normal state, not a fault.
          error: (err, _) => FsScrollableFill(
            child: err is ApiException && err.statusCode == 404
                ? FsEmptyState(
                    icon: Icons.groups_outlined,
                    title: 'No team assigned yet',
                    message: describeError(
                      err,
                      fallback: 'An administrator will add you to a team.',
                    ),
                  )
                : FsErrorState(
                    title: "Couldn't load your team",
                    message: describeError(err),
                    onRetry: () => ref.invalidate(myTeamProvider),
                  ),
          ),
          data: (team) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: fsListPadding(context),
            children: [
              FsCard(
                child: Row(
                  children: [
                    const FsIconBadge(icon: Icons.groups, size: 48),
                    const SizedBox(width: AppSpacing.md + 2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(team.name, style: AppTextStyles.titleLarge),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${team.memberCount} team members',
                            style: AppTextStyles.bodySecondary,
                          ),
                        ],
                      ),
                    ),
                    FsStatusBadge(
                      label: team.isActive ? 'Active' : 'Inactive',
                      tone: team.isActive ? FsTone.success : FsTone.neutral,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const FsSectionHeader('Team members'),
              if (team.members.isEmpty)
                const FsCard(
                  child: FsEmptyState(
                    icon: Icons.person_add_alt_outlined,
                    title: 'No members yet',
                    message: 'Executives assigned to this team appear here.',
                  ),
                ),
              for (final member in team.members) ...[
                FsListCard(
                  leading: FsAvatar(name: member.name, radius: 20),
                  title: member.name,
                  subtitle: '${member.role.displayName} • ${member.mobile}',
                ),
                const SizedBox(height: AppSpacing.sm + 2),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
