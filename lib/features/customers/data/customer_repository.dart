import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/paging.dart';
import 'customer_models.dart';

class CustomerRepository {
  final ApiClient apiClient;

  CustomerRepository({required this.apiClient});

  Future<PagedList<CustomerModel>> listCustomers(PageQuery query) =>
      fetchPage(apiClient, ApiEndpoints.customers, CustomerModel.fromJson, query);

  Future<CustomerModel> getCustomer(String id) async {
    final res = await apiClient.get(ApiEndpoints.customerById(id));
    return CustomerModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<CustomerModel> createCustomer(Map<String, dynamic> payload) async {
    final res = await apiClient.post(ApiEndpoints.customers, data: payload);
    return CustomerModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<CustomerModel> updateCustomer(String id, Map<String, dynamic> payload) async {
    final res = await apiClient.patch(ApiEndpoints.customerById(id), data: payload);
    return CustomerModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  /// Executives and supervisors archive; administrators permanently delete when the customer has
  /// no financial records. Returns the server's confirmation message.
  /// Hides the customer from lists. Nothing is deleted; a manager can restore it.
  Future<void> archiveCustomer(String id) => apiClient.post(ApiEndpoints.archiveCustomer(id));

  Future<void> restoreCustomer(String id) => apiClient.post(ApiEndpoints.restoreCustomer(id));
}
