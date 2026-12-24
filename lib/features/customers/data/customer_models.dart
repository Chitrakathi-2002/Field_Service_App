class CustomerModel {
  final String id;
  final String companyName;
  final String contactPerson;
  final String mobile;
  final String? whatsapp;
  final String? email;
  final String segment;
  final String location;
  final String city;
  final String riskCategory;
  final String status;
  final double? latitude;
  final double? longitude;

  /// Visit verification radius in metres; null means the company default.
  final int? geofenceRadiusM;

  /// Who looks after the customer.
  final String? assignedUserId;
  final String? assignedUserName;
  final bool isArchived;

  bool get hasLocation => latitude != null && longitude != null;

  const CustomerModel({
    required this.id,
    required this.companyName,
    required this.contactPerson,
    required this.mobile,
    this.whatsapp,
    this.email,
    required this.segment,
    required this.location,
    required this.city,
    required this.riskCategory,
    required this.status,
    this.latitude,
    this.longitude,
    this.geofenceRadiusM,
    this.assignedUserId,
    this.assignedUserName,
    this.isArchived = false,
  });

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      id: json['id'].toString(),
      companyName: json['company_name']?.toString() ?? '',
      contactPerson: json['contact_person']?.toString() ?? '',
      mobile: json['mobile']?.toString() ?? '',
      whatsapp: json['whatsapp']?.toString(),
      email: json['email']?.toString(),
      segment: json['segment']?.toString() ?? 'garment',
      location: json['location']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      riskCategory: json['risk_category']?.toString() ?? 'low',
      status: json['status']?.toString() ?? 'clear',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      geofenceRadiusM: (json['geofence_radius_m'] as num?)?.toInt(),
      assignedUserId: json['assigned_user_id']?.toString(),
      assignedUserName: json['assigned_user_name']?.toString(),
      isArchived: json['archived_at'] != null,
    );
  }
}
