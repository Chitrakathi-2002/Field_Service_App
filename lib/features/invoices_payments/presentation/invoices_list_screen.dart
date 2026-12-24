import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatting/dates.dart';
import '../../../core/formatting/money.dart';
import '../../../core/network/json.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_paged_list.dart';
import '../../../core/widgets/fs_pager.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../reports/presentation/report_download_dialog.dart';
import '../data/billing_repository.dart';
import 'invoice_dialogs.dart';

class InvoicesListScreen extends ConsumerStatefulWidget {
  const InvoicesListScreen({super.key});

  @override
  ConsumerState<InvoicesListScreen> createState() => _InvoicesListScreenState();
}

class _InvoicesListScreenState extends ConsumerState<InvoicesListScreen> with PagedListState {
  static Map<String, String?> _month(int back) {
    final now = DateTime.now();
    return {
      'from': isoDate(DateTime(now.year, now.month - back)),
      'to': isoDate(DateTime(now.year, now.month - back + 1, 0)),
    };
  }

  static final _periods = {
    'all': {'from': null, 'to': null},
    'this': _month(0),
    'last': _month(1),
  };

  String get _selected => _periods.keys.firstWhere(
    (key) => _periods[key]!['from'] == query.filters['from'],
    orElse: () => 'all',
  );

  Future<void> _create() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => const NewInvoiceDialog(),
    );
    // Newest first: the new invoice is on the first page.
    if (created == true && mounted) showQuery(query.toPage(1));
  }

  @override
  Widget build(BuildContext context) {
    return MainShellLayout(
      title: 'Invoices',
      actions: [ReportDownloadAction(reportKey: 'invoices', query: query)],
      fabLift: FsPager.height,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        icon: const Icon(Icons.add),
        label: const Text('New Invoice'),
      ),
      body: Column(
        children: [
          FsListToolbar(
            search: FsSearchField(
              hint: 'Search customer, invoice number...',
              value: query.search,
              onChanged: (text) => showQuery(query.withSearch(text)),
            ),
            filters: FsFilterChips<String>(
              options: const [('all', 'Any date'), ('this', 'This month'), ('last', 'Last month')],
              selected: _selected,
              onSelected: (key) => showQuery(query.withFilters(_periods[key]!)),
            ),
          ),
          Expanded(
            child: FsPagedList<InvoiceModel>(
              provider: invoicesListProvider,
              query: query,
              onQuery: showQuery,
              what: 'invoices',
              hasFab: true,
              empty: const FsEmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No invoices yet',
                message: 'Use "New Invoice" to bill a customer.',
              ),
              itemBuilder: (inv) => FsListCard(
                onTap: () => showInvoiceDetails(context, inv),
                leading: const FsIconBadge(icon: Icons.receipt_long, tone: FsTone.info),
                title: inv.customerName ?? inv.invoiceNumber,
                subtitle: [
                  formatApiDay(inv.invoiceDate),
                  if (inv.customerName != null) inv.invoiceNumber,
                ].join(' • '),
                trailing: Text(formatInr(inv.totalAmount), style: AppTextStyles.amount),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
