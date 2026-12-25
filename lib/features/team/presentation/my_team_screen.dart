import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_live_refresh.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_pager.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../../routing/app_routes.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_models.dart';
import '../data/team_repository.dart';

class MyTeamScreen extends ConsumerWidget {
  const MyTeamScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MainShellLayout(
      title: 'My Team',
      body: FsLiveRefresh(
        onRefresh: () => ref.invalidate(myTeamsProvider),
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(myTeamsProvider.future),
          child: FsAsyncView<List<TeamDetail>>(
            value: ref.watch(myTeamsProvider),
            what: 'your team',
            onRetry: () => ref.invalidate(myTeamsProvider),
            loading: const FsSkeletonList(count: 4),
            isEmpty: (teams) => teams.isEmpty,
            empty: const FsEmptyState(
              icon: Icons.groups_outlined,
              title: 'No team assigned yet',
              message: 'An administrator will add you to a team.',
            ),
            data: (teams) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: fsListPadding(context),
              children: [
                for (final (i, team) in teams.indexed) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.xxl),
                  _Team(team: team),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Team extends ConsumerWidget {
  final TeamDetail team;

  const _Team({required this.team});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider).value?.role ?? UserRole.fieldSalesExecutive;
    final manages = role != UserRole.fieldSalesExecutive;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FsCard(
          child: Row(
            children: [
              const FsIconBadge(icon: Icons.groups, size: 48),
              const SizedBox(width: AppSpacing.mdPlus),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(team.name, style: AppTextStyles.titleLarge),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${team.memberCount} team ${team.memberCount == 1 ? 'member' : 'members'}',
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
        FsLocalPages<UserProfile>(
          items: team.members,
          builder: (_, members) => Column(
            children: [
              for (final member in members) ...[
                FsListCard(
                  leading: FsAvatar(name: member.name, radius: 20),
                  title: member.name,
                  subtitle: '${member.role.displayName} • ${member.mobile}',
                  trailing: member.isActive
                      ? null
                      : const FsStatusBadge(label: 'Inactive', tone: FsTone.danger),
                  // Work reports are about executives, and only managers see other people's.
                  onTap: manages && member.role == UserRole.fieldSalesExecutive
                      ? () => context.push(AppRoutes.workReportsFor(userId: member.id))
                      : null,
                ),
                const SizedBox(height: AppSpacing.smPlus),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
