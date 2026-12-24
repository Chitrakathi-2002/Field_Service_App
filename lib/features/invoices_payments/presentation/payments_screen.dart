import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatting/dates.dart';
import '../../../core/formatting/money.dart';
import '../../../core/network/paging.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_paged_list.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../data/billing_repository.dart';

class PaymentsScreen extends ConsumerStatefulWidget {
  const PaymentsScreen({super.key});

  @override
  ConsumerState<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends ConsumerState<PaymentsScreen> {
  PageQuery _query = const PageQuery();

  void _show(PageQuery query) => setState(() => _query = query);

  @override
  Widget build(BuildContext context) {
    return MainShellLayout(
      title: 'Payments',
      body: Column(
        children: [
          FsListToolbar(
            search: FsSearchField(
              hint: 'Search customer, invoice number...',
              value: _query.search,
              onChanged: (text) => _show(_query.withSearch(text)),
            ),
            filters: FsFilterChips<String?>(
              options: const [
                (null, 'All'),
                ('overdue', 'Overdue'),
                ('pending', 'Not paid'),
                ('partial', 'Part paid'),
                ('collected', 'Collected'),
              ],
              selected: _query.filters['status'],
              onSelected: (status) => _show(_query.withFilters({'status': status})),
            ),
          ),
          Expanded(
            child: FsPagedList<PaymentModel>(
              provider: paymentsListProvider,
              query: _query,
              onQuery: _show,
              what: 'payments',
              empty: const FsEmptyState(
                icon: Icons.payments_outlined,
                title: 'No payments due',
                message: 'Payment schedules created from invoices appear here.',
              ),
              itemBuilder: (payment) => _PaymentTile(key: ValueKey(payment.id), payment: payment),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentTile extends ConsumerWidget {
  final PaymentModel payment;

  const _PaymentTile({super.key, required this.payment});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = payment;
    final isCollected = p.status == 'collected';
    final due = '${p.isOverdue ? 'Overdue since' : 'Due'} ${formatApiDay(p.dueDate)}';
    return FsListCard(
      leading: FsIconBadge(
        icon: isCollected ? Icons.check_circle_outline : Icons.payments_outlined,
        tone: isCollected
            ? FsTone.success
            : p.isOverdue
            ? FsTone.danger
            : FsTone.warning,
      ),
      title: p.customerName ?? formatInr(p.dueAmount),
      subtitle: [formatInr(p.dueAmount), ?p.invoiceNumber].join(' • '),
      detail: [
        '$due • ${p.paymentTerms}',
        if (p.status == 'partial') '${formatInr(p.outstanding)} still outstanding',
      ].join('\n'),
      trailing: isCollected
          ? const FsStatusBadge(label: 'Collected', tone: FsTone.success)
          : FilledButton(
              onPressed: () async {
                final done = await showDialog<bool>(
                  context: context,
                  builder: (_) => _CollectDialog(payment: p),
                );
                if (done == true && context.mounted) ref.invalidate(paymentsListProvider);
              },
              child: const Text('Collect'),
            ),
    );
  }
}

/// Records money received: all that is outstanding, or a part of it.
class _CollectDialog extends ConsumerStatefulWidget {
  final PaymentModel payment;

  const _CollectDialog({required this.payment});

  @override
  ConsumerState<_CollectDialog> createState() => _CollectDialogState();
}

class _CollectDialogState extends ConsumerState<_CollectDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _amountCtrl = TextEditingController(
    text: widget.payment.outstanding.toStringAsFixed(2),
  );
  bool _saving = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  String? _validate(String? raw) {
    final amount = double.tryParse(raw?.trim() ?? '') ?? 0;
    if (amount <= 0) return 'Enter the amount received';
    return amount > widget.payment.outstanding + 0.001
        ? 'At most ${formatInr(widget.payment.outstanding)} is outstanding'
        : null;
  }

  Future<void> _record() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.parse(_amountCtrl.text.trim());
    setState(() => _saving = true);
    try {
      await ref.read(billingRepositoryProvider).collectPayment(widget.payment.id, amount);
      if (!mounted) return;
      showFsSnackBar(context, '${formatInr(amount)} recorded', kind: FsSnackKind.success);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showFsError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.payment;
    return AlertDialog(
      title: const Text('Record collection'),
      content: FsDialogForm(
        formKey: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              [?p.customerName, ?p.invoiceNumber].join(' • '),
              style: AppTextStyles.bodySecondary,
            ),
            const SizedBox(height: AppSpacing.md),
            FsTextField(
              label: 'Amount received (₹)',
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              helperText: 'Enter less for a part payment. This is added to the audit log.',
              validator: _validate,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        SizedBox(
          width: 110,
          child: FsButton(text: 'Record', isLoading: _saving, onPressed: _record),
        ),
      ],
    );
  }
}
