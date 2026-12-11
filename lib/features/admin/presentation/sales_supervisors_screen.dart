import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../application/admin_providers.dart';

class SalesSupervisorsScreen extends ConsumerWidget {
  const SalesSupervisorsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final supervisorsAsync = ref.watch(adminSupervisorsProvider);

    return MainShellLayout(
      title: 'Sales Supervisors',
      currentNavIndex: 1,
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(adminSupervisorsProvider.future),
        child: supervisorsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  err is ApiException ? err.message : 'Failed to load supervisors',
                  style: AppTextStyles.body.copyWith(color: AppColors.error),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(adminSupervisorsProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (supervisors) {
            if (supervisors.isEmpty) {
              return const Center(child: Text('No Sales Supervisors registered yet.'));
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: supervisors.length,
              itemBuilder: (context, index) {
                final s = supervisors[index];
                final isActive = s.accountStatus == 'ACTIVE';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            FsAvatar(name: s.fullName, radius: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(s.fullName, style: AppTextStyles.titleSmall),
                                  Text(s.email, style: AppTextStyles.bodySecondary),
                                  Text(s.mobileNumber, style: AppTextStyles.detailText),
                                ],
                              ),
                            ),
                            Chip(
                              label: Text(s.accountStatus),
                              backgroundColor:
                                  isActive ? AppColors.successLight : AppColors.errorLight,
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Assigned Executives: ${s.assignedExecutivesCount}',
                              style: AppTextStyles.bodyBold,
                            ),
                            Text(
                              'Team Customers: ${s.teamCustomersCount}',
                              style: AppTextStyles.bodyBold.copyWith(color: AppColors.accentDark),
                            ),
                          ],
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
