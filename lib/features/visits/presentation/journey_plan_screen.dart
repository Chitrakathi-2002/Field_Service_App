import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../data/visit_repository.dart';

class JourneyPlanScreen extends ConsumerWidget {
  const JourneyPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visitsAsync = ref.watch(visitsListProvider);

    return MainShellLayout(
      title: 'Visit Plan',
      currentNavIndex: 2,
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(visitsListProvider.future),
        child: visitsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  err is ApiException ? err.message : 'Failed to load visits',
                  style: AppTextStyles.body.copyWith(color: AppColors.error),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(visitsListProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (visits) {
            if (visits.isEmpty) {
              return const Center(
                child: Text('No visits logged yet. Open a customer to log a visit.'),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: visits.length,
              itemBuilder: (context, index) {
                final v = visits[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FsCard(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: v.status == 'completed'
                            ? AppColors.successLight
                            : AppColors.warningLight,
                        child: Icon(
                          v.status == 'completed' ? Icons.check_circle : Icons.schedule,
                          color: v.status == 'completed' ? AppColors.success : AppColors.warning,
                        ),
                      ),
                      title: Text(v.visitPurpose, style: AppTextStyles.titleSmall),
                      subtitle: Text(
                        '${v.visitDate} at ${v.visitTime}\n${v.discussionSummary ?? 'No notes'}',
                        style: AppTextStyles.bodySecondary,
                      ),
                      trailing: v.status == 'pending'
                          ? TextButton(
                              onPressed: () async {
                                await ref
                                    .read(visitRepositoryProvider)
                                    .updateStatus(v.id, 'completed');
                                ref.invalidate(visitsListProvider);
                              },
                              child: const Text('Complete'),
                            )
                          : Chip(label: Text(v.status.toUpperCase())),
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
