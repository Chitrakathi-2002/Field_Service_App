class VisitModel {
  final String id;
  final String customerId;
  final String visitDate;
  final String visitTime;
  final String visitPurpose;
  final String? meetingPerson;
  final String? discussionSummary;
  final bool orderExpected;
  final bool issuesRaised;
  final String status;

  const VisitModel({
    required this.id,
    required this.customerId,
    required this.visitDate,
    required this.visitTime,
    required this.visitPurpose,
    this.meetingPerson,
    this.discussionSummary,
    required this.orderExpected,
    required this.issuesRaised,
    required this.status,
  });

  factory VisitModel.fromJson(Map<String, dynamic> json) {
    return VisitModel(
      id: json['id'].toString(),
      customerId: json['customer_id'].toString(),
      visitDate: json['visit_date']?.toString() ?? '',
      visitTime: json['visit_time']?.toString() ?? '',
      visitPurpose: json['visit_purpose']?.toString() ?? '',
      meetingPerson: json['meeting_person']?.toString(),
      discussionSummary: json['discussion_summary']?.toString(),
      orderExpected: json['order_expected'] as bool? ?? false,
      issuesRaised: json['issues_raised'] as bool? ?? false,
      status: json['status']?.toString() ?? 'pending',
    );
  }
}
