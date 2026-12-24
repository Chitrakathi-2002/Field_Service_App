import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/network/paging.dart';
import '../../../core/providers/core_providers.dart';

class InvoiceItemModel {
  final String productName;
  final String productSku;
  final int quantity;
  final double rate;
  final double amount;

  const InvoiceItemModel({
    required this.productName,
    required this.productSku,
    required this.quantity,
    required this.rate,
    required this.amount,
  });

  factory InvoiceItemModel.fromJson(Map<String, dynamic> json) => InvoiceItemModel(
    productName: json['product_name']?.toString() ?? '',
    productSku: json['product_sku']?.toString() ?? '',
    quantity: asInt(json['quantity']),
    rate: asDouble(json['rate']),
    amount: asDouble(json['amount']),
  );
}

class InvoiceModel {
  final String id;
  final String invoiceNumber;
  final String customerId;
  final String? customerName;
  final String? userName;
  final String invoiceDate;
  final double totalAmount;
  final List<InvoiceItemModel> items;

  const InvoiceModel({
    required this.id,
    required this.invoiceNumber,
    required this.customerId,
    this.customerName,
    this.userName,
    required this.invoiceDate,
    required this.totalAmount,
    this.items = const [],
  });

  factory InvoiceModel.fromJson(Map<String, dynamic> json) {
    return InvoiceModel(
      id: json['id'].toString(),
      invoiceNumber: json['invoice_number']?.toString() ?? '',
      customerId: json['customer_id'].toString(),
      customerName: asStringOrNull(json['customer_name']),
      userName: asStringOrNull(json['user_name']),
      items: asMapList(json['items']).map(InvoiceItemModel.fromJson).toList(),
      invoiceDate: json['invoice_date']?.toString() ?? '',
      totalAmount: double.tryParse(json['total_amount']?.toString() ?? '0') ?? 0,
    );
  }
}

class PaymentModel {
  final String id;
  final String customerId;
  final String? customerName;
  final String invoiceId;
  final String? invoiceNumber;
  final double dueAmount;
  final String paymentTerms;
  final String dueDate;
  final String status;
  final double collectedAmount;

  const PaymentModel({
    required this.id,
    required this.customerId,
    this.customerName,
    required this.invoiceId,
    this.invoiceNumber,
    required this.dueAmount,
    required this.paymentTerms,
    required this.dueDate,
    required this.status,
    required this.collectedAmount,
  });

  double get outstanding => (dueAmount - collectedAmount).clamp(0, double.infinity).toDouble();

  bool get isOverdue => status != 'collected' && dueDate.compareTo(isoDate(DateTime.now())) < 0;

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: json['id'].toString(),
      customerId: json['customer_id'].toString(),
      customerName: asStringOrNull(json['customer_name']),
      invoiceId: json['invoice_id'].toString(),
      invoiceNumber: asStringOrNull(json['invoice_number']),
      dueAmount: double.tryParse(json['due_amount']?.toString() ?? '0') ?? 0,
      paymentTerms: json['payment_terms']?.toString() ?? 'Net 30',
      dueDate: json['due_date']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      collectedAmount: double.tryParse(json['collected_amount']?.toString() ?? '0') ?? 0,
    );
  }
}

class BillingRepository {
  final ApiClient apiClient;

  BillingRepository({required this.apiClient});

  Future<PagedList<InvoiceModel>> listInvoices(PageQuery query) =>
      fetchPage(apiClient, ApiEndpoints.invoices, InvoiceModel.fromJson, query);

  Future<InvoiceModel> createInvoice({
    required String customerId,
    required String invoiceDate,
    required List<({String sku, int quantity})> items,
  }) async {
    final res = await apiClient.post(
      ApiEndpoints.invoices,
      data: {
        'customer_id': customerId,
        'invoice_date': invoiceDate,
        'items': [
          for (final item in items) {'product_sku': item.sku, 'quantity': item.quantity},
        ],
      },
    );
    return InvoiceModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  /// Outstanding payments first (earliest due date on top), then the collected ones.
  Future<PagedList<PaymentModel>> listPayments(PageQuery query) =>
      fetchPage(apiClient, ApiEndpoints.payments, PaymentModel.fromJson, query);

  Future<PaymentModel> collectPayment(String paymentId, double amount) async {
    final res = await apiClient.post(
      ApiEndpoints.collectPayment(paymentId),
      data: {'collected_amount': amount},
    );
    return PaymentModel.fromJson(res['data'] as Map<String, dynamic>);
  }
}

final billingRepositoryProvider = Provider<BillingRepository>(
  (ref) => BillingRepository(apiClient: ref.watch(apiClientProvider)),
);

final invoicesListProvider = FutureProvider.autoDispose.family<PagedList<InvoiceModel>, PageQuery>(
  (ref, query) => ref.read(billingRepositoryProvider).listInvoices(query),
);

final paymentsListProvider = FutureProvider.autoDispose.family<PagedList<PaymentModel>, PageQuery>(
  (ref, query) => ref.read(billingRepositoryProvider).listPayments(query),
);
