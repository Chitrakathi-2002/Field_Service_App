import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../data/visit_models.dart';
import '../data/visit_repository.dart';

class JourneyPlanScreen extends ConsumerWidget {
  const JourneyPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visitsAsync = ref.watch(visitsListProvider);

    return MainShellLayout(
      title: 'Visit Plan',
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(visitsListProvider.future),
        child: FsAsyncView<List<VisitModel>>(
          value: visitsAsync,
          what: 'visits',
          onRetry: () => ref.invalidate(visitsListProvider),
          isEmpty: (v) => v.isEmpty,
          empty: FsEmptyState(
            icon: Icons.route_outlined,
            title: 'No visits logged yet',
            message: 'Open a customer and choose "Log Customer Visit" to record one.',
            actionLabel: 'Go to customers',
            actionIcon: Icons.storefront_outlined,
            onAction: () => context.go('/customers'),
          ),
          data: (visits) => ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: fsListPadding(context),
            itemCount: visits.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) => _VisitTile(visit: visits[index]),
          ),
        ),
      ),
    );
  }
}

class _VisitTile extends ConsumerWidget {
  final VisitModel visit;

  const _VisitTile({required this.visit});

  Future<void> _complete(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(visitRepositoryProvider).updateStatus(visit.id, 'completed');
      ref.invalidate(visitsListProvider);
    } catch (e) {
      if (context.mounted) showFsError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final completed = visit.status == 'completed';
    final pending = visit.status == 'pending';
    return FsListCard(
      leading: FsIconBadge(
        icon: completed ? Icons.check_circle_outline : Icons.schedule,
        tone: completed ? FsTone.success : FsTone.warning,
      ),
      title: visit.visitPurpose,
      subtitle: '${visit.visitDate} at ${visit.visitTime}',
      detail: visit.discussionSummary?.isNotEmpty == true ? visit.discussionSummary : 'No notes',
      trailing: pending
          ? TextButton(onPressed: () => _complete(context, ref), child: const Text('Complete'))
          : FsStatusBadge(
              label: FsStatusBadge.humanize(visit.status),
              tone: completed ? FsTone.success : FsTone.neutral,
            ),
    );
  }
}
