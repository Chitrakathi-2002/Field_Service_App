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
                  const Icon(Icons.error_outline, size: 48, color: AppColors.error),
                  const SizedBox(height: 12),
                  Text(
                    err is ApiException ? err.message : 'Unable to load your team.',
                    style: AppTextStyles.body,
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: () => ref.invalidate(myTeamProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (members) {
            if (members.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 48),
                  Icon(Icons.groups_outlined, size: 56, color: AppColors.textSecondary),
                  SizedBox(height: 12),
                  Text(
                    'No Field Sales Executives are currently assigned to you.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body,
                  ),
                ],
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: members.length,
              itemBuilder: (context, index) {
                final m = members[index];
                final isActive = m.accountStatus == 'ACTIVE';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            FsAvatar(name: m.fullName, radius: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(m.fullName, style: AppTextStyles.titleSmall),
                                  Text(m.email, style: AppTextStyles.bodySecondary),
                                  Text(m.mobileNumber, style: AppTextStyles.detailText),
                                ],
                              ),
                            ),
                            Chip(
                              label: Text(m.accountStatus),
                              backgroundColor:
                                  isActive ? AppColors.successLight : AppColors.errorLight,
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                        const Divider(height: 18),
                        Text(
                          'Total Customers Added: ${m.totalCustomersAdded}',
                          style: AppTextStyles.bodyBold.copyWith(color: AppColors.accentDark),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
