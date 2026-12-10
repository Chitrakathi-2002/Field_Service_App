import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';

class InvoiceModel {
  final String id;
  final String invoiceNumber;
  final String customerId;
  final String invoiceDate;
  final double totalAmount;

  const InvoiceModel({
    required this.id,
    required this.invoiceNumber,
    required this.customerId,
    required this.invoiceDate,
    required this.totalAmount,
  });

  factory InvoiceModel.fromJson(Map<String, dynamic> json) {
    return InvoiceModel(
      id: json['id'].toString(),
      invoiceNumber: json['invoice_number']?.toString() ?? '',
      customerId: json['customer_id'].toString(),
      invoiceDate: json['invoice_date']?.toString() ?? '',
      totalAmount: double.tryParse(json['total_amount']?.toString() ?? '0') ?? 0,
    );
  }
}

class PaymentModel {
  final String id;
  final String customerId;
  final String invoiceId;
  final double dueAmount;
  final String paymentTerms;
  final String dueDate;
  final String status;
  final double collectedAmount;

  const PaymentModel({
    required this.id,
    required this.customerId,
    required this.invoiceId,
    required this.dueAmount,
    required this.paymentTerms,
    required this.dueDate,
    required this.status,
    required this.collectedAmount,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: json['id'].toString(),
      customerId: json['customer_id'].toString(),
      invoiceId: json['invoice_id'].toString(),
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

  Future<List<InvoiceModel>> listInvoices() async {
    final res = await apiClient.get(ApiEndpoints.invoices);
    final raw = res['data'] as List<dynamic>? ?? const [];
    return raw.map((i) => InvoiceModel.fromJson(i as Map<String, dynamic>)).toList();
  }

  Future<InvoiceModel> createInvoice({
    required String customerId,
    required String invoiceDate,
    required String productSku,
    required int quantity,
  }) async {
    final res = await apiClient.post(
      ApiEndpoints.invoices,
      data: {
        'customer_id': customerId,
        'invoice_date': invoiceDate,
        'items': [
          {'product_sku': productSku, 'quantity': quantity},
        ],
      },
    );
    return InvoiceModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<List<PaymentModel>> listPayments() async {
    final res = await apiClient.get(ApiEndpoints.payments);
    final raw = res['data'] as List<dynamic>? ?? const [];
    return raw.map((p) => PaymentModel.fromJson(p as Map<String, dynamic>)).toList();
  }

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

final invoicesListProvider = FutureProvider.autoDispose<List<InvoiceModel>>(
  (ref) => ref.read(billingRepositoryProvider).listInvoices(),
);

final paymentsListProvider = FutureProvider.autoDispose<List<PaymentModel>>(
  (ref) => ref.read(billingRepositoryProvider).listPayments(),
);
