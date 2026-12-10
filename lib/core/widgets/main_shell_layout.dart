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

    return Scaffold(
      appBar: AppBar(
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
            Text(
              title,
              style: const TextStyle(
                color: AppColors.textLight,
                fontSize: 17,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.6,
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
                child: FsAvatar(name: user.name, radius: 16),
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
                    context.go('/dashboard');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.people_outline, color: AppColors.primary),
                  title: const Text('Customers', style: AppTextStyles.inputText),
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/customers');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.explore_outlined, color: AppColors.primary),
                  title: const Text('Visit Plan', style: AppTextStyles.inputText),
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/visits');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.filter_alt_outlined, color: AppColors.primary),
                  title: const Text('Lead Pipeline', style: AppTextStyles.inputText),
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/leads');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.receipt_long_outlined, color: AppColors.primary),
                  title: const Text('Invoices', style: AppTextStyles.inputText),
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/invoices');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.payments_outlined, color: AppColors.primary),
                  title: const Text('Payments', style: AppTextStyles.inputText),
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/payments');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.request_quote_outlined, color: AppColors.primary),
                  title: const Text('Expense Claims', style: AppTextStyles.inputText),
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/expenses');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.report_problem_outlined, color: AppColors.primary),
                  title: const Text('Complaints', style: AppTextStyles.inputText),
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/complaints');
                  },
                ),
                if (role == UserRole.salesAdministrator) ...[
                  ListTile(
                    leading: const Icon(Icons.manage_accounts_outlined, color: AppColors.primary),
                    title: const Text('User Management', style: AppTextStyles.inputText),
                    onTap: () {
                      Navigator.pop(context);
                      context.go('/users');
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.groups_outlined, color: AppColors.primary),
                    title: const Text('Team Management', style: AppTextStyles.inputText),
                    onTap: () {
                      Navigator.pop(context);
                      context.go('/teams');
                    },
                  ),
                ],
                if (role == UserRole.salesSupervisor || role == UserRole.fieldSalesExecutive)
                  ListTile(
                    leading: const Icon(Icons.groups_outlined, color: AppColors.primary),
                    title: const Text('My Team', style: AppTextStyles.inputText),
                    onTap: () {
                      Navigator.pop(context);
                      context.go('/my-team');
                    },
                  ),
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
    return NavigationBar(
      selectedIndex: currentNavIndex.clamp(0, 3),
      onDestinationSelected: (index) {
        if (index == 0) context.go('/dashboard');
        if (index == 1) context.go('/customers');
        if (index == 2) context.go('/visits');
        if (index == 3) context.go('/profile');
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.people_outline),
          selectedIcon: Icon(Icons.people),
          label: 'Customers',
        ),
        NavigationDestination(
          icon: Icon(Icons.explore_outlined),
          selectedIcon: Icon(Icons.explore),
          label: 'Visits',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );
  }
}
