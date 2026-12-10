import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../data/complaint_repository.dart';

class ComplaintsScreen extends ConsumerWidget {
  const ComplaintsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final complaintsAsync = ref.watch(complaintsListProvider);

    return MainShellLayout(
      title: 'Complaints',
      currentNavIndex: 0,
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(complaintsListProvider.future),
        child: complaintsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Text(
              err is ApiException ? err.message : 'Failed to load complaints',
              style: AppTextStyles.body.copyWith(color: AppColors.error),
            ),
          ),
          data: (complaints) {
            if (complaints.isEmpty) {
              return const Center(child: Text('No complaints logged.'));
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: complaints.length,
              itemBuilder: (context, index) {
                final c = complaints[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FsCard(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${c.complaintNumber} • ${c.productSku}',
                        style: AppTextStyles.titleSmall,
                      ),
                      subtitle: Text(
                        '${c.complaintType.replaceAll('_', ' ')}\n${c.description}',
                        style: AppTextStyles.bodySecondary,
                      ),
                      trailing: Chip(
                        label: Text(c.status.toUpperCase()),
                        backgroundColor:
                            c.status == 'resolved' || c.status == 'closed'
                                ? AppColors.successLight
                                : AppColors.warningLight,
                      ),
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
