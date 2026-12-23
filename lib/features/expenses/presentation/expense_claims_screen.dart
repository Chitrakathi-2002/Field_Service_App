import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/fs_dropdown_field.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_models.dart';
import '../../../core/formatting/money.dart';
import '../data/expense_repository.dart';

class ExpenseClaimsScreen extends ConsumerWidget {
  const ExpenseClaimsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    final canApprove =
        user != null &&
        (user.role == UserRole.salesAdministrator || user.role == UserRole.salesSupervisor);
    final expensesAsync = ref.watch(expensesListProvider);

    return MainShellLayout(
      title: 'Expense Claims',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showSubmitExpenseDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('New Claim'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(expensesListProvider.future),
        child: FsAsyncView<List<ExpenseClaimModel>>(
          value: expensesAsync,
          what: 'expense claims',
          onRetry: () => ref.invalidate(expensesListProvider),
          isEmpty: (v) => v.isEmpty,
          empty: FsEmptyState(
            icon: Icons.request_quote_outlined,
            title: canApprove ? 'No claims to review' : 'No expense claims yet',
            message: canApprove
                ? 'Claims your team submits appear here for approval.'
                : 'Submit fuel, meals or travel costs for reimbursement.',
          ),
          data: (claims) => ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: fsListPadding(context, hasFab: true),
            itemCount: claims.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) {
              final c = claims[index];
              final isOwn = user != null && c.userId == user.id;
              return _ExpenseTile(
                claim: c,
                canDecide: canApprove && c.status == 'pending' && !isOwn,
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _showSubmitExpenseDialog(BuildContext context, WidgetRef ref) async {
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
                    if (ctx.mounted) Navigator.pop(ctx);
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
  final bool canDecide;

  const _ExpenseTile({required this.claim, required this.canDecide});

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

  Future<void> _decide(bool approve) async {
    setState(() => _busy = true);
    try {
      await ref.read(expenseRepositoryProvider).decideExpense(widget.claim.id, approve);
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
      subtitle: FsStatusBadge.humanize(c.category),
      detail: c.description,
      trailing: FsStatusBadge(label: FsStatusBadge.humanize(c.status), tone: _tone(c.status)),
      footer: widget.canDecide
          ? Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy ? null : () => _decide(false),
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
