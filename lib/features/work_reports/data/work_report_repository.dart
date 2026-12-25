import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/network/paging.dart';
import '../../../core/providers/core_providers.dart';

/// Why a day has its rating.
typedef RatingReason = ({String text, bool serious});

/// What one executive did on one day. Built by the server from what was recorded; nobody
/// writes it. Today's is live and has no rating yet.
class WorkReport {
  /// Null until the report is saved, during the night after the day.
  final String? id;
  final String userId;
  final String userName;
  final String? teamName;
  final DateTime day;

  /// `on_duty`, `present`, `no_checkout`, `leave` or `no_record`.
  final String dayStatus;

  /// `good`, `ok` or `needs_attention`. Null for today and for a day on leave.
  final String? rating;
  final List<RatingReason> reasons;
  final Map<String, dynamic> metrics;

  /// The records of the day by section (`visits`, `payments`...). Empty in a list.
  final Map<String, dynamic> details;
  final String summary;
  final bool live;

  /// More than 1 when entries that came in later changed the report.
  final int revision;
  final DateTime? changedAt;
  final DateTime? reviewedAt;
  final String? reviewedByName;
  final String? reviewNote;
  final bool changedAfterReview;

  const WorkReport({
    this.id,
    required this.userId,
    required this.userName,
    this.teamName,
    required this.day,
    required this.dayStatus,
    this.rating,
    this.reasons = const [],
    this.metrics = const {},
    this.details = const {},
    this.summary = '',
    this.live = false,
    this.revision = 1,
    this.changedAt,
    this.reviewedAt,
    this.reviewedByName,
    this.reviewNote,
    this.changedAfterReview = false,
  });

  factory WorkReport.fromJson(Map<String, dynamic> json) => WorkReport(
    id: asStringOrNull(json['id']),
    userId: json['user_id'].toString(),
    userName: json['user_name']?.toString() ?? '',
    teamName: asStringOrNull(json['team_name']),
    day: DateTime.parse(json['period_start'].toString()),
    dayStatus: json['day_status']?.toString() ?? '',
    rating: asStringOrNull(json['rating']),
    reasons: [
      for (final r in asMapList(json['reasons']))
        (text: r['text']?.toString() ?? '', serious: r['serious'] == true),
    ],
    metrics: asMap(json['metrics']),
    details: asMap(json['details']),
    summary: json['summary']?.toString() ?? '',
    live: json['live'] == true,
    revision: asInt(json['revision'], 1),
    changedAt: asDateTime(json['changed_at']),
    reviewedAt: asDateTime(json['reviewed_at']),
    reviewedByName: asStringOrNull(json['reviewed_by_name']),
    reviewNote: asStringOrNull(json['review_note']),
    changedAfterReview: json['changed_after_review'] == true,
  );

  DateTime? get checkInAt => asDateTime(metrics['check_in_at']);
  DateTime? get checkOutAt => asDateTime(metrics['check_out_at']);

  List<Map<String, dynamic>> section(String name) => asMapList(details[name]);
}

/// How many reports of a day have which status and rating.
class WorkReportSummary {
  /// Null when nothing has been saved yet.
  final DateTime? day;
  final int total;
  final int visits;
  final double collections;
  final Map<String, dynamic> _byStatus;
  final Map<String, dynamic> _byRating;

  WorkReportSummary.fromJson(Map<String, dynamic> json)
    : day = DateTime.tryParse(json['date']?.toString() ?? ''),
      total = asInt(json['total']),
      visits = asInt(json['visits']),
      collections = asDouble(json['collections']),
      _byStatus = asMap(json['by_status']),
      _byRating = asMap(json['by_rating']);

  int withStatus(String status) => asInt(_byStatus[status]);
  int withRating(String rating) => asInt(_byRating[rating]);
}

class WorkReportRepository {
  final ApiClient apiClient;

  WorkReportRepository({required this.apiClient});

  Future<PagedList<WorkReport>> list(PageQuery query) =>
      fetchPage(apiClient, ApiEndpoints.workReports, WorkReport.fromJson, query);

  /// Without a [day] the latest one that has saved reports.
  Future<WorkReportSummary> summary({String? day, String? teamId}) async {
    final res = await apiClient.get(
      ApiEndpoints.workReportSummary,
      queryParameters: {'date': ?day, 'team_id': ?teamId},
    );
    return WorkReportSummary.fromJson(asMap(res['data']));
  }

  /// Null when there is no report for that day: a day off, or before the person joined.
  Future<WorkReport?> find(String userId, String day) async {
    try {
      final res = await apiClient.get(ApiEndpoints.workReport(userId, day));
      return WorkReport.fromJson(asMap(res['data']));
    } on ApiException catch (e) {
      if (e.code == 'WORK_REPORT_NOT_FOUND') return null;
      rethrow;
    }
  }

  Future<void> review(String id, String note) =>
      apiClient.post(ApiEndpoints.reviewWorkReport(id), data: {'note': note});
}

final workReportRepositoryProvider = Provider<WorkReportRepository>(
  (ref) => WorkReportRepository(apiClient: ref.watch(apiClientProvider)),
);

final workReportsProvider = FutureProvider.autoDispose.family<PagedList<WorkReport>, PageQuery>(
  (ref, query) => ref.read(workReportRepositoryProvider).list(query),
);

final workReportSummaryProvider = FutureProvider.autoDispose
    .family<WorkReportSummary, ({String? day, String? teamId})>(
      (ref, of) => ref.read(workReportRepositoryProvider).summary(day: of.day, teamId: of.teamId),
    );

final workReportProvider = FutureProvider.autoDispose
    .family<WorkReport?, ({String userId, String day})>(
      (ref, of) => ref.read(workReportRepositoryProvider).find(of.userId, of.day),
    );
