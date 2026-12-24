import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatting/dates.dart';
import '../../../core/network/json.dart';
import '../../../core/network/paging.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_paged_list.dart';
import '../../../core/widgets/fs_pager.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/fs_dropdown_field.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_models.dart';
import '../../../core/formatting/money.dart';
import '../data/expense_repository.dart';

class ExpenseClaimsScreen extends ConsumerStatefulWidget {
  const ExpenseClaimsScreen({super.key});

  @override
  ConsumerState<ExpenseClaimsScreen> createState() => _ExpenseClaimsScreenState();
}

class _ExpenseClaimsScreenState extends ConsumerState<ExpenseClaimsScreen> {
  PageQuery _query = const PageQuery();

  void _show(PageQuery query) => setState(() => _query = query);

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).value;
    final canApprove =
        user != null &&
        (user.role == UserRole.salesAdministrator || user.role == UserRole.salesSupervisor);

    return MainShellLayout(
      title: 'Expense Claims',
      fabLift: FsPager.height,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _submitExpense,
        icon: const Icon(Icons.add),
        label: const Text('New Claim'),
      ),
      body: Column(
        children: [
          FsListToolbar(
            search: FsSearchField(
              hint: canApprove ? 'Search description, person...' : 'Search description...',
              value: _query.search,
              onChanged: (text) => _show(_query.withSearch(text)),
            ),
            filters: FsFilterChips<String?>(
              options: const [
                (null, 'All'),
                ('pending', 'Pending'),
                ('approved', 'Approved'),
                ('rejected', 'Rejected'),
              ],
              selected: _query.filters['status'],
              onSelected: (status) => _show(_query.withFilters({'status': status})),
            ),
          ),
          Expanded(
            child: FsPagedList<ExpenseClaimModel>(
              provider: expensesListProvider,
              query: _query,
              onQuery: _show,
              what: 'expense claims',
              hasFab: true,
              empty: FsEmptyState(
                icon: Icons.request_quote_outlined,
                title: canApprove ? 'No claims to review' : 'No expense claims yet',
                message: canApprove
                    ? 'Claims your team submits appear here for approval.'
                    : 'Submit fuel, meals or travel costs for reimbursement.',
              ),
              itemBuilder: (claim) {
                final isOwn = claim.userId == user?.id;
                return _ExpenseTile(
                  key: ValueKey(claim.id),
                  claim: claim,
                  isOwn: isOwn,
                  canDecide: canApprove && claim.status == 'pending' && !isOwn,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitExpense() async {
    final formKey = GlobalKey<FormState>();
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var category = 'fuel';
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Submit Expense Claim'),
          content: FsDialogForm(
            formKey: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FsDropdownField<String>(
                  label: 'Category',
                  value: category,
                  items: const [
                    DropdownMenuItem(value: 'fuel', child: Text('Fuel')),
                    DropdownMenuItem(value: 'meals', child: Text('Meals')),
                    DropdownMenuItem(value: 'lodging', child: Text('Lodging')),
                    DropdownMenuItem(
                      value: 'client_entertainment',
                      child: Text('Client Entertainment'),
                    ),
                    DropdownMenuItem(value: 'other', child: Text('Other')),
                  ],
                  onChanged: (v) => setState(() => category = v ?? 'fuel'),
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                FsTextField(
                  label: 'Amount (₹)',
                  hint: '500',
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  validator: (v) =>
                      (double.tryParse(v ?? '') ?? 0) <= 0 ? 'Enter valid amount' : null,
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                FsTextField(
                  label: 'Description',
                  hint: 'Travel to client site',
                  controller: descCtrl,
                  validator: (v) => (v == null || v.trim().length < 3) ? 'Required' : null,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            SizedBox(
              width: 110,
              child: FsButton(
                text: 'Submit',
                isLoading: saving,
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  setState(() => saving = true);
                  try {
                    await ref
                        .read(expenseRepositoryProvider)
                        .createExpense(
                          category: category,
                          amount: double.parse(amountCtrl.text.trim()),
                          description: descCtrl.text.trim(),
                        );
                    ref.invalidate(expensesListProvider);
                    // Newest first: the new claim is on the first page.
                    if (mounted) _show(_query.toPage(1));
                    if (!ctx.mounted) return;
                    showFsSnackBar(ctx, 'Claim submitted', kind: FsSnackKind.success);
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

class _ExpenseTile extends ConsumerStatefulWidget {
  final ExpenseClaimModel claim;
  final bool isOwn;
  final bool canDecide;

  const _ExpenseTile({
    super.key,
    required this.claim,
    required this.isOwn,
    required this.canDecide,
  });

  @override
  ConsumerState<_ExpenseTile> createState() => _ExpenseTileState();
}

class _ExpenseTileState extends ConsumerState<_ExpenseTile> {
  bool _busy = false;

  static FsTone _tone(String status) => switch (status) {
    'approved' => FsTone.success,
    'rejected' => FsTone.danger,
    _ => FsTone.warning,
  };

  Future<void> _reject() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _RejectDialog(),
    );
    if (reason != null && mounted) await _decide(false, reason: reason);
  }

  Future<void> _decide(bool approve, {String? reason}) async {
    setState(() => _busy = true);
    try {
      await ref
          .read(expenseRepositoryProvider)
          .decideExpense(widget.claim.id, approve, reason: reason);
      if (!mounted) return;
      showFsSnackBar(
        context,
        approve ? 'Claim approved' : 'Claim rejected',
        kind: FsSnackKind.success,
      );
      ref.invalidate(expensesListProvider);
    } catch (e) {
      if (mounted) showFsError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.claim;
    return FsListCard(
      leading: FsIconBadge(icon: Icons.request_quote_outlined, tone: _tone(c.status)),
      title: formatInr(c.amount),
      subtitle: [
        FsStatusBadge.humanize(c.category),
        if (c.createdAt != null) formatApiDay(isoDate(c.createdAt!)),
      ].join(' • '),
      detail: [
        if (!widget.isOwn) ?c.userName,
        c.description,
        if (c.rejectionReason?.isNotEmpty == true) 'Rejected: ${c.rejectionReason}',
      ].join('\n'),
      trailing: FsStatusBadge(label: FsStatusBadge.humanize(c.status), tone: _tone(c.status)),
      footer: widget.canDecide
          ? Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy ? null : _reject,
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm + 2),
                Expanded(
                  child: FilledButton(
                    onPressed: _busy ? null : () => _decide(true),
                    child: const Text('Approve'),
                  ),
                ),
              ],
            )
          : null,
    );
  }
}

/// Asks why a claim is rejected, so the claimant knows what to correct.
class _RejectDialog extends StatefulWidget {
  const _RejectDialog();

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reasonCtrl = TextEditingController();

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reject claim'),
      content: FsDialogForm(
        formKey: _formKey,
        child: FsTextField(
          label: 'Reason',
          hint: 'Receipt is missing',
          controller: _reasonCtrl,
          maxLines: 2,
          helperText: 'The person who submitted the claim sees this.',
          validator: (v) => (v?.trim().length ?? 0) < 3 ? 'Enter a short reason' : null,
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, _reasonCtrl.text.trim());
            }
          },
          child: const Text('Reject claim'),
        ),
      ],
    );
  }
}
