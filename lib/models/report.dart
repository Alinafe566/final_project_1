class Report {
  final String id;
  final String userId;
  final String productName;
  final String batchId;
  final String location;
  final DateTime reportedAt;

  Report({
    required this.id,
    required this.userId,
    required this.productName,
    required this.batchId,
    required this.location,
    required this.reportedAt,
  });

  factory Report.fromJson(Map<String, dynamic> json) {
    return Report(
      id: json['id'],
      userId: json['user_id'],
      productName: json['product_name'],
      batchId: json['batch_id'],
      location: json['location'],
      reportedAt: DateTime.parse(json['reported_at']),
    );
  }
}