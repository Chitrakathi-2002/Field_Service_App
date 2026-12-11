import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../application/admin_providers.dart';

class FieldSalesExecutivesScreen extends ConsumerWidget {
  const FieldSalesExecutivesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final executivesAsync = ref.watch(adminExecutivesProvider);

    return MainShellLayout(
      title: 'Field Sales Executives',
      currentNavIndex: 2,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/admin/assign-supervisor'),
        icon: const Icon(Icons.assignment_ind),
        label: const Text('Assign Supervisor'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(adminExecutivesProvider.future),
        child: executivesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  err is ApiException ? err.message : 'Failed to load executives',
                  style: AppTextStyles.body.copyWith(color: AppColors.error),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(adminExecutivesProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (executives) {
            if (executives.isEmpty) {
              return const Center(child: Text('No Field Sales Executives registered yet.'));
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: executives.length,
              itemBuilder: (context, index) {
                final e = executives[index];
                final isActive = e.accountStatus == 'ACTIVE';
                final supervisorLabel = e.assignedSupervisorName ?? 'Unassigned';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            FsAvatar(name: e.fullName, radius: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(e.fullName, style: AppTextStyles.titleSmall),
                                  Text(e.email, style: AppTextStyles.bodySecondary),
                                  Text(e.mobileNumber, style: AppTextStyles.detailText),
                                ],
                              ),
                            ),
                            Chip(
                              label: Text(e.accountStatus),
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
                            Expanded(
                              child: Text(
                                'Supervisor: $supervisorLabel',
                                style: AppTextStyles.bodyBold.copyWith(
                                  color: e.assignedSupervisorName != null
                                      ? AppColors.primary
                                      : AppColors.warning,
                                ),
                              ),
                            ),
                            Text(
                              'Customers: ${e.totalCustomersAdded}',
                              style: AppTextStyles.bodyBold.copyWith(color: AppColors.accentDark),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            onPressed: () => context.go(
                              '/admin/assign-supervisor',
                              extra: e.id,
                            ),
                            icon: const Icon(Icons.swap_horiz, size: 18),
                            label: Text(
                              e.assignedSupervisorName != null
                                  ? 'Change Supervisor'
                                  : 'Assign Supervisor',
                            ),
                          ),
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
