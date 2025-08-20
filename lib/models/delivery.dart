import 'package:fetchit/models/address.dart';
import 'package:fetchit/models/package.dart';

enum DeliveryStatus { pending, accepted, pickedUp, enRoute, delivered, cancelled }

enum VehicleType { motorcycle, van, truck }

enum PaymentMethod { wallet, chapa, cod }

class Delivery {
  final String id;
  final String senderId;
  final Address pickupLocation;
  final List<Address> dropoffLocations;
  final Package package;
  final VehicleType vehicleType;
  final PaymentMethod paymentMethod;
  final DateTime scheduledTime;
  final DeliveryStatus status;
  final double cost;
  final String? driverId;
  final String? driverName;
  final String? driverPhone;
  final double? driverRating;
  final DateTime createdAt;
  final DateTime? completedAt;
  final String? proofOfDeliveryUrl;
  final String? notes;

  Delivery({
    required this.id,
    required this.senderId,
    required this.pickupLocation,
    required this.dropoffLocations,
    required this.package,
    required this.vehicleType,
    required this.paymentMethod,
    required this.scheduledTime,
    this.status = DeliveryStatus.pending,
    required this.cost,
    this.driverId,
    this.driverName,
    this.driverPhone,
    this.driverRating,
    required this.createdAt,
    this.completedAt,
    this.proofOfDeliveryUrl,
    this.notes,
  });

  String get statusLabel {
    switch (status) {
      case DeliveryStatus.pending:
        return 'Pending';
      case DeliveryStatus.accepted:
        return 'Accepted';
      case DeliveryStatus.pickedUp:
        return 'Picked Up';
      case DeliveryStatus.enRoute:
        return 'En Route';
      case DeliveryStatus.delivered:
        return 'Delivered';
      case DeliveryStatus.cancelled:
        return 'Cancelled';
    }
  }

  String get vehicleTypeLabel {
    switch (vehicleType) {
      case VehicleType.motorcycle:
        return 'Motorcycle';
      case VehicleType.van:
        return 'Van';
      case VehicleType.truck:
        return 'Truck';
    }
  }

  String get paymentMethodLabel {
    switch (paymentMethod) {
      case PaymentMethod.wallet:
        return 'In-app Wallet';
      case PaymentMethod.chapa:
        return 'Chapa';
      case PaymentMethod.cod:
        return 'Cash on Delivery';
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'senderId': senderId,
    'pickupLocation': pickupLocation.toJson(),
    'dropoffLocations': dropoffLocations.map((e) => e.toJson()).toList(),
    'package': package.toJson(),
    'vehicleType': vehicleType.index,
    'paymentMethod': paymentMethod.index,
    'scheduledTime': scheduledTime.toIso8601String(),
    'status': status.index,
    'cost': cost,
    'driverId': driverId,
    'driverName': driverName,
    'driverPhone': driverPhone,
    'driverRating': driverRating,
    'createdAt': createdAt.toIso8601String(),
    'completedAt': completedAt?.toIso8601String(),
    'proofOfDeliveryUrl': proofOfDeliveryUrl,
    'notes': notes,
  };

  factory Delivery.fromJson(Map<String, dynamic> json) {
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

    final pickupLocationJson = _safeMap(json['pickupLocation'] ?? json['pickup_location']);
    final dropoffLocationsJson = json['dropoffLocations'] ?? json['dropoff_locations'] ?? [];
    final packageJson = _safeMap(json['package'] ?? json['package_details']);
    final vehicleTypeIndex = json['vehicleType'] ?? json['vehicle_type'] ?? 0;
    final paymentMethodIndex = json['paymentMethod'] ?? json['payment_method'] ?? 0;
    final statusIndex = json['status'] ?? 0;
    final cost = _toDouble(json['cost']);
    final scheduledTime = _parseDate(json['scheduledTime'] ?? json['scheduled_time']);
    final createdAt = _parseDate(json['createdAt'] ?? json['created_at']);
    final completedAt = _parseDate(json['completedAt'] ?? json['completed_at']);

    return Delivery(
      id: json['id'] ?? '',
      senderId: json['senderId'] ?? json['sender_id'] ?? '',
      pickupLocation: Address.fromJson(pickupLocationJson),
      dropoffLocations: (dropoffLocationsJson as List)
          .map((e) => Address.fromJson(_safeMap(e)))
          .toList(),
      package: Package.fromJson(packageJson),
      vehicleType: VehicleType.values[vehicleTypeIndex is int ? vehicleTypeIndex : 0],
      paymentMethod: PaymentMethod.values[paymentMethodIndex is int ? paymentMethodIndex : 0],
      scheduledTime: scheduledTime,
      status: DeliveryStatus.values[statusIndex is int ? statusIndex : 0],
      cost: cost,
      driverId: json['driverId'] ?? json['driver_id'],
      driverName: json['driverName'] ?? json['driver_name'],
      driverPhone: json['driverPhone'] ?? json['driver_phone'],
      driverRating: _toDouble(json['driverRating'] ?? json['driver_rating']),
      createdAt: createdAt,
      completedAt: completedAt,
      proofOfDeliveryUrl: json['proofOfDeliveryUrl'] ?? json['proof_of_delivery_url'],
      notes: json['notes'],
    );
  }
}