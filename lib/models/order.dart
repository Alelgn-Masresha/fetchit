import 'product.dart';
import 'address.dart';

class Order {
  final String id;
  final String buyerId;
  final String buyerName;
  final String sellerId;
  final String sellerName;
  final String? driverId;
  final String? driverName;
  final Product product;
  final int quantity;
  final double unitPrice;
  final double totalPrice;
  final double deliveryFee;
  final Address pickupAddress;
  final Address deliveryAddress;
  final String status;
  final DateTime createdAt;
  final DateTime? acceptedAt;
  final DateTime? pickedUpAt;
  final DateTime? deliveredAt;
  final String? notes;
  final String? trackingId;
  final Map<String, dynamic>? negotiationData;

  Order({
    required this.id,
    required this.buyerId,
    required this.buyerName,
    required this.sellerId,
    required this.sellerName,
    this.driverId,
    this.driverName,
    required this.product,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    required this.deliveryFee,
    required this.pickupAddress,
    required this.deliveryAddress,
    required this.status,
    required this.createdAt,
    this.acceptedAt,
    this.pickedUpAt,
    this.deliveredAt,
    this.notes,
    this.trackingId,
    this.negotiationData,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    // Support both model-shaped payloads and DB rows (snake_case)
    Map<String, dynamic> _safeMap(dynamic v) =>
        v is Map ? Map<String, dynamic>.from(v as Map) : <String, dynamic>{};

    double _toDouble(dynamic v, {double fallback = 0.0}) {
      if (v is num) return v.toDouble();
      if (v is String) {
        final parsed = double.tryParse(v);
        if (parsed != null) return parsed;
      }
      return fallback;
    }

    DateTime _parseDate(dynamic v, {DateTime? fallback}) {
      if (v is DateTime) return v;
      if (v is String && v.isNotEmpty) {
        final dt = DateTime.tryParse(v);
        if (dt != null) return dt;
      }
      return fallback ?? DateTime.now();
    }

    final buyerId = json['buyerId'] ?? json['buyer_id'] ?? '';
    final sellerId = json['sellerId'] ?? json['seller_id'] ?? '';
    final productJson = _safeMap(json['product']);
    final quantity = json['quantity'] ?? 0;
    final totalPrice = _toDouble(json['totalPrice'] ?? json['total_price']);
    final status = json['status'] ?? 'pending';
    final createdAtVal = json['createdAt'] ?? json['created_at'];
    final deliveryAddressJson = _safeMap(json['deliveryAddress'] ?? json['delivery_address']);
    final pickupAddressJson = _safeMap(json['pickupAddress'] ?? json['pickup_address']);

    return Order(
      id: json['id'] ?? '',
      buyerId: buyerId,
      buyerName: json['buyerName'] ?? json['buyer_name'] ?? '',
      sellerId: sellerId,
      sellerName: json['sellerName'] ?? json['seller_name'] ?? '',
      driverId: json['driverId'] ?? json['driver_id'],
      driverName: json['driverName'] ?? json['driver_name'],
      product: Product.fromJson(productJson),
      quantity: quantity,
      unitPrice: _toDouble(json['unitPrice'] ?? json['unit_price']),
      totalPrice: totalPrice,
      deliveryFee: _toDouble(json['deliveryFee'] ?? json['delivery_fee']),
      pickupAddress: Address.fromJson(pickupAddressJson),
      deliveryAddress: Address.fromJson(deliveryAddressJson),
      status: status,
      createdAt: _parseDate(createdAtVal),
      acceptedAt: (json['acceptedAt'] ?? json['accepted_at']) != null
          ? _parseDate(json['acceptedAt'] ?? json['accepted_at'])
          : null,
      pickedUpAt: (json['pickedUpAt'] ?? json['picked_up_at']) != null
          ? _parseDate(json['pickedUpAt'] ?? json['picked_up_at'])
          : null,
      deliveredAt: (json['deliveredAt'] ?? json['delivered_at']) != null
          ? _parseDate(json['deliveredAt'] ?? json['delivered_at'])
          : null,
      notes: json['notes'],
      trackingId: json['trackingId'] ?? json['tracking_id'],
      negotiationData: json['negotiationData'] is Map
          ? Map<String, dynamic>.from(json['negotiationData'] as Map)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'buyerId': buyerId,
      'buyerName': buyerName,
      'sellerId': sellerId,
      'sellerName': sellerName,
      'driverId': driverId,
      'driverName': driverName,
      'product': product.toJson(),
      'quantity': quantity,
      'unitPrice': unitPrice,
      'totalPrice': totalPrice,
      'deliveryFee': deliveryFee,
      'pickupAddress': pickupAddress.toJson(),
      'deliveryAddress': deliveryAddress.toJson(),
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'acceptedAt': acceptedAt?.toIso8601String(),
      'pickedUpAt': pickedUpAt?.toIso8601String(),
      'deliveredAt': deliveredAt?.toIso8601String(),
      'notes': notes,
      'trackingId': trackingId,
      'negotiationData': negotiationData,
    };
  }

  Order copyWith({
    String? id,
    String? buyerId,
    String? buyerName,
    String? sellerId,
    String? sellerName,
    String? driverId,
    String? driverName,
    Product? product,
    int? quantity,
    double? unitPrice,
    double? totalPrice,
    double? deliveryFee,
    Address? pickupAddress,
    Address? deliveryAddress,
    String? status,
    DateTime? createdAt,
    DateTime? acceptedAt,
    DateTime? pickedUpAt,
    DateTime? deliveredAt,
    String? notes,
    String? trackingId,
    Map<String, dynamic>? negotiationData,
  }) {
    return Order(
      id: id ?? this.id,
      buyerId: buyerId ?? this.buyerId,
      buyerName: buyerName ?? this.buyerName,
      sellerId: sellerId ?? this.sellerId,
      sellerName: sellerName ?? this.sellerName,
      driverId: driverId ?? this.driverId,
      driverName: driverName ?? this.driverName,
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      totalPrice: totalPrice ?? this.totalPrice,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      pickupAddress: pickupAddress ?? this.pickupAddress,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      pickedUpAt: pickedUpAt ?? this.pickedUpAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      notes: notes ?? this.notes,
      trackingId: trackingId ?? this.trackingId,
      negotiationData: negotiationData ?? this.negotiationData,
    );
  }

  double get grandTotal => totalPrice + deliveryFee;
}