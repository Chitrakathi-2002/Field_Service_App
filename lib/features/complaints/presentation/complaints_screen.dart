import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatting/dates.dart';
import '../../../core/network/json.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_paged_list.dart';
import '../../../core/widgets/fs_pager.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../data/complaint_repository.dart';
import 'complaint_dialogs.dart';

class ComplaintsScreen extends ConsumerStatefulWidget {
  const ComplaintsScreen({super.key});

  @override
  ConsumerState<ComplaintsScreen> createState() => _ComplaintsScreenState();
}

class _ComplaintsScreenState extends ConsumerState<ComplaintsScreen> with PagedListState {
  Future<void> _create() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => const NewComplaintDialog(),
    );
    // Newest first: the new complaint is on the first page.
    if (created == true && mounted) showQuery(query.toPage(1));
  }

  @override
  Widget build(BuildContext context) {
    return MainShellLayout(
      title: 'Complaints',
      fabLift: FsPager.height,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        icon: const Icon(Icons.add),
        label: const Text('Log Complaint'),
      ),
      body: Column(
        children: [
          FsListToolbar(
            search: FsSearchField(
              hint: 'Search customer, number, batch...',
              value: query.search,
              onChanged: (text) => showQuery(query.withSearch(text)),
            ),
            filters: FsFilterChips<String?>(
              options: const [
                (null, 'All'),
                ('logged', 'Logged'),
                ('investigating', 'Investigating'),
                ('resolved', 'Resolved'),
                ('closed', 'Closed'),
              ],
              selected: query.filters['status'],
              onSelected: (status) => showQuery(query.withFilters({'status': status})),
            ),
          ),
          Expanded(
            child: FsPagedList<ComplaintModel>(
              provider: complaintsListProvider,
              query: query,
              onQuery: showQuery,
              what: 'complaints',
              hasFab: true,
              empty: const FsEmptyState(
                icon: Icons.support_agent_outlined,
                title: 'No complaints logged',
                message: 'Use "Log Complaint" to record a problem a customer reports.',
              ),
              itemBuilder: (c) => FsListCard(
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => ComplaintDialog(complaint: c),
                ),
                leading: FsIconBadge(
                  icon: c.isEscalated ? Icons.priority_high : Icons.support_agent,
                  tone: c.isEscalated ? FsTone.danger : complaintTone(c.status),
                ),
                title: c.customerName ?? c.complaintNumber,
                subtitle: '${FsStatusBadge.humanize(c.complaintType)} • ${c.productSku}',
                detail: [
                  [
                    c.complaintNumber,
                    if (c.createdAt != null) formatApiDay(isoDate(c.createdAt!)),
                  ].join(' • '),
                  c.description,
                ].join('\n'),
                trailing: FsStatusBadge(
                  label: FsStatusBadge.humanize(c.status),
                  tone: complaintTone(c.status),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
