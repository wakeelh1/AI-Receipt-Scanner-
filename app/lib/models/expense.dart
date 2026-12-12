class LineItem {
  final String name;
  final double quantity;
  final double price;

  const LineItem({
    required this.name,
    this.quantity = 1.0,
    required this.price,
  });

  factory LineItem.fromJson(Map<String, dynamic> json) {
    return LineItem(
      name: (json['name'] ?? 'Item').toString(),
      quantity: (json['quantity'] as num?)?.toDouble() ?? 1.0,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'quantity': quantity,
      'price': price,
    };
  }
}

class Expense {
  final String id;
  final String userId;
  final String? merchant;
  final String? receiptDate;
  final List<LineItem> lineItems;
  final double? subtotal;
  final double? tax;
  final double total;
  final String currency;
  final String imageUrl;
  final bool needsReview;
  final String createdAt;

  const Expense({
    required this.id,
    required this.userId,
    this.merchant,
    this.receiptDate,
    this.lineItems = const [],
    this.subtotal,
    this.tax,
    required this.total,
    this.currency = 'USD',
    required this.imageUrl,
    this.needsReview = false,
    required this.createdAt,
  });

  factory Expense.fromJson(Map<String, dynamic> json) {
    final rawItems = json['line_items'] as List<dynamic>? ?? [];
    return Expense(
      id: json['id'].toString(),
      userId: json['user_id'].toString(),
      merchant: json['merchant']?.toString(),
      receiptDate: json['receipt_date']?.toString(),
      lineItems: rawItems
          .map((item) => LineItem.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      subtotal: (json['subtotal'] as num?)?.toDouble(),
      tax: (json['tax'] as num?)?.toDouble(),
      total: (json['total'] as num?)?.toDouble() ?? 0.0,
      currency: (json['currency'] ?? 'USD').toString(),
      imageUrl: (json['image_url'] ?? '').toString(),
      needsReview: json['needs_review'] as bool? ?? false,
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }

  Expense copyWith({
    String? merchant,
    String? receiptDate,
    List<LineItem>? lineItems,
    double? subtotal,
    double? tax,
    double? total,
    String? currency,
    bool? needsReview,
  }) {
    return Expense(
      id: id,
      userId: userId,
      merchant: merchant ?? this.merchant,
      receiptDate: receiptDate ?? this.receiptDate,
      lineItems: lineItems ?? this.lineItems,
      subtotal: subtotal ?? this.subtotal,
      tax: tax ?? this.tax,
      total: total ?? this.total,
      currency: currency ?? this.currency,
      imageUrl: imageUrl,
      needsReview: needsReview ?? this.needsReview,
      createdAt: createdAt,
    );
  }
}
