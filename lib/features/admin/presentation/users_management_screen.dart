import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_dropdown_field.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/data/auth_models.dart';
import '../application/admin_providers.dart';
import 'pending_registrations_view.dart';

class UsersManagementScreen extends ConsumerWidget {
  const UsersManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(adminUsersProvider);
    final pendingCount = ref.watch(adminPendingUsersProvider).value?.length ?? 0;

    return MainShellLayout(
      title: 'User Management',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateUserDialog(context, ref),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add User'),
      ),
      body: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            Material(
              color: AppColors.surface,
              child: TabBar(
                tabs: [
                  const Tab(text: 'Users'),
                  Tab(
                    text: pendingCount > 0
                        ? 'Pending requests ($pendingCount)'
                        : 'Pending requests',
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  RefreshIndicator(
                    onRefresh: () => ref.refresh(adminUsersProvider.future),
                    child: FsAsyncView<List<UserProfile>>(
                      value: usersAsync,
                      what: 'users',
                      onRetry: () => ref.invalidate(adminUsersProvider),
                      isEmpty: (u) => u.isEmpty,
                      empty: const FsEmptyState(
                        icon: Icons.people_outline,
                        title: 'No users yet',
                        message: 'Approve access requests or add users directly.',
                      ),
                      data: (users) => ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: fsListPadding(context, hasFab: true),
                        itemCount: users.length,
                        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, index) => _UserTile(user: users[index]),
                      ),
                    ),
                  ),
                  const PendingRegistrationsView(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreateUserDialog(BuildContext context, WidgetRef ref) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final mobileCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    var selectedRole = UserRole.fieldSalesExecutive;
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Create User Account'),
          content: FsDialogForm(
            formKey: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FsTextField(
                  label: 'Full Name',
                  hint: 'Jane Doe',
                  controller: nameCtrl,
                  validator: Validators.name,
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                FsTextField(
                  label: 'Email',
                  hint: 'jane@company.com',
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                FsTextField(
                  label: 'Mobile',
                  hint: '9876543210',
                  controller: mobileCtrl,
                  keyboardType: TextInputType.phone,
                  validator: Validators.mobile,
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                FsTextField(
                  label: 'Temporary Password',
                  hint: '8+ characters, a letter and a number',
                  controller: passwordCtrl,
                  isPassword: true,
                  validator: Validators.newPassword,
                ),
                const SizedBox(height: AppSpacing.md),
                FsDropdownField<UserRole>(
                  label: 'Role',
                  value: selectedRole,
                  items: UserRole.values
                      .map((r) => DropdownMenuItem(value: r, child: Text(r.displayName)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => selectedRole = val);
                  },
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
                        .createUser(
                          name: nameCtrl.text,
                          email: emailCtrl.text,
                          mobile: mobileCtrl.text,
                          password: passwordCtrl.text,
                          role: selectedRole,
                        );
                    ref.invalidate(adminUsersProvider);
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

class _UserTile extends ConsumerStatefulWidget {
  final UserProfile user;

  const _UserTile({required this.user});

  @override
  ConsumerState<_UserTile> createState() => _UserTileState();
}

class _UserTileState extends ConsumerState<_UserTile> {
  bool _saving = false;

  Future<void> _toggle(bool active) async {
    setState(() => _saving = true);
    try {
      await ref.read(adminRepositoryProvider).toggleUserActive(widget.user.id, active);
      ref.invalidate(adminUsersProvider);
    } catch (e) {
      if (mounted) showFsError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    return FsCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      child: Row(
        children: [
          FsAvatar(name: u.name, radius: 22),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  u.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleSmall,
                ),
                Text(
                  u.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySecondary,
                ),
                const SizedBox(height: AppSpacing.sm - 2),
                Wrap(
                  spacing: 6,
                  runSpacing: AppSpacing.xs,
                  children: [
                    FsStatusBadge(label: u.role.displayName, tone: FsTone.info),
                    FsStatusBadge(
                      label: u.isActive ? 'Active' : 'Inactive',
                      tone: u.isActive ? FsTone.success : FsTone.danger,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Switch(value: u.isActive, onChanged: _saving ? null : _toggle),
        ],
      ),
    );
  }
}
