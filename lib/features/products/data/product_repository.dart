import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/json.dart';
import '../../../core/providers/core_providers.dart';

class ProductModel {
  final String sku;
  final String name;
  final String unit;
  final double rate;

  const ProductModel({
    required this.sku,
    required this.name,
    required this.unit,
    required this.rate,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) => ProductModel(
    sku: json['sku']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    unit: json['unit']?.toString() ?? '',
    rate: asDouble(json['rate']),
  );
}

/// The active product catalogue, for invoices and complaints.
final productsProvider = FutureProvider.autoDispose<List<ProductModel>>((ref) async {
  final res = await ref.watch(apiClientProvider).get(ApiEndpoints.products);
  return asMapList(res['data']).map(ProductModel.fromJson).toList();
});
