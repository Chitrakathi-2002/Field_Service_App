import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/network/paging.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_dropdown_field.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_paged_list.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../auth/data/auth_models.dart';
import '../application/admin_providers.dart';
import '../data/admin_repository.dart';

/// Self-registered accounts waiting for an administrator to approve (and assign a role) or reject.
class PendingRegistrationsView extends ConsumerStatefulWidget {
  const PendingRegistrationsView({super.key});

  @override
  ConsumerState<PendingRegistrationsView> createState() => _PendingRegistrationsViewState();
}

class _PendingRegistrationsViewState extends ConsumerState<PendingRegistrationsView> {
  PageQuery _query = const PageQuery();

  void _show(PageQuery query) => setState(() => _query = query);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FsListToolbar(
          search: FsSearchField(
            hint: 'Search name, email, mobile...',
            value: _query.search,
            onChanged: (text) => _show(_query.withSearch(text)),
          ),
        ),
        Expanded(
          child: FsPagedList<UserProfile>(
            provider: adminPendingUsersProvider,
            query: _query,
            onQuery: _show,
            what: 'access requests',
            hasFab: true,
            empty: const FsEmptyState(
              icon: Icons.inbox_outlined,
              title: 'No pending access requests',
              message: 'People who request access from the sign-in screen appear here.',
            ),
            itemBuilder: (user) => _PendingCard(user: user),
          ),
        ),
      ],
    );
  }
}

class _PendingCard extends ConsumerWidget {
  final UserProfile user;

  const _PendingCard({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requested = user.createdAt == null
        ? null
        : DateFormat('d MMM yyyy, h:mm a').format(user.createdAt!.toLocal());
    return FsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FsAvatar(name: user.name, radius: 22),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name, style: AppTextStyles.titleSmall),
                    Text(user.email, style: AppTextStyles.bodySecondary),
                    Text(user.mobile, style: AppTextStyles.bodySecondary),
                    if (requested != null)
                      Text('Requested $requested', style: AppTextStyles.caption),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: FsButton(
                  text: 'Reject',
                  type: FsButtonType.secondary,
                  height: 40,
                  onPressed: () => _reject(context, ref),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FsButton(
                  text: 'Approve',
                  height: 40,
                  onPressed: () => _approve(context, ref),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _approve(BuildContext context, WidgetRef ref) async {
    final teams = await ref.read(adminTeamsProvider.future).catchError((_) => <TeamSummary>[]);
    if (!context.mounted) return;
    var role = UserRole.fieldSalesExecutive;
    String? teamId;
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Approve ${user.name}'),
          content: FsDialogForm(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FsDropdownField<UserRole>(
                  label: 'Role',
                  value: role,
                  items: [
                    for (final r in UserRole.values)
                      DropdownMenuItem(value: r, child: Text(r.displayName)),
                  ],
                  onChanged: (v) => setState(() {
                    role = v ?? role;
                    if (role == UserRole.salesAdministrator) teamId = null;
                  }),
                ),
                const SizedBox(height: AppSpacing.md),
                if (role != UserRole.salesAdministrator)
                  FsDropdownField<String?>(
                    label: role == UserRole.salesSupervisor ? 'Supervise team' : 'Team',
                    value: teamId,
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('Assign later')),
                      for (final t in teams.where((t) => t.isActive))
                        DropdownMenuItem<String?>(value: t.id, child: Text(t.name)),
                    ],
                    onChanged: (v) => setState(() => teamId = v),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      setState(() => saving = true);
                      try {
                        await ref
                            .read(adminRepositoryProvider)
                            .approveUser(userId: user.id, role: role, teamId: teamId);
                        refreshUsersAndTeams(ref);
                        if (!ctx.mounted) return;
                        showFsSnackBar(ctx, '${user.name} approved', kind: FsSnackKind.success);
                        Navigator.pop(ctx);
                      } catch (e) {
                        setState(() => saving = false);
                        if (ctx.mounted) showFsError(ctx, e);
                      }
                    },
              child: saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Approve'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _reject(BuildContext context, WidgetRef ref) async {
    final reasonCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Reject ${user.name}?'),
          content: FsDialogForm(
            formKey: formKey,
            child: FsTextField(
              label: 'Reason (kept in the audit log)',
              controller: reasonCtrl,
              maxLines: 2,
              validator: (v) => (v == null || v.trim().length < 3) ? 'Give a short reason' : null,
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setState(() => saving = true);
                      try {
                        await ref
                            .read(adminRepositoryProvider)
                            .rejectUser(userId: user.id, reason: reasonCtrl.text);
                        refreshUsersAndTeams(ref);
                        if (!ctx.mounted) return;
                        showFsSnackBar(ctx, '${user.name} rejected', kind: FsSnackKind.success);
                        Navigator.pop(ctx);
                      } catch (e) {
                        setState(() => saving = false);
                        if (ctx.mounted) showFsError(ctx, e);
                      }
                    },
              child: saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Reject'),
            ),
          ],
        ),
      ),
    );
    reasonCtrl.dispose();
  }
}
