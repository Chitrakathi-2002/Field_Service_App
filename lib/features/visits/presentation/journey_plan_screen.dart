import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatting/dates.dart';
import '../../../core/network/json.dart';
import '../../../core/network/paging.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_paged_list.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/application/auth_notifier.dart';
import '../data/visit_models.dart';
import '../data/visit_repository.dart';

class JourneyPlanScreen extends ConsumerStatefulWidget {
  const JourneyPlanScreen({super.key});

  @override
  ConsumerState<JourneyPlanScreen> createState() => _JourneyPlanScreenState();
}

class _JourneyPlanScreenState extends ConsumerState<JourneyPlanScreen> {
  PageQuery _query = const PageQuery();

  void _show(PageQuery query) => setState(() => _query = query);

  String get _selected =>
      _query.filters.containsKey('visit_date') ? 'today' : _query.filters['status'] ?? 'all';

  void _select(String option) => _show(
    _query.withFilters({
      'visit_date': option == 'today' ? isoDate(DateTime.now()) : null,
      'status': option == 'all' || option == 'today' ? null : option,
    }),
  );

  @override
  Widget build(BuildContext context) {
    return MainShellLayout(
      title: 'Visit Plan',
      body: Column(
        children: [
          FsListToolbar(
            search: FsSearchField(
              hint: 'Search customer, purpose, person...',
              value: _query.search,
              onChanged: (text) => _show(_query.withSearch(text)),
            ),
            filters: FsFilterChips<String>(
              options: const [
                ('all', 'All'),
                ('today', 'Today'),
                ('pending', 'Pending'),
                ('completed', 'Completed'),
                ('skipped', 'Skipped'),
              ],
              selected: _selected,
              onSelected: _select,
            ),
          ),
          Expanded(
            child: FsPagedList<VisitModel>(
              provider: visitsListProvider,
              query: _query,
              onQuery: _show,
              what: 'visits',
              empty: FsEmptyState(
                icon: Icons.route_outlined,
                title: 'No visits logged yet',
                message: 'Open a customer and choose "Log Customer Visit" to record one.',
                actionLabel: 'Go to customers',
                actionIcon: Icons.storefront_outlined,
                onAction: () => context.go('/customers'),
              ),
              itemBuilder: (visit) => _VisitTile(visit: visit),
            ),
          ),
        ],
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
      if (context.mounted) ref.invalidate(visitsListProvider);
    } catch (e) {
      if (context.mounted) showFsError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final completed = visit.status == 'completed';
    final pending = visit.status == 'pending';
    final customer = visit.customerName;
    // Supervisors and administrators see whose visit it is.
    final isOwn = visit.userId == ref.watch(authProvider).value?.id;
    final notes = visit.discussionSummary;
    return FsListCard(
      leading: FsIconBadge(
        icon: completed
            ? Icons.check_circle_outline
            : pending
            ? Icons.schedule
            : Icons.event_busy_outlined,
        tone: completed
            ? FsTone.success
            : pending
            ? FsTone.warning
            : FsTone.neutral,
      ),
      title: customer ?? visit.visitPurpose,
      subtitle: '${formatApiDay(visit.visitDate)}, ${formatApiTime(visit.visitTime)}',
      detail: [
        [if (customer != null) visit.visitPurpose, if (!isOwn) ?visit.userName].join(' • '),
        ?visit.verificationNote,
        if (notes != null && notes.isNotEmpty) notes,
      ].where((line) => line.isNotEmpty).join('\n'),
      trailing: pending
          ? TextButton(onPressed: () => _complete(context, ref), child: const Text('Complete'))
          : FsStatusBadge(
              label: FsStatusBadge.humanize(visit.status),
              tone: completed ? FsTone.success : FsTone.neutral,
            ),
    );
  }
}
