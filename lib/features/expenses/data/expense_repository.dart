import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/network/paging.dart';
import '../../../core/providers/core_providers.dart';

class ExpenseClaimModel {
  final String id;
  final String userId;
  final String? userName;
  final DateTime? createdAt;
  final String? rejectionReason;
  final String category;
  final double amount;
  final String description;
  final String status;

  const ExpenseClaimModel({
    required this.id,
    required this.userId,
    this.userName,
    this.createdAt,
    this.rejectionReason,
    required this.category,
    required this.amount,
    required this.description,
    required this.status,
  });

  factory ExpenseClaimModel.fromJson(Map<String, dynamic> json) {
    return ExpenseClaimModel(
      id: json['id'].toString(),
      userId: json['user_id'].toString(),
      userName: asStringOrNull(json['user_name']),
      createdAt: asDateTime(json['created_at']),
      rejectionReason: asStringOrNull(json['rejection_reason']),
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

  Future<PagedList<ExpenseClaimModel>> listExpenses(PageQuery query) =>
      fetchPage(apiClient, ApiEndpoints.expenses, ExpenseClaimModel.fromJson, query);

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

  Future<ExpenseClaimModel> decideExpense(String id, bool approved, {String? reason}) async {
    final res = await apiClient.post(
      ApiEndpoints.decideExpense(id),
      data: {'approved': approved, 'rejection_reason': ?reason},
    );
    return ExpenseClaimModel.fromJson(res['data'] as Map<String, dynamic>);
  }
}

final expenseRepositoryProvider = Provider<ExpenseRepository>(
  (ref) => ExpenseRepository(apiClient: ref.watch(apiClientProvider)),
);

final expensesListProvider = FutureProvider.autoDispose
    .family<PagedList<ExpenseClaimModel>, PageQuery>(
      (ref, query) => ref.read(expenseRepositoryProvider).listExpenses(query),
    );
