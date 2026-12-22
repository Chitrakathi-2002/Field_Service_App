import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../../core/validation/validators.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_models.dart';
import '../data/profile_repository.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final size = ScreenSize.of(context);

    Widget tile({
      required IconData icon,
      required String title,
      String? subtitle,
      Color color = AppColors.primary,
      VoidCallback? onTap,
    }) => Material(
      type: MaterialType.transparency,
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          title,
          style: AppTextStyles.titleSmall.copyWith(
            color: color == AppColors.primary ? null : color,
          ),
        ),
        subtitle: subtitle == null ? null : Text(subtitle, style: AppTextStyles.bodySecondary),
        trailing: onTap == null ? null : const Icon(Icons.chevron_right, size: 20),
        onTap: onTap,
      ),
    );

    return MainShellLayout(
      title: 'Profile',
      currentNavIndex: 3,
      maxContentWidth: ContentWidth.form,
      body: ListView(
        padding: EdgeInsets.all(size.pagePadding),
        children: [
          FsCard(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                FsAvatar(name: user.name, radius: size.isCompact ? 28 : 32),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySecondary,
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.accentLight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          user.role.displayName,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accentDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!size.isCompact)
                  OutlinedButton.icon(
                    onPressed: () => _showEditProfileDialog(context, ref, user),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit profile'),
                  )
                else
                  IconButton(
                    tooltip: 'Edit profile',
                    onPressed: () => _showEditProfileDialog(context, ref, user),
                    icon: const Icon(Icons.edit_outlined),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text('Contact details', style: AppTextStyles.bodySecondary),
          ),
          FsCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              children: [
                tile(icon: Icons.phone_outlined, title: 'Mobile', subtitle: user.mobile),
                const Divider(height: 1),
                tile(
                  icon: Icons.map_outlined,
                  title: 'Region',
                  subtitle: user.region ?? 'Not specified',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text('Security', style: AppTextStyles.bodySecondary),
          ),
          FsCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              children: [
                tile(
                  icon: Icons.lock_reset,
                  title: 'Change password',
                  onTap: () => _showChangePasswordDialog(context, ref),
                ),
                const Divider(height: 1),
                tile(
                  icon: Icons.logout,
                  title: 'Sign out',
                  color: AppColors.error,
                  onTap: () => ref.read(authProvider.notifier).logout(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditProfileDialog(BuildContext context, WidgetRef ref, UserProfile user) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: user.name);
    final mobileCtrl = TextEditingController(text: user.mobile);
    final regionCtrl = TextEditingController(text: user.region ?? '');
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Edit Profile'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FsTextField(
                  label: 'Full Name',
                  hint: 'Your name',
                  controller: nameCtrl,
                  validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                FsTextField(
                  label: 'Mobile',
                  hint: '10-digit mobile',
                  controller: mobileCtrl,
                  keyboardType: TextInputType.phone,
                  validator: (v) => (v == null || v.trim().length < 10) ? 'Min 10 digits' : null,
                ),
                const SizedBox(height: 10),
                FsTextField(label: 'Region', hint: 'e.g. West (MH)', controller: regionCtrl),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            SizedBox(
              width: 110,
              child: FsButton(
                text: 'Save',
                isLoading: saving,
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  setState(() => saving = true);
                  try {
                    await ref
                        .read(profileRepositoryProvider)
                        .updateProfile(
                          name: nameCtrl.text,
                          mobile: mobileCtrl.text,
                          region: regionCtrl.text,
                        );
                    ref.invalidate(authProvider);
                    if (ctx.mounted) Navigator.pop(ctx);
                  } catch (e) {
                    setState(() => saving = false);
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(
                          content: Text(e is ApiException ? e.message : e.toString()),
                          backgroundColor: AppColors.error,
                        ),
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

  Future<void> _showChangePasswordDialog(BuildContext context, WidgetRef ref) async {
    final formKey = GlobalKey<FormState>();
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Change Password'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FsTextField(
                  label: 'Current Password',
                  hint: 'Enter current password',
                  controller: currentCtrl,
                  isPassword: true,
                  validator: (v) => (v == null || v.length < 6) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                FsTextField(
                  label: 'New Password',
                  hint: 'Min 8 characters',
                  controller: newCtrl,
                  isPassword: true,
                  validator: Validators.newPassword,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            SizedBox(
              width: 110,
              child: FsButton(
                text: 'Update',
                isLoading: saving,
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  setState(() => saving = true);
                  try {
                    await ref
                        .read(profileRepositoryProvider)
                        .changePassword(
                          currentPassword: currentCtrl.text,
                          newPassword: newCtrl.text,
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Password updated. Please sign in again.'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    }
                    // The server ends every session after a password change.
                    await ref.read(authProvider.notifier).logout();
                  } catch (e) {
                    setState(() => saving = false);
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(
                          content: Text(e is ApiException ? e.message : e.toString()),
                          backgroundColor: AppColors.error,
                        ),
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
