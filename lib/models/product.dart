class Product {
  final String id;
  final String name;
  final double quantity;
  final String unit;
  final double lowStockAt;
  final bool needsRestock;

  const Product({
    required this.id,
    required this.name,
    required this.quantity,
    this.unit = 'pcs',
    this.lowStockAt = 5,
    this.needsRestock = false,
  });

  Product copyWith({
    String? name,
    double? quantity,
    String? unit,
    double? lowStockAt,
    bool? needsRestock,
  }) =>
      Product(
        id: id,
        name: name ?? this.name,
        quantity: quantity ?? this.quantity,
        unit: unit ?? this.unit,
        lowStockAt: lowStockAt ?? this.lowStockAt,
        needsRestock: needsRestock ?? this.needsRestock,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'quantity': quantity,
        'unit': unit,
        'lowStockAt': lowStockAt,
        'needsRestock': needsRestock,
      };

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id'] as String,
        name: json['name'] as String,
        quantity: (json['quantity'] as num).toDouble(),
        unit: (json['unit'] as String?) ?? 'pcs',
        lowStockAt: ((json['lowStockAt'] as num?) ?? 5).toDouble(),
        needsRestock: (json['needsRestock'] as bool?) ?? false,
      );
}
