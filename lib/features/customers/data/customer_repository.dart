import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import 'customer_models.dart';

class CustomerRepository {
  final ApiClient apiClient;

  CustomerRepository(this.apiClient);

  Future<List<CustomerModel>> listMyCustomers() async {
    final res = await apiClient.get(
      ApiEndpoints.myCustomers,
      queryParameters: {'page_size': 100},
    );
    final list = res['data'] as List<dynamic>? ?? [];
    return list.map((e) => CustomerModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<CustomerModel> createCustomer({
    required String customerName,
    required String mobileNumber,
    String? email,
    String? address,
  }) async {
    final res = await apiClient.post(
      ApiEndpoints.customers,
      data: {
        'customer_name': customerName.trim(),
        'mobile_number': mobileNumber.trim(),
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        if (address != null && address.trim().isNotEmpty) 'address': address.trim(),
      },
    );
    return CustomerModel.fromJson(res['data'] as Map<String, dynamic>);
  }
}
