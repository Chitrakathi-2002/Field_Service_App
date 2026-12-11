import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/application/auth_notifier.dart';
import '../../features/auth/data/auth_models.dart';
import '../config/app_config.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'fs_avatar.dart';

class MainShellLayout extends ConsumerWidget {
  final Widget body;
  final String title;
  final int currentNavIndex;
  final Widget? floatingActionButton;

  const MainShellLayout({
    super.key,
    required this.body,
    this.title = AppConfig.appName,
    this.currentNavIndex = 0,
    this.floatingActionButton,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    final role = user?.role ?? UserRole.fieldSalesExecutive;
    final isDashboard = currentNavIndex == 0;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: isDashboard ? AppColors.primaryDark : AppColors.surface,
        foregroundColor: isDashboard ? Colors.white : AppColors.primary,
        surfaceTintColor: Colors.transparent,
        bottom: isDashboard
            ? null
            : const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(height: 1, color: AppColors.border),
              ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Image.asset(
                'assets/images/logo.png',
                height: 24,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.location_on_rounded,
                  size: 20,
                  color: AppColors.accent,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isDashboard ? AppColors.textLight : AppColors.primary,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  letterSpacing: isDashboard ? 0.6 : 0,
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (user != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: InkWell(
                onTap: () => context.go('/profile'),
                borderRadius: BorderRadius.circular(20),
                child: FsAvatar(name: user.fullName, radius: 16),
              ),
            ),
        ],
      ),
      drawer: _buildDrawer(context, ref, user, role),
      body: body,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: _buildBottomNav(context, role),
    );
  }

  Widget _buildDrawer(
    BuildContext context,
    WidgetRef ref,
    UserProfile? user,
    UserRole role,
  ) {
    return Drawer(
      child: Column(
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Image.asset(
                    'assets/images/logo.png',
                    height: 44,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.location_on_rounded,
                      size: 36,
                      color: AppColors.accent,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        AppConfig.appName,
                        style: TextStyle(
                          color: AppColors.textLight,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.role.displayName ?? '',
                        style: const TextStyle(color: AppColors.accentBright, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                ListTile(
                  leading: const Icon(Icons.dashboard_outlined, color: AppColors.primary),
                  title: const Text('Dashboard', style: AppTextStyles.inputText),
                  onTap: () {
                    Navigator.pop(context);
                    context.go(role.dashboardRoute);
                  },
                ),
                if (role == UserRole.salesAdministrator) ...[
                  ListTile(
                    leading: const Icon(Icons.supervisor_account_outlined, color: AppColors.primary),
                    title: const Text('Sales Supervisors', style: AppTextStyles.inputText),
                    onTap: () {
                      Navigator.pop(context);
                      context.go('/admin/supervisors');
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.badge_outlined, color: AppColors.primary),
                    title: const Text('Field Sales Executives', style: AppTextStyles.inputText),
                    onTap: () {
                      Navigator.pop(context);
                      context.go('/admin/executives');
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.assignment_ind_outlined, color: AppColors.primary),
                    title: const Text('Assign Supervisor', style: AppTextStyles.inputText),
                    onTap: () {
                      Navigator.pop(context);
                      context.go('/admin/assign-supervisor');
                    },
                  ),
                ],
                if (role == UserRole.salesSupervisor)
                  ListTile(
                    leading: const Icon(Icons.groups_outlined, color: AppColors.primary),
                    title: const Text('My Team', style: AppTextStyles.inputText),
                    onTap: () {
                      Navigator.pop(context);
                      context.go('/supervisor/my-team');
                    },
                  ),
                if (role == UserRole.fieldSalesExecutive) ...[
                  ListTile(
                    leading: const Icon(Icons.people_outline, color: AppColors.primary),
                    title: const Text('My Customers', style: AppTextStyles.inputText),
                    onTap: () {
                      Navigator.pop(context);
                      context.go('/executive/customers');
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.person_add_alt_1_outlined, color: AppColors.primary),
                    title: const Text('Add Customer', style: AppTextStyles.inputText),
                    onTap: () {
                      Navigator.pop(context);
                      context.go('/executive/customers/add');
                    },
                  ),
                ],
                ListTile(
                  leading: const Icon(Icons.person_outline, color: AppColors.primary),
                  title: const Text('Profile', style: AppTextStyles.inputText),
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/profile');
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.logout, color: AppColors.error),
            title: const Text('Sign Out', style: TextStyle(color: AppColors.error)),
            onTap: () async {
              Navigator.pop(context);
              await ref.read(authProvider.notifier).logout();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context, UserRole role) {
    final items = switch (role) {
      UserRole.salesAdministrator => const [
          (icon: Icons.dashboard_outlined, active: Icons.dashboard, label: 'Dashboard', route: '/admin/dashboard'),
          (icon: Icons.supervisor_account_outlined, active: Icons.supervisor_account, label: 'Supervisors', route: '/admin/supervisors'),
          (icon: Icons.badge_outlined, active: Icons.badge, label: 'Executives', route: '/admin/executives'),
          (icon: Icons.person_outline, active: Icons.person, label: 'Profile', route: '/profile'),
        ],
      UserRole.salesSupervisor => const [
          (icon: Icons.dashboard_outlined, active: Icons.dashboard, label: 'Dashboard', route: '/supervisor/dashboard'),
          (icon: Icons.groups_outlined, active: Icons.groups, label: 'My Team', route: '/supervisor/my-team'),
          (icon: Icons.person_outline, active: Icons.person, label: 'Profile', route: '/profile'),
        ],
      UserRole.fieldSalesExecutive => const [
          (icon: Icons.dashboard_outlined, active: Icons.dashboard, label: 'Dashboard', route: '/executive/dashboard'),
          (icon: Icons.people_outline, active: Icons.people, label: 'Customers', route: '/executive/customers'),
          (icon: Icons.person_add_alt_1_outlined, active: Icons.person_add_alt_1, label: 'Add', route: '/executive/customers/add'),
          (icon: Icons.person_outline, active: Icons.person, label: 'Profile', route: '/profile'),
        ],
    };

    return NavigationBar(
      selectedIndex: currentNavIndex.clamp(0, items.length - 1),
      onDestinationSelected: (index) => context.go(items[index].route),
      destinations: items
          .map(
            (e) => NavigationDestination(
              icon: Icon(e.icon),
              selectedIcon: Icon(e.active),
              label: e.label,
            ),
          )
          .toList(),
    );
  }
}
