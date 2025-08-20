class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final int quantity;
  final String category;
  final String sellerId;
  final String sellerName;
  final String location;
  final List<String> images;
  final double rating;
  final int reviewCount;
  final DateTime createdAt;
  final bool isAvailable;
  final bool isNegotiable;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.quantity,
    required this.category,
    required this.sellerId,
    required this.sellerName,
    required this.location,
    required this.images,
    this.rating = 0.0,
    this.reviewCount = 0,
    required this.createdAt,
    this.isAvailable = true,
    this.isNegotiable = false,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      price: (json['price'] ?? 0).toDouble(),
      quantity: json['quantity'] ?? 0,
      category: json['category'] ?? '',
      sellerId: json['sellerId'] ?? '',
      sellerName: json['sellerName'] ?? '',
      location: json['location'] ?? '',
      images: List<String>.from(json['images'] ?? []),
      rating: (json['rating'] ?? 0).toDouble(),
      reviewCount: json['reviewCount'] ?? 0,
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
      isAvailable: json['isAvailable'] ?? true,
      isNegotiable: json['isNegotiable'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'quantity': quantity,
      'category': category,
      'sellerId': sellerId,
      'sellerName': sellerName,
      'location': location,
      'images': images,
      'rating': rating,
      'reviewCount': reviewCount,
      'createdAt': createdAt.toIso8601String(),
      'isAvailable': isAvailable,
      'isNegotiable': isNegotiable,
    };
  }

  Product copyWith({
    String? id,
    String? name,
    String? description,
    double? price,
    int? quantity,
    String? category,
    String? sellerId,
    String? sellerName,
    String? location,
    List<String>? images,
    double? rating,
    int? reviewCount,
    DateTime? createdAt,
    bool? isAvailable,
    bool? isNegotiable,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      category: category ?? this.category,
      sellerId: sellerId ?? this.sellerId,
      sellerName: sellerName ?? this.sellerName,
      location: location ?? this.location,
      images: images ?? this.images,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      createdAt: createdAt ?? this.createdAt,
      isAvailable: isAvailable ?? this.isAvailable,
      isNegotiable: isNegotiable ?? this.isNegotiable,
    );
  }
}