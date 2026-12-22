import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/validation/validators.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_card.dart';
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
      currentNavIndex: 0,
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
                labelColor: AppColors.primary,
                indicatorColor: AppColors.accent,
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
                    child: usersAsync.when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (err, _) => Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              err is ApiException ? err.message : 'Failed to load users',
                              style: AppTextStyles.body.copyWith(color: AppColors.error),
                            ),
                            TextButton(
                              onPressed: () => ref.invalidate(adminUsersProvider),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                      data: (users) => ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: users.length,
                        itemBuilder: (context, index) {
                          final u = users[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: FsCard(
                              child: Row(
                                children: [
                                  FsAvatar(name: u.name, radius: 22),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(u.name, style: AppTextStyles.titleSmall),
                                        Text(u.email, style: AppTextStyles.bodySecondary),
                                        const SizedBox(height: 4),
                                        Wrap(
                                          spacing: 6,
                                          children: [
                                            Chip(
                                              label: Text(u.role.displayName),
                                              visualDensity: VisualDensity.compact,
                                            ),
                                            Chip(
                                              label: Text(u.isActive ? 'Active' : 'Inactive'),
                                              backgroundColor: u.isActive
                                                  ? AppColors.successLight
                                                  : AppColors.errorLight,
                                              visualDensity: VisualDensity.compact,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Switch(
                                    value: u.isActive,
                                    activeTrackColor: AppColors.accent,
                                    onChanged: (val) async {
                                      await ref
                                          .read(adminRepositoryProvider)
                                          .toggleUserActive(u.id, val);
                                      ref.invalidate(adminUsersProvider);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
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
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FsTextField(
                    label: 'Full Name',
                    hint: 'Jane Doe',
                    controller: nameCtrl,
                    validator: Validators.name,
                  ),
                  const SizedBox(height: 10),
                  FsTextField(
                    label: 'Email',
                    hint: 'jane@company.com',
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 10),
                  FsTextField(
                    label: 'Mobile',
                    hint: '9876543210',
                    controller: mobileCtrl,
                    keyboardType: TextInputType.phone,
                    validator: Validators.mobile,
                  ),
                  const SizedBox(height: 10),
                  FsTextField(
                    label: 'Temporary Password',
                    hint: '8+ characters, a letter and a number',
                    controller: passwordCtrl,
                    isPassword: true,
                    validator: Validators.newPassword,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<UserRole>(
                    initialValue: selectedRole,
                    decoration: const InputDecoration(
                      labelText: 'Role',
                      border: OutlineInputBorder(),
                    ),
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
