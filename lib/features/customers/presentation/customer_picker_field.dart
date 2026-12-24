import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/paging.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_paged_list.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../application/customers_provider.dart';
import '../data/customer_models.dart';

/// Form field that picks one customer from a searchable list.
class CustomerPickerField extends StatelessWidget {
  final CustomerModel? value;
  final ValueChanged<CustomerModel> onChanged;

  const CustomerPickerField({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Customer', style: AppTextStyles.inputLabel),
        const SizedBox(height: AppSpacing.sm),
        FormField<CustomerModel>(
          initialValue: value,
          validator: (v) => v == null ? 'Choose a customer' : null,
          builder: (field) => Semantics(
            button: true,
            label: 'Customer',
            child: InkWell(
              onTap: () async {
                final picked = await showDialog<CustomerModel>(
                  context: context,
                  builder: (_) => const _CustomerPickerDialog(),
                );
                if (picked == null || !field.mounted) return;
                field.didChange(picked);
                onChanged(picked);
              },
              child: InputDecorator(
                decoration: InputDecoration(
                  errorText: field.errorText,
                  suffixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
                ),
                child: Text(
                  field.value?.companyName ?? 'Choose a customer',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: field.value == null
                      ? AppTextStyles.bodySecondary
                      : AppTextStyles.inputText,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CustomerPickerDialog extends ConsumerStatefulWidget {
  const _CustomerPickerDialog();

  @override
  ConsumerState<_CustomerPickerDialog> createState() => _CustomerPickerDialogState();
}

class _CustomerPickerDialogState extends ConsumerState<_CustomerPickerDialog> {
  PageQuery _query = const PageQuery();

  void _show(PageQuery query) => setState(() => _query = query);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Choose a customer'),
      content: SizedBox(
        width: 440,
        height: 460,
        child: Column(
          children: [
            FsSearchField(
              hint: 'Search company, contact, city...',
              value: _query.search,
              autofocus: true,
              onChanged: (text) => _show(_query.withSearch(text)),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: FsPagedList<CustomerModel>(
                provider: customersListProvider,
                query: _query,
                onQuery: _show,
                what: 'customers',
                gap: 0,
                padding: EdgeInsets.zero,
                empty: const FsEmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'No customers yet',
                ),
                itemBuilder: (customer) => ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                  title: Text(customer.companyName),
                  subtitle: Text(customer.city),
                  onTap: () => Navigator.pop(context, customer),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel'))],
    );
  }
}
