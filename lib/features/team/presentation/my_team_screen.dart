import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../data/team_repository.dart';

class MyTeamScreen extends ConsumerWidget {
  const MyTeamScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teamAsync = ref.watch(myTeamProvider);

    return MainShellLayout(
      title: 'My Team',
      currentNavIndex: 1,
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(myTeamProvider.future),
        child: teamAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.groups_outlined, size: 48, color: AppColors.textSecondary),
                  const SizedBox(height: 12),
                  Text(
                    err is ApiException ? err.message : 'No team assigned yet.',
                    style: AppTextStyles.body,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          data: (team) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(team.name, style: AppTextStyles.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      '${team.memberCount} Team Members • ${team.isActive ? 'Active' : 'Inactive'}',
                      style: AppTextStyles.bodySecondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('Team Members', style: AppTextStyles.titleMedium),
              const SizedBox(height: 10),
              ...team.members.map(
                (member) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: FsCard(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: FsAvatar(name: member.name, radius: 20),
                      title: Text(member.name, style: AppTextStyles.titleSmall),
                      subtitle: Text(
                        '${member.role.displayName} • ${member.mobile}',
                        style: AppTextStyles.bodySecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
