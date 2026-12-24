import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/files/file_action_buttons.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/formatting/money.dart';
import '../../../core/network/json.dart';
import '../../../core/theme/app_icon_size.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_dialog.dart';
import '../../../core/widgets/fs_dropdown_field.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_loader.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../customers/data/customer_models.dart';
import '../../customers/presentation/customer_picker_field.dart';
import '../../products/data/product_repository.dart';
import '../../reports/data/report_repository.dart';
import '../data/billing_repository.dart';

/// Shows what was billed on an invoice.
Future<void> showInvoiceDetails(BuildContext context, InvoiceModel invoice) {
  return showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(invoice.invoiceNumber),
      content: FsDialogForm(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(invoice.customerName ?? '', style: AppTextStyles.titleSmall),
            Text(
              [formatApiDay(invoice.invoiceDate), ?invoice.userName].join(' • '),
              style: AppTextStyles.bodySecondary,
            ),
            const Divider(height: AppSpacing.xxl),
            for (final item in invoice.items)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.productName, style: AppTextStyles.body),
                          Text(
                            '${item.quantity} × ${formatInr(item.rate)} • ${item.productSku}',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text(formatInr(item.amount), style: AppTextStyles.body),
                  ],
                ),
              ),
            const Divider(height: AppSpacing.lg),
            Row(
              children: [
                const Expanded(child: Text('Total', style: AppTextStyles.titleSmall)),
                Text(formatInr(invoice.totalAmount), style: AppTextStyles.amount),
              ],
            ),
          ],
        ),
      ),
      actions: [
        const FsDialogDismiss.close(),
        Consumer(
          builder: (_, ref, _) => FileActionButtons(
            fetch: () =>
                ref.read(reportRepositoryProvider).invoicePdf(invoice.id, invoice.invoiceNumber),
          ),
        ),
      ],
    ),
  );
}

/// Raises an invoice. The server prices it from the catalogue and adds the payment due.
class NewInvoiceDialog extends ConsumerStatefulWidget {
  const NewInvoiceDialog({super.key});

  @override
  ConsumerState<NewInvoiceDialog> createState() => _NewInvoiceDialogState();
}

class _InvoiceLine {
  ProductModel? product;
  final quantity = TextEditingController(text: '1');

  double get amount => (product?.rate ?? 0) * (int.tryParse(quantity.text) ?? 0);
}

class _NewInvoiceDialogState extends ConsumerState<NewInvoiceDialog> {
  final _formKey = GlobalKey<FormState>();
  final _lines = [_InvoiceLine()];
  CustomerModel? _customer;
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    for (final line in _lines) {
      line.quantity.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final day = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
    );
    if (day != null && mounted) setState(() => _date = day);
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final invoice = await ref
          .read(billingRepositoryProvider)
          .createInvoice(
            customerId: _customer!.id,
            invoiceDate: isoDate(_date),
            items: [
              for (final line in _lines)
                (sku: line.product!.sku, quantity: int.parse(line.quantity.text)),
            ],
          );
      ref.invalidate(invoicesListProvider);
      ref.invalidate(paymentsListProvider);
      if (!mounted) return;
      showFsSnackBar(
        context,
        'Invoice ${invoice.invoiceNumber} created',
        kind: FsSnackKind.success,
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showFsError(context, e);
    }
  }

  Widget _lineFields(int index, List<ProductModel> products) {
    final line = _lines[index];
    return Padding(
      key: ObjectKey(line),
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: FsDropdownField<ProductModel>(
              label: 'Product',
              value: line.product,
              items: [
                for (final p in products)
                  DropdownMenuItem(
                    value: p,
                    child: Text('${p.name} (${p.sku})', overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (p) => setState(() => line.product = p),
              validator: Validators.chosen('Choose a product'),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(
            width: 84,
            child: FsTextField(
              label: 'Quantity',
              controller: line.quantity,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              onChanged: (_) => setState(() {}),
              validator: (v) => (int.tryParse(v ?? '') ?? 0) < 1 ? 'Min 1' : null,
            ),
          ),
          if (_lines.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxl),
              child: IconButton(
                tooltip: 'Remove product',
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => _lines.removeAt(index)),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    final total = _lines.fold<double>(0, (sum, line) => sum + line.amount);
    return AlertDialog(
      title: const Text('New Invoice'),
      content: FsDialogForm(
        formKey: _formKey,
        maxWidth: 520,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomerPickerField(value: _customer, onChanged: (c) => setState(() => _customer = c)),
            const SizedBox(height: AppSpacing.md),
            const Text('Invoice date', style: AppTextStyles.inputLabel),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.event_outlined, size: AppIconSize.sm),
                label: Text(formatApiDay(isoDate(_date))),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ...products.when(
              skipLoadingOnRefresh: true,
              loading: () => const [FsLoader()],
              error: (_, _) => [
                const Text("Couldn't load products.", style: AppTextStyles.bodySecondary),
                TextButton(
                  onPressed: () => ref.invalidate(productsProvider),
                  child: const Text('Try again'),
                ),
              ],
              data: (all) => [
                for (var i = 0; i < _lines.length; i++) _lineFields(i, all),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _lines.add(_InvoiceLine())),
                    icon: const Icon(Icons.add, size: AppIconSize.sm),
                    label: const Text('Add another product'),
                  ),
                ),
              ],
            ),
            const Divider(height: AppSpacing.xxl),
            Row(
              children: [
                const Expanded(child: Text('Total', style: AppTextStyles.titleSmall)),
                Text(formatInr(total), style: AppTextStyles.amount),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Payment is due 30 days after the invoice date.',
              style: AppTextStyles.caption,
            ),
          ],
        ),
      ),
      actions: [
        const FsDialogDismiss.cancel(),
        FsButton(
          width: 150,
          text: 'Create invoice',
          isLoading: _saving,
          onPressed: products.hasValue ? _create : null,
        ),
      ],
    );
  }
}
