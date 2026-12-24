import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_dropdown_field.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_pager.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../auth/data/auth_models.dart';
import '../../team/data/team_repository.dart';
import '../application/admin_providers.dart';
import '../data/admin_repository.dart';

final adminTeamProvider = FutureProvider.autoDispose.family<TeamDetail, String>(
  (ref, id) => ref.read(adminRepositoryProvider).getTeam(id),
);

/// Creates a team, or edits the one given as [existing].
class TeamFormDialog extends ConsumerStatefulWidget {
  final TeamSummary? existing;

  const TeamFormDialog({super.key, this.existing});

  @override
  ConsumerState<TeamFormDialog> createState() => _TeamFormDialogState();
}

class _TeamFormDialogState extends ConsumerState<TeamFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
  late String? _supervisorId = widget.existing?.supervisorId;
  late bool _isActive = widget.existing?.isActive ?? true;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final existing = widget.existing;
    final repo = ref.read(adminRepositoryProvider);
    try {
      if (existing == null) {
        await repo.createTeam(name: _nameCtrl.text, supervisorId: _supervisorId);
      } else {
        await repo.updateTeam(
          existing.id,
          name: _nameCtrl.text,
          supervisorId: _supervisorId,
          isActive: _isActive,
        );
      }
      refreshUsersAndTeams(ref);
      if (!mounted) return;
      showFsSnackBar(
        context,
        existing == null ? 'Team created' : 'Team updated',
        kind: FsSnackKind.success,
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showFsError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final users = ref.watch(adminUsersProvider);
    final supervisors =
        users.value?.where((u) => u.role == UserRole.salesSupervisor).toList() ?? const [];
    return AlertDialog(
      title: Text(isEdit ? 'Edit Team' : 'Create Sales Team'),
      content: FsDialogForm(
        formKey: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            FsTextField(
              label: 'Team Name',
              hint: 'West Region Alpha',
              controller: _nameCtrl,
              validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            if (users.hasValue)
              FsDropdownField<String?>(
                label: 'Supervisor',
                value: supervisors.any((s) => s.id == _supervisorId) ? _supervisorId : null,
                items: [
                  const DropdownMenuItem(value: null, child: Text('No supervisor yet')),
                  for (final s in supervisors) DropdownMenuItem(value: s.id, child: Text(s.name)),
                ],
                onChanged: (v) => _supervisorId = v,
              )
            else
              const Center(child: CircularProgressIndicator()),
            if (isEdit)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active'),
                subtitle: const Text('New members can only join an active team'),
                value: _isActive,
                onChanged: (v) => setState(() => _isActive = v),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        SizedBox(
          width: 120,
          child: FsButton(
            text: isEdit ? 'Save' : 'Create',
            isLoading: _saving,
            onPressed: users.hasValue ? _save : null,
          ),
        ),
      ],
    );
  }
}

/// Members of a team, with adding and removing executives.
class TeamMembersDialog extends ConsumerStatefulWidget {
  final TeamSummary team;

  const TeamMembersDialog({super.key, required this.team});

  @override
  ConsumerState<TeamMembersDialog> createState() => _TeamMembersDialogState();
}

class _TeamMembersDialogState extends ConsumerState<TeamMembersDialog> {
  String? _selected;
  bool _busy = false;

  Future<void> _run(Future<void> Function(AdminRepository repo) change) async {
    setState(() => _busy = true);
    try {
      await change(ref.read(adminRepositoryProvider));
      ref.invalidate(adminTeamProvider(widget.team.id));
      refreshUsersAndTeams(ref);
      _selected = null;
    } catch (e) {
      if (mounted) showFsError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(UserProfile member) async {
    final ok = await confirmFsAction(
      context,
      title: 'Remove from team',
      message:
          'Remove ${member.name} from ${widget.team.name}? The account stays active, but the '
          "team's supervisor no longer manages it.",
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!ok || !mounted) return;
    await _run((repo) => repo.removeTeamMember(teamId: widget.team.id, userId: member.id));
  }

  @override
  Widget build(BuildContext context) {
    final teamId = widget.team.id;
    final team = ref.watch(adminTeamProvider(teamId));
    final users = ref.watch(adminUsersProvider).value ?? const [];
    final teams = ref.watch(adminTeamsProvider).value ?? const [];
    final candidates = [
      for (final u in users)
        if (u.role == UserRole.fieldSalesExecutive && u.isActive && u.teamId != teamId) u,
    ];

    String candidateLabel(UserProfile u) {
      final current = teams.where((t) => t.id == u.teamId).firstOrNull;
      return current == null ? u.name : '${u.name} (now in ${current.name})';
    }

    return AlertDialog(
      title: Text(widget.team.name),
      content: SizedBox(
        width: 480,
        height: 440,
        child: FsAsyncView<TeamDetail>(
          value: team,
          what: 'the team',
          onRetry: () => ref.invalidate(adminTeamProvider(teamId)),
          data: (detail) {
            final executives = detail.members
                .where((m) => m.role == UserRole.fieldSalesExecutive)
                .toList();
            final supervisor = users.where((u) => u.id == detail.supervisorId).firstOrNull;
            return ListView(
              children: [
                Text(
                  'Supervisor: ${supervisor?.name ?? 'not assigned'}',
                  style: AppTextStyles.bodySecondary,
                ),
                const SizedBox(height: AppSpacing.lg),
                FsDropdownField<String>(
                  key: ValueKey('${executives.length}-${candidates.length}'),
                  label: 'Add an executive',
                  value: null,
                  items: [
                    for (final u in candidates)
                      DropdownMenuItem(
                        value: u.id,
                        child: Text(candidateLabel(u), overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => setState(() => _selected = v),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  candidates.isEmpty
                      ? 'Every active executive is already in this team.'
                      : 'Their customers, open leads and follow-ups move to this team too.',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: _busy || _selected == null
                        ? null
                        : () => _run(
                            (repo) => repo.assignTeamMember(teamId: teamId, userId: _selected!),
                          ),
                    child: const Text('Add to team'),
                  ),
                ),
                const Divider(height: AppSpacing.xxl),
                Text('Executives (${executives.length})', style: AppTextStyles.titleSmall),
                if (executives.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                    child: Text('No executives yet.', style: AppTextStyles.bodySecondary),
                  ),
                FsLocalPages<UserProfile>(
                  items: executives,
                  builder: (_, shown) => Column(
                    children: [
                      for (final m in shown)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(m.name),
                          subtitle: Text(m.mobile),
                          trailing: IconButton(
                            tooltip: 'Remove ${m.name}',
                            icon: const Icon(Icons.person_remove_outlined),
                            onPressed: _busy ? null : () => _remove(m),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
    );
  }
}
