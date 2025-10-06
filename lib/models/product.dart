class Product {
  final String id;
  final String name;
  final String batchId;
  final bool isAuthentic;
  final DateTime createdAt;

  Product({
    required this.id,
    required this.name,
    required this.batchId,
    required this.isAuthentic,
    required this.createdAt,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'],
      name: json['name'],
      batchId: json['batch_id'],
      isAuthentic: json['is_authentic'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}