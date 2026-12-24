import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icon_size.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_dialog.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../routing/app_routes.dart';
import '../../admin/presentation/audit_screen.dart';
import '../../visits/presentation/log_visit_screen.dart';
import '../application/customers_provider.dart';
import '../data/customer_models.dart';
import 'add_edit_customer_screen.dart';

class CustomerProfileScreen extends ConsumerWidget {
  final CustomerModel customer;
  final bool asDialog;

  const CustomerProfileScreen({super.key, required this.customer, this.asDialog = false});

  /// Opens as a modal popup on tablet/desktop and a full page on compact phones.
  static Future<void> open(BuildContext context, CustomerModel customer) {
    if (ScreenSize.of(context).isCompact) {
      return context.push(AppRoutes.customer(customer.id), extra: customer);
    }
    return showDialog<void>(
      context: context,
      builder: (_) => CustomerProfileScreen(customer: customer, asDialog: true),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // [customer] is what the list knew; the watched record picks up edits made from here.
    final current = ref.watch(customerByIdProvider(customer.id)).value ?? customer;
    return _CustomerProfile(customer: current, asDialog: asDialog);
  }
}

class _CustomerProfile extends ConsumerWidget {
  final CustomerModel customer;
  final bool asDialog;

  const _CustomerProfile({required this.customer, required this.asDialog});

  Future<void> _archive(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirmFsAction(
      context,
      title: 'Archive customer',
      message:
          'Archive ${customer.companyName}? It will be hidden from active lists. '
          'Visits, invoices and history are kept, and a supervisor can restore it.',
      confirmLabel: 'Archive',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(customerRepositoryProvider).archiveCustomer(customer.id);
      ref.invalidate(customersListProvider);
      if (!context.mounted) return;
      showFsSnackBar(context, 'Customer archived', kind: FsSnackKind.success);
      Navigator.pop(context);
    } catch (e) {
      if (context.mounted) showFsError(context, e);
    }
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(customerRepositoryProvider).restoreCustomer(customer.id);
      ref.invalidate(customersListProvider);
      if (!context.mounted) return;
      showFsSnackBar(context, 'Customer restored', kind: FsSnackKind.success);
      Navigator.pop(context);
    } catch (e) {
      if (context.mounted) showFsError(context, e);
    }
  }

  void _showHistory(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('History: ${customer.companyName}'),
        content: FsDialogForm(
          maxWidth: 520,
          child: EntityHistoryList(entityType: 'customer', entityId: customer.id),
        ),
        actions: const [FsDialogDismiss.close()],
      ),
    );
  }

  static FsTone _riskTone(String risk) => switch (risk.toLowerCase()) {
    'high' => FsTone.danger,
    'medium' => FsTone.warning,
    _ => FsTone.success,
  };

  Widget _details() {
    final email = customer.email;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!asDialog) ...[
          Text(customer.companyName, style: AppTextStyles.titleLarge),
          const SizedBox(height: AppSpacing.md),
        ],
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            FsStatusBadge(label: FsStatusBadge.humanize(customer.segment)),
            FsStatusBadge(
              label: 'Risk: ${FsStatusBadge.humanize(customer.riskCategory)}',
              tone: _riskTone(customer.riskCategory),
            ),
            if (customer.isArchived) const FsStatusBadge(label: 'Archived'),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        _DetailRow(icon: Icons.person_outline, label: 'Contact', value: customer.contactPerson),
        _DetailRow(icon: Icons.phone_outlined, label: 'Mobile', value: customer.mobile),
        if (email != null && email.isNotEmpty)
          _DetailRow(icon: Icons.email_outlined, label: 'Email', value: email),
        _DetailRow(
          icon: Icons.place_outlined,
          label: 'Location',
          value: [customer.location, customer.city].where((s) => s.isNotEmpty).join(', '),
        ),
        if (customer.assignedUserName != null)
          _DetailRow(
            icon: Icons.badge_outlined,
            label: 'Assigned to',
            value: customer.assignedUserName!,
          ),
        _DetailRow(
          icon: customer.hasLocation ? Icons.my_location : Icons.location_off_outlined,
          label: 'Premises',
          value: customer.hasLocation
              ? 'Pinned (visit radius ${customer.geofenceRadiusM ?? 'default'}'
                    '${customer.geofenceRadiusM != null ? ' m' : ''})'
              : 'Not pinned: visits here cannot be verified',
        ),
      ],
    );
  }

  Widget _mainAction(BuildContext context, WidgetRef ref) => FsFormActions(
    desktopWidth: 240,
    primary: customer.isArchived
        ? FsButton(
            text: 'Restore customer',
            icon: Icons.unarchive_outlined,
            onPressed: () => _restore(context, ref),
          )
        : FsButton(
            text: 'Log Customer Visit',
            icon: Icons.add_location_alt_outlined,
            onPressed: () => LogVisitScreen.open(context, customer),
          ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (asDialog) {
      return Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xxl,
                  AppSpacing.mdPlus,
                  AppSpacing.smPlus,
                  AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        customer.companyName,
                        style: AppTextStyles.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      tooltip: 'History',
                      icon: const Icon(Icons.history, color: AppColors.textSecondary),
                      onPressed: () => _showHistory(context),
                    ),
                    if (!customer.isArchived) ...[
                      IconButton(
                        tooltip: 'Edit',
                        icon: const Icon(Icons.edit_outlined, color: AppColors.textSecondary),
                        onPressed: () => AddEditCustomerScreen.open(context, existing: customer),
                      ),
                      IconButton(
                        tooltip: 'Archive',
                        icon: const Icon(Icons.archive_outlined, color: AppColors.textSecondary),
                        onPressed: () => _archive(context, ref),
                      ),
                    ],
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close, color: AppColors.textSecondary),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _details(),
                    const SizedBox(height: AppSpacing.xl),
                    _mainAction(context, ref),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final screen = ScreenSize.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(customer.companyName),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'History',
            onPressed: () => _showHistory(context),
          ),
          if (!customer.isArchived) ...[
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit',
              onPressed: () => AddEditCustomerScreen.open(context, existing: customer),
            ),
            IconButton(
              icon: const Icon(Icons.archive_outlined),
              tooltip: 'Archive',
              onPressed: () => _archive(context, ref),
            ),
          ],
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(screen.pagePadding),
        child: MaxWidth(
          maxWidth: ContentWidth.form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FsCard(
                padding: EdgeInsets.all(screen.isCompact ? AppSpacing.lg : AppSpacing.xxl),
                child: _details(),
              ),
              const SizedBox(height: AppSpacing.lg),
              _mainAction(context, ref),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: AppIconSize.sm, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.md),
          SizedBox(width: 84, child: Text(label, style: AppTextStyles.caption)),
          Expanded(child: SelectableText(value.isEmpty ? '—' : value, style: AppTextStyles.body)),
        ],
      ),
    );
  }
}
