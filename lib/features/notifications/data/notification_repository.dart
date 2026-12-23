import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/providers/core_providers.dart';

class NotificationItem {
  final String id;
  final String category;
  final String priority;
  final String title;
  final String body;
  final String? route;
  final DateTime? createdAt;
  final DateTime? readAt;

  const NotificationItem({
    required this.id,
    required this.category,
    required this.priority,
    required this.title,
    required this.body,
    this.route,
    this.createdAt,
    this.readAt,
  });

  bool get unread => readAt == null;

  factory NotificationItem.fromJson(Map<String, dynamic> json) => NotificationItem(
    id: json['id'].toString(),
    category: json['category']?.toString() ?? 'system',
    priority: json['priority']?.toString() ?? 'normal',
    title: json['title']?.toString() ?? '',
    body: json['body']?.toString() ?? '',
    route: asStringOrNull(json['route']),
    createdAt: asDateTime(json['created_at']),
    readAt: asDateTime(json['read_at']),
  );
}

class NotificationPage {
  final List<NotificationItem> items;
  final int unreadCount;
  final int total;

  const NotificationPage({required this.items, required this.unreadCount, required this.total});
}

/// Categories a person can mute (push only; the inbox always keeps everything).
const notificationCategoryLabels = {
  'follow_ups': 'Follow-up reminders',
  'attendance': 'Check-in / check-out',
  'targets': 'Target progress',
  'leads': 'Hot leads',
  'visits': 'Visits',
  'expenses': 'Expense claims',
  'invoices': 'Overdue payments',
  'alerts': 'Performance alerts',
  'system': 'System',
};

class NotificationRepository {
  final ApiClient apiClient;

  NotificationRepository({required this.apiClient});

  Future<NotificationPage> inbox({bool unreadOnly = false, int pageSize = 50}) async {
    final res = await apiClient.get(
      ApiEndpoints.notifications,
      queryParameters: {'unread_only': unreadOnly, 'page_size': pageSize},
    );
    return NotificationPage(
      items: asMapList(res['data']).map(NotificationItem.fromJson).toList(),
      unreadCount: asInt(res['unread_count']),
      total: asInt(res['total']),
    );
  }

  Future<int> unreadCount() async {
    final res = await apiClient.get(
      ApiEndpoints.notifications,
      queryParameters: {'unread_only': true, 'page_size': 1},
    );
    return asInt(res['unread_count']);
  }

  Future<void> markRead(String id) => apiClient.post(ApiEndpoints.readNotification(id));

  Future<void> markAllRead() => apiClient.post(ApiEndpoints.readAllNotifications);

  Future<Map<String, bool>> preferences() async {
    final res = await apiClient.get(ApiEndpoints.notificationPreferences);
    return {
      for (final p in asMapList(res['data'])) p['category'].toString(): p['muted'] == true,
    };
  }

  Future<Map<String, bool>> setMuted(Map<String, bool> muted) async {
    final res = await apiClient.put(ApiEndpoints.notificationPreferences, data: {'muted': muted});
    return {
      for (final p in asMapList(res['data'])) p['category'].toString(): p['muted'] == true,
    };
  }
}

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(apiClient: ref.watch(apiClientProvider)),
);

final notificationInboxProvider = FutureProvider.autoDispose<NotificationPage>(
  (ref) => ref.read(notificationRepositoryProvider).inbox(),
);

/// Badge count. The bell refreshes it on a timer and after the inbox changes.
final unreadNotificationCountProvider = FutureProvider.autoDispose<int>(
  (ref) => ref.read(notificationRepositoryProvider).unreadCount(),
);

final notificationPreferencesProvider = FutureProvider.autoDispose<Map<String, bool>>(
  (ref) => ref.read(notificationRepositoryProvider).preferences(),
);
