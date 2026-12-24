import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/paging.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_paged_list.dart';
import '../../../core/widgets/fs_pager.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_models.dart';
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
  PageQuery _query = const PageQuery();

  // Segment values come from the API's current enum. They become configurable categories
  // in M3 (industry-neutral decision); only the labels live here.
  static const _segments = <(String?, String)>[
    (null, 'All'),
    ('garment', 'Garment'),
    ('exporter', 'Exporter'),
    ('dealer', 'Dealer'),
    ('d2c', 'D2C'),
  ];
  static const _archived = 'archived';

  void _choose(String? option) => _show(
    _query.withFilters({
      'segment': option == _archived ? null : option,
      _archived: option == _archived ? 'true' : null,
    }),
  );

  void _show(PageQuery query) => setState(() => _query = query);

  Future<void> _add() async {
    final added = await AddEditCustomerScreen.open(context);
    // Newest first: the new customer is on the first page.
    if (added == true && mounted) _show(_query.toPage(1));
  }

  @override
  Widget build(BuildContext context) {
    final isManager = ref.watch(authProvider).value?.role != UserRole.fieldSalesExecutive;
    return MainShellLayout(
      title: 'Customers',
      fabLift: FsPager.height,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add_business),
        label: const Text('Add Customer'),
      ),
      body: Column(
        children: [
          FsListToolbar(
            search: FsSearchField(
              hint: 'Search company, contact, city...',
              value: _query.search,
              onChanged: (text) => _show(_query.withSearch(text)),
            ),
            filters: FsFilterChips<String?>(
              options: [..._segments, if (isManager) (_archived, 'Archived')],
              selected: _query.filters.containsKey(_archived)
                  ? _archived
                  : _query.filters['segment'],
              onSelected: _choose,
            ),
          ),
          Expanded(
            child: FsPagedList<CustomerModel>(
              provider: customersListProvider,
              query: _query,
              onQuery: _show,
              what: 'customers',
              hasFab: true,
              empty: const FsEmptyState(
                icon: Icons.storefront_outlined,
                title: 'No customers yet',
                message: 'Use "Add Customer" to create your first customer.',
              ),
              itemBuilder: (customer) => _CustomerTile(customer: customer, showOwner: isManager),
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomerTile extends StatelessWidget {
  final CustomerModel customer;
  final bool showOwner;

  const _CustomerTile({required this.customer, required this.showOwner});

  @override
  Widget build(BuildContext context) {
    final isOverdue = customer.status.toLowerCase() == 'overdue';
    return FsListCard(
      onTap: () => CustomerProfileScreen.open(context, customer),
      leading: FsIconBadge(icon: Icons.storefront, tone: isOverdue ? FsTone.danger : FsTone.brand),
      title: customer.companyName,
      subtitle: [customer.contactPerson, customer.city].where((s) => s.isNotEmpty).join(' • '),
      detail: showOwner && customer.assignedUserName != null
          ? 'Assigned to ${customer.assignedUserName}'
          : null,
      trailing: FsStatusBadge(
        label: FsStatusBadge.humanize(customer.segment),
        tone: FsTone.neutral,
      ),
    );
  }
}
