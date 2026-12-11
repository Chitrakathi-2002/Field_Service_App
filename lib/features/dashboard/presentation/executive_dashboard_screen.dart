import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/application/auth_notifier.dart';
import '../application/dashboard_provider.dart';

class ExecutiveDashboardScreen extends ConsumerWidget {
  const ExecutiveDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    final dashAsync = ref.watch(executiveDashboardProvider);

    return MainShellLayout(
      title: 'Executive Dashboard',
      currentNavIndex: 0,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/executive/customers/add'),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add Customer'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(executiveDashboardProvider.future),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: AppColors.growthGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(color: AppColors.shadow, blurRadius: 10, offset: Offset(0, 4)),
                ],
              ),
              child: Row(
                children: [
                  FsAvatar(name: user?.fullName ?? 'Executive', radius: 24),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome, ${user?.fullName ?? 'Executive'}',
                          style: AppTextStyles.titleMedium.copyWith(color: AppColors.textLight),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Field Sales Executive',
                          style: AppTextStyles.bodySecondary.copyWith(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            dashAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => FsCard(
                border: Border.all(color: AppColors.errorLight),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.error),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        err is ApiException ? err.message : 'Unable to load dashboard.',
                        style: AppTextStyles.body.copyWith(color: AppColors.error),
                      ),
                    ),
                    TextButton(
                      onPressed: () => ref.invalidate(executiveDashboardProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
              data: (data) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FsCard(
                    child: Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: AppColors.accentLight,
                          child: Icon(Icons.people, color: AppColors.accentDark),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('My Total Customers', style: AppTextStyles.bodySecondary),
                              Text(
                                data.myTotalCustomers.toString(),
                                style: AppTextStyles.titleLarge.copyWith(color: AppColors.primary),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.go('/executive/customers'),
                          child: const Text('View All'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  FsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('My Assigned Supervisor', style: AppTextStyles.titleSmall),
                        const SizedBox(height: 8),
                        if (data.assignedSupervisor == null)
                          Text(
                            'Unassigned — A Sales Administrator will assign you to a Supervisor.',
                            style: AppTextStyles.bodySecondary.copyWith(color: AppColors.warning),
                          )
                        else ...[
                          Text(data.assignedSupervisor!.fullName, style: AppTextStyles.bodyBold),
                          const SizedBox(height: 2),
                          Text(data.assignedSupervisor!.email, style: AppTextStyles.bodySecondary),
                          Text(
                            data.assignedSupervisor!.mobileNumber,
                            style: AppTextStyles.detailText,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  FsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('My Account Information', style: AppTextStyles.titleSmall),
                        const SizedBox(height: 8),
                        Text('Name: ${data.accountInfo.fullName}', style: AppTextStyles.body),
                        const SizedBox(height: 2),
                        Text('Email: ${data.accountInfo.email}', style: AppTextStyles.body),
                        const SizedBox(height: 2),
                        Text('Mobile: ${data.accountInfo.mobileNumber}', style: AppTextStyles.body),
                        const SizedBox(height: 2),
                        Text(
                          'Status: ${data.accountInfo.accountStatus}',
                          style: AppTextStyles.bodyBold.copyWith(color: AppColors.success),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
