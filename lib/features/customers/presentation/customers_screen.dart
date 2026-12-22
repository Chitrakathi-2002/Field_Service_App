import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/app_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../application/customers_provider.dart';
import '../data/customer_models.dart';

class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  String _search = '';
  String _selectedSegment = 'all';

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(customersListProvider);

    return MainShellLayout(
      title: 'Customers',
      currentNavIndex: 1,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/customers/new'),
        icon: const Icon(Icons.add_business),
        label: const Text('Add Customer'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search company, contact, city...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.borderLight),
                ),
              ),
              onChanged: (val) => setState(() => _search = val.toLowerCase().trim()),
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: ['all', 'garment', 'exporter', 'dealer', 'd2c'].map((seg) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(seg.toUpperCase()),
                    selected: _selectedSegment == seg,
                    onSelected: (_) => setState(() => _selectedSegment = seg),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(customersListProvider.future),
              child: customersAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        err is ApiException ? err.message : 'Failed to load customers',
                        style: AppTextStyles.body.copyWith(color: AppColors.error),
                      ),
                      TextButton(
                        onPressed: () => ref.invalidate(customersListProvider),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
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
                    return const Center(child: Text('No customers found.'));
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push(AppRoutes.customer(customer.id), extra: customer),
        child: FsCard(
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: isOverdue ? AppColors.errorLight : AppColors.accentLight,
                child: Icon(
                  Icons.storefront,
                  color: isOverdue ? AppColors.error : AppColors.accentDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(customer.companyName, style: AppTextStyles.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      '${customer.contactPerson} • ${customer.city}',
                      style: AppTextStyles.bodySecondary,
                    ),
                  ],
                ),
              ),
              Chip(
                label: Text(customer.segment.toUpperCase()),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
