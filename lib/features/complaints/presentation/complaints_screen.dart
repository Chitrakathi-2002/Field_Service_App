import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../data/complaint_repository.dart';

class ComplaintsScreen extends ConsumerWidget {
  const ComplaintsScreen({super.key});

  static FsTone _tone(String status) => switch (status) {
    'resolved' || 'closed' => FsTone.success,
    'in_progress' => FsTone.info,
    _ => FsTone.warning,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final complaintsAsync = ref.watch(complaintsListProvider);

    return MainShellLayout(
      title: 'Complaints',
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(complaintsListProvider.future),
        child: FsAsyncView<List<ComplaintModel>>(
          value: complaintsAsync,
          what: 'complaints',
          onRetry: () => ref.invalidate(complaintsListProvider),
          isEmpty: (v) => v.isEmpty,
          empty: const FsEmptyState(
            icon: Icons.support_agent_outlined,
            title: 'No complaints logged',
            message: 'Customer complaints and their resolution status appear here.',
          ),
          data: (complaints) => ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: fsListPadding(context),
            itemCount: complaints.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) {
              final c = complaints[index];
              return FsListCard(
                leading: FsIconBadge(icon: Icons.support_agent, tone: _tone(c.status)),
                title: '${c.complaintNumber} • ${c.productSku}',
                subtitle: FsStatusBadge.humanize(c.complaintType),
                detail: c.description,
                trailing: FsStatusBadge(
                  label: FsStatusBadge.humanize(c.status),
                  tone: _tone(c.status),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
