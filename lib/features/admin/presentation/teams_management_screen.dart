import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/paging.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_paged_list.dart';
import '../../../core/widgets/fs_pager.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../application/admin_providers.dart';
import '../data/admin_repository.dart';
import 'team_dialogs.dart';

class TeamsManagementScreen extends ConsumerStatefulWidget {
  const TeamsManagementScreen({super.key});

  @override
  ConsumerState<TeamsManagementScreen> createState() => _TeamsManagementScreenState();
}

class _TeamsManagementScreenState extends ConsumerState<TeamsManagementScreen> {
  PageQuery _query = const PageQuery();

  void _show(PageQuery query) => setState(() => _query = query);

  @override
  Widget build(BuildContext context) {
    return MainShellLayout(
      title: 'Team Management',
      fabLift: FsPager.height,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showDialog<void>(context: context, builder: (_) => const TeamFormDialog()),
        icon: const Icon(Icons.group_add),
        label: const Text('New Team'),
      ),
      body: Column(
        children: [
          FsListToolbar(
            search: FsSearchField(
              hint: 'Search team, supervisor...',
              value: _query.search,
              onChanged: (text) => _show(_query.withSearch(text)),
            ),
          ),
          Expanded(
            child: FsPagedList<TeamSummary>(
              provider: adminTeamsPageProvider,
              query: _query,
              onQuery: _show,
              what: 'teams',
              hasFab: true,
              empty: const FsEmptyState(
                icon: Icons.groups_outlined,
                title: 'No teams yet',
                message: 'Use "New Team" to create one, give it a supervisor, then add executives.',
              ),
              itemBuilder: (team) => FsListCard(
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => TeamMembersDialog(team: team),
                ),
                leading: const FsIconBadge(icon: Icons.groups),
                title: team.name,
                subtitle: '${team.memberCount} ${team.memberCount == 1 ? 'member' : 'members'}',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FsStatusBadge(
                      label: team.isActive ? 'Active' : 'Inactive',
                      tone: team.isActive ? FsTone.success : FsTone.neutral,
                    ),
                    IconButton(
                      tooltip: 'Edit ${team.name}',
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => TeamFormDialog(existing: team),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
