import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/fs_dropdown_field.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/data/auth_models.dart';
import '../application/admin_providers.dart';
import '../data/admin_repository.dart';

class TeamsManagementScreen extends ConsumerWidget {
  const TeamsManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teamsAsync = ref.watch(adminTeamsProvider);

    return MainShellLayout(
      title: 'Team Management',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateTeamDialog(context, ref),
        icon: const Icon(Icons.group_add),
        label: const Text('New Team'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(adminTeamsProvider.future),
        child: FsAsyncView<List<TeamSummary>>(
          value: teamsAsync,
          what: 'teams',
          onRetry: () => ref.invalidate(adminTeamsProvider),
          isEmpty: (t) => t.isEmpty,
          empty: const FsEmptyState(
            icon: Icons.groups_outlined,
            title: 'No teams yet',
            message: 'Use "New Team" to create one, give it a supervisor, then add executives.',
          ),
          data: (teams) => ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: fsListPadding(context, hasFab: true),
            itemCount: teams.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) {
              final team = teams[index];
              return FsListCard(
                leading: const FsIconBadge(icon: Icons.groups),
                title: team.name,
                subtitle: '${team.memberCount} members',
                trailing: FsStatusBadge(
                  label: team.isActive ? 'Active' : 'Inactive',
                  tone: team.isActive ? FsTone.success : FsTone.neutral,
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _showCreateTeamDialog(BuildContext context, WidgetRef ref) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final users = await ref.read(adminUsersProvider.future);
    final supervisors = users.where((u) => u.role == UserRole.salesSupervisor).toList();
    String? selectedSupervisorId = supervisors.isNotEmpty ? supervisors.first.id : null;
    var saving = false;

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Create Sales Team'),
          content: FsDialogForm(
            formKey: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FsTextField(
                  label: 'Team Name',
                  hint: 'West Region Alpha',
                  controller: nameCtrl,
                  validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
                ),
                const SizedBox(height: AppSpacing.md),
                if (supervisors.isNotEmpty)
                  FsDropdownField<String>(
                    label: 'Assign Supervisor',
                    value: selectedSupervisorId,
                    items: supervisors
                        .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name)))
                        .toList(),
                    onChanged: (val) => setState(() => selectedSupervisorId = val),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            SizedBox(
              width: 120,
              child: FsButton(
                text: 'Create',
                isLoading: saving,
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  setState(() => saving = true);
                  try {
                    await ref
                        .read(adminRepositoryProvider)
                        .createTeam(name: nameCtrl.text, supervisorId: selectedSupervisorId);
                    ref.invalidate(adminTeamsProvider);
                    if (ctx.mounted) Navigator.pop(ctx);
                  } catch (e) {
                    setState(() => saving = false);
                    if (ctx.mounted) showFsError(ctx, e);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
