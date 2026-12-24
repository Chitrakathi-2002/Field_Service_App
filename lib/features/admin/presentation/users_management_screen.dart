import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/paging.dart';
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
import '../../../core/widgets/fs_paged_list.dart';
import '../../../core/widgets/fs_pager.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/data/auth_models.dart';
import '../application/admin_providers.dart';
import 'pending_registrations_view.dart';

class UsersManagementScreen extends ConsumerStatefulWidget {
  const UsersManagementScreen({super.key});

  @override
  ConsumerState<UsersManagementScreen> createState() => _UsersManagementScreenState();
}

class _UsersManagementScreenState extends ConsumerState<UsersManagementScreen> {
  PageQuery _query = const PageQuery();

  void _show(PageQuery query) => setState(() => _query = query);

  @override
  Widget build(BuildContext context) {
    final pendingCount = ref.watch(adminPendingUsersProvider(const PageQuery())).value?.total ?? 0;

    return MainShellLayout(
      title: 'User Management',
      fabLift: FsPager.height,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createUser,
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
            Expanded(child: TabBarView(children: [_users(), const PendingRegistrationsView()])),
          ],
        ),
      ),
    );
  }

  Widget _users() {
    return Column(
      children: [
        FsListToolbar(
          search: FsSearchField(
            hint: 'Search name, email, mobile...',
            value: _query.search,
            onChanged: (text) => _show(_query.withSearch(text)),
          ),
          filters: FsFilterChips<String?>(
            options: [
              (null, 'All roles'),
              for (final role in UserRole.values) (role.apiValue, role.displayName),
            ],
            selected: _query.filters['role'],
            onSelected: (role) => _show(_query.withFilters({'role': role})),
          ),
        ),
        Expanded(
          child: FsPagedList<UserProfile>(
            provider: adminUsersPageProvider,
            query: _query,
            onQuery: _show,
            what: 'users',
            hasFab: true,
            empty: const FsEmptyState(
              icon: Icons.people_outline,
              title: 'No users yet',
              message: 'Approve access requests or add users directly.',
            ),
            itemBuilder: (user) => _UserTile(key: ValueKey(user.id), user: user),
          ),
        ),
      ],
    );
  }

  Future<void> _createUser() async {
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
                    refreshUsersAndTeams(ref);
                    // Newest first: the new account is on the first page.
                    if (mounted) _show(_query.toPage(1));
                    if (!ctx.mounted) return;
                    showFsSnackBar(ctx, 'User created', kind: FsSnackKind.success);
                    Navigator.pop(ctx);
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

  const _UserTile({super.key, required this.user});

  @override
  ConsumerState<_UserTile> createState() => _UserTileState();
}

class _UserTileState extends ConsumerState<_UserTile> {
  bool _saving = false;

  Future<void> _toggle(bool active) async {
    if (!active) {
      final ok = await confirmFsAction(
        context,
        title: 'Deactivate account',
        message:
            '${widget.user.name} will be signed out and cannot sign in until you activate '
            'the account again. Records are kept.',
        confirmLabel: 'Deactivate',
        destructive: true,
      );
      if (!ok || !mounted) return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(adminRepositoryProvider).toggleUserActive(widget.user.id, active);
      refreshUsersAndTeams(ref);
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
