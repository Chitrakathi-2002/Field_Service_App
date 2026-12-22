import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_models.dart';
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
      currentNavIndex: 0,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showSubmitExpenseDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('New Claim'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(expensesListProvider.future),
        child: expensesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Text(
              err is ApiException ? err.message : 'Failed to load expense claims',
              style: AppTextStyles.body.copyWith(color: AppColors.error),
            ),
          ),
          data: (claims) {
            if (claims.isEmpty) {
              return const Center(child: Text('No expense claims submitted yet.'));
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: claims.length,
              itemBuilder: (context, index) {
                final c = claims[index];
                final isPending = c.status == 'pending';
                final isOwn = user != null && c.userId == user.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(c.category.toUpperCase(), style: AppTextStyles.titleSmall),
                            Chip(
                              label: Text(c.status.toUpperCase()),
                              backgroundColor: c.status == 'approved'
                                  ? AppColors.successLight
                                  : (c.status == 'rejected'
                                        ? AppColors.errorLight
                                        : AppColors.warningLight),
                            ),
                          ],
                        ),
                        Text('₹${c.amount.toStringAsFixed(2)}', style: AppTextStyles.titleMedium),
                        const SizedBox(height: 4),
                        Text(c.description, style: AppTextStyles.bodySecondary),
                        if (canApprove && isPending && !isOwn) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () async {
                                    await ref
                                        .read(expenseRepositoryProvider)
                                        .decideExpense(c.id, false);
                                    ref.invalidate(expensesListProvider);
                                  },
                                  child: const Text('Reject'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () async {
                                    await ref
                                        .read(expenseRepositoryProvider)
                                        .decideExpense(c.id, true);
                                    ref.invalidate(expensesListProvider);
                                  },
                                  child: const Text('Approve'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          },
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
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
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
                const SizedBox(height: 10),
                FsTextField(
                  label: 'Amount (₹)',
                  hint: '500',
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  validator: (v) =>
                      (double.tryParse(v ?? '') ?? 0) <= 0 ? 'Enter valid amount' : null,
                ),
                const SizedBox(height: 10),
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
