import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';

class ExpenseClaimModel {
  final String id;
  final String userId;
  final String category;
  final double amount;
  final String description;
  final String status;

  const ExpenseClaimModel({
    required this.id,
    required this.userId,
    required this.category,
    required this.amount,
    required this.description,
    required this.status,
  });

  factory ExpenseClaimModel.fromJson(Map<String, dynamic> json) {
    return ExpenseClaimModel(
      id: json['id'].toString(),
      userId: json['user_id'].toString(),
      category: json['category']?.toString() ?? 'other',
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
    );
  }
}

class ExpenseRepository {
  final ApiClient apiClient;

  ExpenseRepository({required this.apiClient});

  Future<List<ExpenseClaimModel>> listExpenses() async {
    final res = await apiClient.get(ApiEndpoints.expenses);
    final raw = res['data'] as List<dynamic>? ?? const [];
    return raw.map((e) => ExpenseClaimModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<ExpenseClaimModel> createExpense({
    required String category,
    required double amount,
    required String description,
  }) async {
    final res = await apiClient.post(
      ApiEndpoints.expenses,
      data: {'category': category, 'amount': amount, 'description': description},
    );
    return ExpenseClaimModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<ExpenseClaimModel> decideExpense(String id, bool approved) async {
    final res = await apiClient.post(
      ApiEndpoints.decideExpense(id),
      data: {'approved': approved},
    );
    return ExpenseClaimModel.fromJson(res['data'] as Map<String, dynamic>);
  }
}

final expenseRepositoryProvider = Provider<ExpenseRepository>(
  (ref) => ExpenseRepository(apiClient: ref.watch(apiClientProvider)),
);

final expensesListProvider = FutureProvider.autoDispose<List<ExpenseClaimModel>>(
  (ref) => ref.read(expenseRepositoryProvider).listExpenses(),
);
