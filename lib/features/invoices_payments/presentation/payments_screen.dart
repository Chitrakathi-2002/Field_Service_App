import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../data/billing_repository.dart';
import '../../../core/formatting/money.dart';

class PaymentsScreen extends ConsumerWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paymentsAsync = ref.watch(paymentsListProvider);

    return MainShellLayout(
      title: 'Payments',
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(paymentsListProvider.future),
        child: FsAsyncView<List<PaymentModel>>(
          value: paymentsAsync,
          what: 'payments',
          onRetry: () => ref.invalidate(paymentsListProvider),
          isEmpty: (v) => v.isEmpty,
          empty: const FsEmptyState(
            icon: Icons.payments_outlined,
            title: 'No payments due',
            message: 'Payment schedules created from invoices appear here.',
          ),
          data: (payments) => ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: fsListPadding(context),
            itemCount: payments.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) => _PaymentTile(payment: payments[index]),
          ),
        ),
      ),
    );
  }
}

class _PaymentTile extends ConsumerStatefulWidget {
  final PaymentModel payment;

  const _PaymentTile({required this.payment});

  @override
  ConsumerState<_PaymentTile> createState() => _PaymentTileState();
}

class _PaymentTileState extends ConsumerState<_PaymentTile> {
  bool _collecting = false;

  Future<void> _collect() async {
    final pay = widget.payment;
    final outstanding = _outstanding(pay);
    final confirmed = await confirmFsAction(
      context,
      title: 'Record collection',
      message: 'Record ${formatInr(outstanding)} as collected? This is added to the audit log.',
      confirmLabel: 'Record',
    );
    if (!confirmed || !mounted) return;
    setState(() => _collecting = true);
    try {
      // Collect what is still outstanding; the server rejects more than that.
      await ref.read(billingRepositoryProvider).collectPayment(pay.id, outstanding);
      ref.invalidate(paymentsListProvider);
    } catch (e) {
      if (mounted) showFsError(context, e);
    } finally {
      if (mounted) setState(() => _collecting = false);
    }
  }

  static double _outstanding(PaymentModel p) =>
      (p.dueAmount - p.collectedAmount).clamp(0, double.infinity).toDouble();

  @override
  Widget build(BuildContext context) {
    final pay = widget.payment;
    final isCollected = pay.status == 'collected';
    final isPartial = pay.status == 'partial';
    return FsListCard(
      leading: FsIconBadge(
        icon: isCollected ? Icons.check_circle_outline : Icons.payments_outlined,
        tone: isCollected ? FsTone.success : FsTone.warning,
      ),
      title: formatInr(pay.dueAmount),
      subtitle: '${pay.paymentTerms} • Due ${pay.dueDate}',
      detail: isPartial
          ? 'Collected ${formatInr(pay.collectedAmount)} • '
                'Outstanding ${formatInr(_outstanding(pay))}'
          : null,
      trailing: isCollected
          ? const FsStatusBadge(label: 'Collected', tone: FsTone.success)
          : FilledButton(
              onPressed: _collecting ? null : _collect,
              child: _collecting
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Collect'),
            ),
    );
  }
}
