import 'package:fetchit/models/address.dart';
import 'package:fetchit/models/package.dart';
import 'package:fetchit/models/product.dart';
import 'package:fetchit/models/delivery.dart'; // Import to use existing enums

enum DeliveryJobStatus { pending, accepted, pickedUp, enRoute, delivered, cancelled }
enum JobType { delivery, order }

class DeliveryJob {
  final String id;
  final JobType jobType; // 'delivery' or 'order'
  
  // Common fields for both types
  final String? driverId;
  final String? driverName;
  final String? driverPhone;
  final double? driverRating;
  final DeliveryJobStatus status;
  final DateTime createdAt;
  final DateTime? acceptedAt;
  final DateTime? pickedUpAt;
  final DateTime? deliveredAt;
  final String? notes;
  final String? trackingId;
  final String? proofOfDeliveryUrl;
  
  // Delivery-specific fields (when jobType == 'delivery')
  final String? senderId; // For deliveries created by sellers
  final Address? pickupLocation; // For deliveries
  final List<Address>? dropoffLocations; // For deliveries
  final Package? package; // For deliveries
  final VehicleType? vehicleType; // For deliveries - use existing enum
  final PaymentMethod? paymentMethod; // For deliveries - use existing enum
  final DateTime? scheduledTime; // For deliveries
  final double? cost; // For deliveries
  
  // Order-specific fields (when jobType == 'order')
  final String? buyerId; // For orders created by buyers
  final String? buyerName; // For orders
  final String? sellerId; // For orders
  final String? sellerName; // For orders
  final Product? product; // For orders
  final int? quantity; // For orders
  final double? unitPrice; // For orders
  final double? totalPrice; // For orders
  final double? deliveryFee; // For orders
  final Address? pickupAddress; // For orders (product location)
  final Address? deliveryAddress; // For orders (buyer's address)
  final Map<String, dynamic>? negotiationData; // For orders

  DeliveryJob({
    required this.id,
    required this.jobType,
    this.driverId,
    this.driverName,
    this.driverPhone,
    this.driverRating,
    this.status = DeliveryJobStatus.pending,
    required this.createdAt,
    this.acceptedAt,
    this.pickedUpAt,
    this.deliveredAt,
    this.notes,
    this.trackingId,
    this.proofOfDeliveryUrl,
    
    // Delivery fields
    this.senderId,
    this.pickupLocation,
    this.dropoffLocations,
    this.package,
    this.vehicleType,
    this.paymentMethod,
    this.scheduledTime,
    this.cost,
    
    // Order fields
    this.buyerId,
    this.buyerName,
    this.sellerId,
    this.sellerName,
    this.product,
    this.quantity,
    this.unitPrice,
    this.totalPrice,
    this.deliveryFee,
    this.pickupAddress,
    this.deliveryAddress,
    this.negotiationData,
  });

  // Factory constructor for delivery jobs
  factory DeliveryJob.fromDelivery({
    required String id,
    required String senderId,
    required Address pickupLocation,
    required List<Address> dropoffLocations,
    required Package package,
    required VehicleType vehicleType,
    required PaymentMethod paymentMethod,
    required DateTime scheduledTime,
    required double cost,
    DeliveryJobStatus status = DeliveryJobStatus.pending,
    String? driverId,
    String? driverName,
    String? driverPhone,
    double? driverRating,
    required DateTime createdAt,
    DateTime? completedAt, // This will be mapped to deliveredAt
    String? proofOfDeliveryUrl,
    String? notes,
  }) {
    return DeliveryJob(
      id: id,
      jobType: JobType.delivery,
      senderId: senderId,
      pickupLocation: pickupLocation,
      dropoffLocations: dropoffLocations,
      package: package,
      vehicleType: vehicleType,
      paymentMethod: paymentMethod,
      scheduledTime: scheduledTime,
      cost: cost,
      status: status,
      driverId: driverId,
      driverName: driverName,
      driverPhone: driverPhone,
      driverRating: driverRating,
      createdAt: createdAt,
      deliveredAt: completedAt, // Map completedAt to deliveredAt
      proofOfDeliveryUrl: proofOfDeliveryUrl,
      notes: notes,
    );
  }

  // Factory constructor for order jobs
  factory DeliveryJob.fromOrder({
    required String id,
    required String buyerId,
    required String buyerName,
    required String sellerId,
    required String sellerName,
    required Product product,
    required int quantity,
    required double unitPrice,
    required double totalPrice,
    required double deliveryFee,
    required Address pickupAddress,
    required Address deliveryAddress,
    String status = 'pending',
    String? driverId,
    String? driverName,
    required DateTime createdAt,
    DateTime? acceptedAt,
    DateTime? pickedUpAt,
    DateTime? deliveredAt,
    String? notes,
    String? trackingId,
    Map<String, dynamic>? negotiationData,
  }) {
    return DeliveryJob(
      id: id,
      jobType: JobType.order,
      buyerId: buyerId,
      buyerName: buyerName,
      sellerId: sellerId,
      sellerName: sellerName,
      product: product,
      quantity: quantity,
      unitPrice: unitPrice,
      totalPrice: totalPrice,
      deliveryFee: deliveryFee,
      pickupAddress: pickupAddress,
      deliveryAddress: deliveryAddress,
      status: _parseStatus(status),
      driverId: driverId,
      driverName: driverName,
      createdAt: createdAt,
      acceptedAt: acceptedAt,
      pickedUpAt: pickedUpAt,
      deliveredAt: deliveredAt,
      notes: notes,
      trackingId: trackingId,
      negotiationData: negotiationData,
    );
  }

