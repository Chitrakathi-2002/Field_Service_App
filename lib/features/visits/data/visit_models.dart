class VisitModel {
  final String id;
  final String customerId;
  final String? customerName;
  final String? userId;
  final String? userName;
  final String visitDate;
  final String visitTime;
  final String visitPurpose;
  final String? meetingPerson;
  final String? discussionSummary;
  final bool orderExpected;
  final bool issuesRaised;
  final String status;

  /// The API's GPS check of a completed visit; null when there was none.
  final String? verification;

  const VisitModel({
    required this.id,
    required this.customerId,
    this.customerName,
    this.userId,
    this.userName,
    required this.visitDate,
    required this.visitTime,
    required this.visitPurpose,
    this.meetingPerson,
    this.discussionSummary,
    required this.orderExpected,
    required this.issuesRaised,
    required this.status,
    this.verification,
  });

  /// The GPS check in words.
  String? get verificationNote => switch (verification) {
    'verified' => 'GPS verified at the customer',
    'outside_radius' => 'Not verified: away from the customer',
    'customer_unlocated' => 'Not verified: customer has no pinned location',
    'mock_location_suspected' => 'Not verified: location looked fake',
    'low_accuracy' => 'Not verified: weak GPS signal',
    'no_location' => 'Not verified: location was not shared',
    _ => null,
  };

  factory VisitModel.fromJson(Map<String, dynamic> json) {
    return VisitModel(
      id: json['id'].toString(),
      customerId: json['customer_id'].toString(),
      customerName: json['customer_name']?.toString(),
      userId: json['user_id']?.toString(),
      userName: json['user_name']?.toString(),
      visitDate: json['visit_date']?.toString() ?? '',
      visitTime: json['visit_time']?.toString() ?? '',
      visitPurpose: json['visit_purpose']?.toString() ?? '',
      meetingPerson: json['meeting_person']?.toString(),
      discussionSummary: json['discussion_summary']?.toString(),
      orderExpected: json['order_expected'] as bool? ?? false,
      issuesRaised: json['issues_raised'] as bool? ?? false,
      status: json['status']?.toString() ?? 'pending',
      verification: json['verification_status']?.toString(),
    );
  }
}
