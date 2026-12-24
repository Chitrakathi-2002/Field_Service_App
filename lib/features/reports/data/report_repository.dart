import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/files/api_file.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/providers/core_providers.dart';

/// A report this person may download, and the choices it offers.
class ReportInfo {
  final String key;
  final String title;
  final String description;

  /// False: it shows the position today.
  final bool hasPeriod;
  final bool canChoosePerson;
  final bool canChooseTeam;

  /// API value and label.
  final List<(String, String)> statuses;

  const ReportInfo({
    required this.key,
    required this.title,
    required this.description,
    this.hasPeriod = true,
    this.canChoosePerson = false,
    this.canChooseTeam = false,
    this.statuses = const [],
  });

  factory ReportInfo.fromJson(Map<String, dynamic> json) => ReportInfo(
    key: json['key'].toString(),
    title: json['title']?.toString() ?? '',
    description: json['description']?.toString() ?? '',
    hasPeriod: json['period'] != false,
    canChoosePerson: json['people'] == true,
    canChooseTeam: json['teams'] == true,
    statuses: [
      for (final s in asMapList(json['statuses'])) (s['value'].toString(), s['label'].toString()),
    ],
  );
}

class ReportRepository {
  final ApiClient apiClient;

  ReportRepository({required this.apiClient});

  Future<List<ReportInfo>> list() async {
    final res = await apiClient.get(ApiEndpoints.reports);
    return asMapList(res['data']).map(ReportInfo.fromJson).toList();
  }

  /// [format] is `xlsx` or `pdf`. The server applies the filters and what the person may see.
  Future<ApiFile> download(String key, String format, Map<String, String> filters) =>
      apiClient.getFile(
        ApiEndpoints.reportFile(key),
        queryParameters: {'format': format, ...filters},
        fallbackName: '$key.$format',
      );

  Future<ApiFile> invoicePdf(String invoiceId, String invoiceNumber) =>
      apiClient.getFile(ApiEndpoints.invoicePdf(invoiceId), fallbackName: '$invoiceNumber.pdf');
}

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => ReportRepository(apiClient: ref.watch(apiClientProvider)),
);

final reportsProvider = FutureProvider.autoDispose<List<ReportInfo>>(
  (ref) => ref.read(reportRepositoryProvider).list(),
);
