import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../application/customers_provider.dart';
import '../data/customer_models.dart';
import 'add_edit_customer_screen.dart';
import 'customer_profile_screen.dart';

class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  String _search = '';
  String _selectedSegment = 'all';

  // Segment values come from the API's current enum. They become configurable categories
  // in M3 (industry-neutral decision); only the labels live here.
  static const _segments = [
    ('all', 'All'),
    ('garment', 'Garment'),
    ('exporter', 'Exporter'),
    ('dealer', 'Dealer'),
    ('d2c', 'D2C'),
  ];

  bool get _filtering => _search.isNotEmpty || _selectedSegment != 'all';

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(customersListProvider);

    return MainShellLayout(
      title: 'Customers',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => AddEditCustomerScreen.open(context),
        icon: const Icon(Icons.add_business),
        label: const Text('Add Customer'),
      ),
      body: Column(
        children: [
          FsListToolbar(
            search: FsSearchField(
              hint: 'Search company, contact, city...',
              onChanged: (val) => setState(() => _search = val.toLowerCase().trim()),
            ),
            filters: FsFilterChips<String>(
              options: _segments,
              selected: _selectedSegment,
              onSelected: (seg) => setState(() => _selectedSegment = seg),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(customersListProvider.future),
              child: FsAsyncView<List<CustomerModel>>(
                value: customersAsync,
                what: 'customers',
                onRetry: () => ref.invalidate(customersListProvider),
                data: (items) {
                  final filtered = items.where((c) {
                    final matchesSeg = _selectedSegment == 'all' || c.segment == _selectedSegment;
                    final matchesQuery =
                        _search.isEmpty ||
                        c.companyName.toLowerCase().contains(_search) ||
                        c.contactPerson.toLowerCase().contains(_search) ||
                        c.city.toLowerCase().contains(_search);
                    return matchesSeg && matchesQuery;
                  }).toList();

                  if (filtered.isEmpty) {
                    return FsScrollableFill(
                      child: _filtering
                          ? const FsEmptyState(
                              icon: Icons.search_off,
                              title: 'No matching customers',
                              message: 'Try a different search or segment.',
                            )
                          : const FsEmptyState(
                              icon: Icons.storefront_outlined,
                              title: 'No customers yet',
                              message: 'Use "Add Customer" to create your first customer.',
                            ),
                    );
                  }

                  return ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: fsListPadding(context, hasFab: true),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) => _CustomerTile(customer: filtered[index]),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomerTile extends StatelessWidget {
  final CustomerModel customer;

  const _CustomerTile({required this.customer});

  @override
  Widget build(BuildContext context) {
    final isOverdue = customer.status.toLowerCase() == 'overdue';
    return FsListCard(
      onTap: () => CustomerProfileScreen.open(context, customer),
      leading: FsIconBadge(icon: Icons.storefront, tone: isOverdue ? FsTone.danger : FsTone.brand),
      title: customer.companyName,
      subtitle: [customer.contactPerson, customer.city].where((s) => s.isNotEmpty).join(' • '),
      trailing: FsStatusBadge(
        label: FsStatusBadge.humanize(customer.segment),
        tone: FsTone.neutral,
      ),
    );
  }
}
