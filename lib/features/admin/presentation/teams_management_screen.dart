import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/data/auth_models.dart';
import '../application/admin_providers.dart';

class TeamsManagementScreen extends ConsumerWidget {
  const TeamsManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teamsAsync = ref.watch(adminTeamsProvider);

    return MainShellLayout(
      title: 'Team Management',
      currentNavIndex: 0,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateTeamDialog(context, ref),
        icon: const Icon(Icons.group_add),
        label: const Text('New Team'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(adminTeamsProvider.future),
        child: teamsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  err is ApiException ? err.message : 'Failed to load teams',
                  style: AppTextStyles.body.copyWith(color: AppColors.error),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(adminTeamsProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (teams) {
            if (teams.isEmpty) {
              return const Center(child: Text('No teams created yet.'));
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: teams.length,
              itemBuilder: (context, index) {
                final team = teams[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FsCard(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.accentLight,
                        child: Icon(Icons.groups, color: AppColors.accentDark),
                      ),
                      title: Text(team.name, style: AppTextStyles.titleSmall),
                      subtitle: Text(
                        'Members: ${team.memberCount} • ${team.isActive ? 'Active' : 'Inactive'}',
                        style: AppTextStyles.bodySecondary,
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
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FsTextField(
                  label: 'Team Name',
                  hint: 'West Region Alpha',
                  controller: nameCtrl,
                  validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                if (supervisors.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: selectedSupervisorId,
                    decoration: const InputDecoration(
                      labelText: 'Assign Supervisor',
                      border: OutlineInputBorder(),
                    ),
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
                    await ref.read(adminRepositoryProvider).createTeam(
                          name: nameCtrl.text,
                          supervisorId: selectedSupervisorId,
                        );
                    ref.invalidate(adminTeamsProvider);
                    if (ctx.mounted) Navigator.pop(ctx);
                  } catch (e) {
                    setState(() => saving = false);
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
                      );
                    }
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
