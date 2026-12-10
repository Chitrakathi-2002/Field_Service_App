import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import 'customer_models.dart';

class CustomerRepository {
  final ApiClient apiClient;

  CustomerRepository({required this.apiClient});

  Future<List<CustomerModel>> listCustomers({String? search, String? segment}) async {
    final res = await apiClient.get(
      ApiEndpoints.customers,
      queryParameters: {
        'page_size': 100,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (segment != null && segment.isNotEmpty) 'segment': segment,
      },
    );
    final raw = res['data'] as List<dynamic>? ?? const [];
    return raw.map((c) => CustomerModel.fromJson(c as Map<String, dynamic>)).toList();
  }

  Future<CustomerModel> createCustomer(Map<String, dynamic> payload) async {
    final res = await apiClient.post(ApiEndpoints.customers, data: payload);
    return CustomerModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<CustomerModel> updateCustomer(String id, Map<String, dynamic> payload) async {
    final res = await apiClient.patch(ApiEndpoints.customerById(id), data: payload);
    return CustomerModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> deleteCustomer(String id) async {
    await apiClient.delete(ApiEndpoints.customerById(id));
  }
}
