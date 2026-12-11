class CustomerModel {
  final String id;
  final String customerName;
  final String mobileNumber;
  final String? email;
  final String? address;
  final String createdByExecutiveId;
  final String createdByExecutiveName;
  final String? supervisorId;
  final String? supervisorName;
  final DateTime createdAt;

  const CustomerModel({
    required this.id,
    required this.customerName,
    required this.mobileNumber,
    this.email,
    this.address,
    required this.createdByExecutiveId,
    required this.createdByExecutiveName,
    this.supervisorId,
    this.supervisorName,
    required this.createdAt,
  });

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      id: json['id'].toString(),
      customerName: json['customer_name']?.toString() ?? '',
      mobileNumber: json['mobile_number']?.toString() ?? '',
      email: json['email']?.toString(),
      address: json['address']?.toString(),
      createdByExecutiveId: json['created_by_executive_id'].toString(),
      createdByExecutiveName: json['created_by_executive_name']?.toString() ?? '',
      supervisorId: json['supervisor_id']?.toString(),
      supervisorName: json['supervisor_name']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
