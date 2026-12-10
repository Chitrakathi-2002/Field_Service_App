import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../auth/data/auth_models.dart';

class ProfileRepository {
  final ApiClient apiClient;

  ProfileRepository({required this.apiClient});

  Future<UserProfile> updateProfile({
    required String name,
    required String mobile,
    String? region,
  }) async {
    final res = await apiClient.patch(
      ApiEndpoints.me,
      data: {
        'name': name.trim(),
        'mobile': mobile.trim(),
        if (region != null && region.trim().isNotEmpty) 'region': region.trim(),
      },
    );
    return UserProfile.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await apiClient.post(
      ApiEndpoints.changePassword,
      data: {
        'current_password': currentPassword,
        'new_password': newPassword,
      },
    );
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(apiClient: ref.watch(apiClientProvider)),
);
