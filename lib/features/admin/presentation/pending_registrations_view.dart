import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_card.dart';
import '../../auth/data/auth_models.dart';
import '../application/admin_providers.dart';
import '../data/admin_repository.dart';

/// Self-registered accounts waiting for an administrator to approve (and assign a role) or reject.
class PendingRegistrationsView extends ConsumerWidget {
  const PendingRegistrationsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(adminPendingUsersProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(adminPendingUsersProvider.future),
      child: pending.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => ListView(
          children: [
            const SizedBox(height: 80),
            Center(
              child: Text(
                err is ApiException ? err.message : 'Failed to load requests',
                style: AppTextStyles.body.copyWith(color: AppColors.error),
              ),
            ),
            TextButton(
              onPressed: () => ref.invalidate(adminPendingUsersProvider),
              child: const Text('Retry'),
            ),
          ],
        ),
        data: (users) {
          if (users.isEmpty) {
            return ListView(
              children: [
                const SizedBox(height: 80),
                const Icon(Icons.inbox_outlined, size: 48, color: AppColors.textHint),
                const SizedBox(height: 12),
                Center(
                  child: Text('No pending access requests', style: AppTextStyles.bodySecondary),
                ),
              ],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: users.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) => _PendingCard(user: users[i]),
          );
        },
      ),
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
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name, style: AppTextStyles.titleSmall),
                    Text(user.email, style: AppTextStyles.bodySecondary),
                    Text(user.mobile, style: AppTextStyles.bodySecondary),
                    if (requested != null)
                      Text('Requested $requested', style: AppTextStyles.bodySecondary),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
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
              const SizedBox(width: 12),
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

  void _refreshLists(WidgetRef ref) {
    ref.invalidate(adminPendingUsersProvider);
    ref.invalidate(adminUsersProvider);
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
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<UserRole>(
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: [
                  for (final r in UserRole.values)
                    DropdownMenuItem(value: r, child: Text(r.displayName)),
                ],
                onChanged: (v) => setState(() {
                  role = v ?? role;
                  if (role == UserRole.salesAdministrator) teamId = null;
                }),
              ),
              const SizedBox(height: 12),
              if (role != UserRole.salesAdministrator)
                DropdownButtonFormField<String?>(
                  initialValue: teamId,
                  decoration: InputDecoration(
                    labelText: role == UserRole.salesSupervisor ? 'Supervise team' : 'Team',
                  ),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('Assign later')),
                    for (final t in teams.where((t) => t.isActive))
                      DropdownMenuItem<String?>(value: t.id, child: Text(t.name)),
                  ],
                  onChanged: (v) => setState(() => teamId = v),
                ),
            ],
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
                        _refreshLists(ref);
                        if (ctx.mounted) Navigator.pop(ctx);
                      } on ApiException catch (e) {
                        setState(() => saving = false);
                        if (ctx.mounted) _error(ctx, e.message);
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
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: reasonCtrl,
              decoration: const InputDecoration(labelText: 'Reason (kept in the audit log)'),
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
                        _refreshLists(ref);
                        if (ctx.mounted) Navigator.pop(ctx);
                      } on ApiException catch (e) {
                        setState(() => saving = false);
                        if (ctx.mounted) _error(ctx, e.message);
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

  void _error(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message), backgroundColor: AppColors.error));
  }
}