  // Parse status string to enum
  static DeliveryJobStatus _parseStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return DeliveryJobStatus.pending;
      case 'accepted':
        return DeliveryJobStatus.accepted;
      case 'picked_up':
      case 'pickedup':
        return DeliveryJobStatus.pickedUp;
      case 'en_route':
      case 'enroute':
        return DeliveryJobStatus.enRoute;
      case 'delivered':
        return DeliveryJobStatus.delivered;
      case 'cancelled':
      case 'canceled':
        return DeliveryJobStatus.cancelled;
      default:
        return DeliveryJobStatus.pending;
    }
  }

  // Public wrapper for use outside this library
  static DeliveryJobStatus parseStatusFromString(String status) {
    return _parseStatus(status);
  }

  String get statusLabel {
    switch (status) {
      case DeliveryJobStatus.pending:
        return 'Pending';
      case DeliveryJobStatus.accepted:
        return 'Accepted';
      case DeliveryJobStatus.pickedUp:
        return 'Picked Up';
      case DeliveryJobStatus.enRoute:
        return 'En Route';
      case DeliveryJobStatus.delivered:
        return 'Delivered';
      case DeliveryJobStatus.cancelled:
        return 'Cancelled';
    }
  }

  String get vehicleTypeLabel {
    if (vehicleType == null) return 'Any Vehicle';
    switch (vehicleType!) {
      case VehicleType.motorcycle:
        return 'Motorcycle';
      case VehicleType.van:
        return 'Van';
      case VehicleType.truck:
        return 'Truck';
    }
  }

  String get paymentMethodLabel {
    if (paymentMethod == null) return 'Not Specified';
    switch (paymentMethod!) {
      case PaymentMethod.wallet:
        return 'In-app Wallet';
      case PaymentMethod.chapa:
        return 'Chapa';
      case PaymentMethod.cod:
        return 'Cash on Delivery';
    }
  }

  // Get the cost/fee for the job
  double get jobCost {
    if (jobType == JobType.delivery) {
      return cost ?? 0.0;
    } else {
      return deliveryFee ?? 0.0;
    }
  }

  // Get pickup address for the job
  String get pickupAddressText {
    if (jobType == JobType.delivery) {
      return pickupLocation?.fullAddress ?? 'Unknown';
    } else {
      return pickupAddress?.fullAddress ?? 'Unknown';
    }
  }

  // Get dropoff address for the job
  String get dropoffAddressText {
    if (jobType == JobType.delivery) {
      return dropoffLocations?.first.fullAddress ?? 'Unknown';
    } else {
      return deliveryAddress?.fullAddress ?? 'Unknown';
    }
  }

  // Get job title
  String get jobTitle {
    if (jobType == JobType.delivery) {
      return 'Delivery #${id.substring(0, 8)}';
    } else {
      return 'Order #${id.substring(0, 8)}';
    }
  }

  // Get job type label
  String get jobTypeLabel {
    if (jobType == JobType.delivery) {
      return 'Delivery Job';
    } else {
      return 'Order Delivery';
    }
  }

  Map<String, dynamic> toJson() {
    final base = {
      'id': id,
      'job_type': jobType.index,
      'driver_id': driverId,
      'driver_name': driverName,
      'driver_phone': driverPhone,
      'driver_rating': driverRating,
      'status': status.index,
      'created_at': createdAt.toIso8601String(),
      'accepted_at': acceptedAt?.toIso8601String(),
      'picked_up_at': pickedUpAt?.toIso8601String(),
      'delivered_at': deliveredAt?.toIso8601String(),
      'notes': notes,
      'tracking_id': trackingId,
      'proof_of_delivery_url': proofOfDeliveryUrl,
    };

    if (jobType == JobType.delivery) {
      base.addAll({
        'sender_id': senderId,
        'pickup_location': pickupLocation?.toJson(),
        'dropoff_locations': dropoffLocations?.map((e) => e.toJson()).toList(),
        'package': package?.toJson(),
        'vehicle_type': vehicleType?.index,
        'payment_method': paymentMethod?.index,
        'scheduled_time': scheduledTime?.toIso8601String(),
        'cost': cost,
      });
    } else {
      base.addAll({
        'buyer_id': buyerId,
        'buyer_name': buyerName,
        'seller_id': sellerId,
        'seller_name': sellerName,
        'product': product?.toJson(),
        'quantity': quantity,
        'unit_price': unitPrice,
        'total_price': totalPrice,
        'delivery_fee': deliveryFee,
        'pickup_address': pickupAddress?.toJson(),
        'delivery_address': deliveryAddress?.toJson(),
        'negotiation_data': negotiationData,
      });
    }

    return base;
  }

  factory DeliveryJob.fromJson(Map<String, dynamic> json) {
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

    final jobType = JobType.values[json['job_type'] ?? json['jobType'] ?? 0];
    final status = DeliveryJobStatus.values[json['status'] ?? 0];
    final createdAt = _parseDate(json['created_at'] ?? json['createdAt']);
    final acceptedAt = _parseDate(json['accepted_at'] ?? json['acceptedAt']);
    final pickedUpAt = _parseDate(json['picked_up_at'] ?? json['pickedUpAt']);
    final deliveredAt = _parseDate(json['delivered_at'] ?? json['deliveredAt']);

    if (jobType == JobType.delivery) {
      // Parse delivery job
      final pickupLocationJson = _safeMap(json['pickup_location'] ?? json['pickupLocation']);
      final dropoffLocationsJson = json['dropoff_locations'] ?? json['dropoffLocations'] ?? [];
      final packageJson = _safeMap(json['package']);
      final vehicleTypeIndex = json['vehicle_type'] ?? json['vehicleType'] ?? 0;
      final paymentMethodIndex = json['payment_method'] ?? json['paymentMethod'] ?? 0;
      final scheduledTime = _parseDate(json['scheduled_time'] ?? json['scheduledTime']);
      final cost = _toDouble(json['cost']);

      return DeliveryJob(
        id: json['id'] ?? '',
        jobType: jobType,
        status: status,
        createdAt: createdAt,
        acceptedAt: acceptedAt,
        pickedUpAt: pickedUpAt,
        deliveredAt: deliveredAt,
        notes: json['notes'],
        trackingId: json['tracking_id'] ?? json['trackingId'],
        proofOfDeliveryUrl: json['proof_of_delivery_url'] ?? json['proofOfDeliveryUrl'],
        driverId: json['driver_id'] ?? json['driverId'],
        driverName: json['driver_name'] ?? json['driverName'],
        driverPhone: json['driver_phone'] ?? json['driverPhone'],
        driverRating: _toDouble(json['driver_rating'] ?? json['driverRating']),
        
        // Delivery fields
        senderId: json['sender_id'] ?? json['senderId'],
        pickupLocation: Address.fromJson(pickupLocationJson),
        dropoffLocations: (dropoffLocationsJson as List)
            .map((e) => Address.fromJson(_safeMap(e)))
            .toList(),
        package: Package.fromJson(packageJson),
        vehicleType: VehicleType.values[vehicleTypeIndex is int ? vehicleTypeIndex : 0],
        paymentMethod: PaymentMethod.values[paymentMethodIndex is int ? paymentMethodIndex : 0],
        scheduledTime: scheduledTime,
        cost: cost,
      );
    } else {
      // Parse order job
      final productJson = _safeMap(json['product']);
      final pickupAddressJson = _safeMap(json['pickup_address'] ?? json['pickupAddress']);
      final deliveryAddressJson = _safeMap(json['delivery_address'] ?? json['deliveryAddress']);
      final quantity = json['quantity'] ?? 0;
      final totalPrice = _toDouble(json['total_price'] ?? json['totalPrice']);
      final deliveryFee = _toDouble(json['delivery_fee'] ?? json['deliveryFee']);

      return DeliveryJob(
        id: json['id'] ?? '',
        jobType: jobType,
        status: status,
        createdAt: createdAt,
        acceptedAt: acceptedAt,
        pickedUpAt: pickedUpAt,
        deliveredAt: deliveredAt,
        notes: json['notes'],
        trackingId: json['tracking_id'] ?? json['trackingId'],
        proofOfDeliveryUrl: json['proof_of_delivery_url'] ?? json['proofOfDeliveryUrl'],
        driverId: json['driver_id'] ?? json['driverId'],
        driverName: json['driver_name'] ?? json['driverName'],
        driverPhone: json['driver_phone'] ?? json['driverPhone'],
        driverRating: _toDouble(json['driver_rating'] ?? json['driverRating']),
        
        // Order fields
        buyerId: json['buyer_id'] ?? json['buyerId'],
        buyerName: json['buyer_name'] ?? json['buyerName'],
        sellerId: json['seller_id'] ?? json['sellerId'],
        sellerName: json['seller_name'] ?? json['sellerName'],
        product: Product.fromJson(productJson),
        quantity: quantity,
        unitPrice: _toDouble(json['unit_price'] ?? json['unitPrice']),
        totalPrice: totalPrice,
        deliveryFee: deliveryFee,
        pickupAddress: Address.fromJson(pickupAddressJson),
        deliveryAddress: Address.fromJson(deliveryAddressJson),
        negotiationData: json['negotiation_data'] ?? json['negotiationData'],
      );
    }
  }
}
