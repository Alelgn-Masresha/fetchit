import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fetchit/models/delivery.dart';
import 'package:fetchit/models/address.dart';
import 'package:fetchit/models/package.dart';
import 'package:uuid/uuid.dart';

class DeliveryService {
  static const String _deliveriesKey = 'deliveries';
  static const String _savedAddressesKey = 'saved_addresses';

  static Future<List<Delivery>> getDeliveries(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final deliveriesJson = prefs.getStringList(_deliveriesKey) ?? [];
    
    return deliveriesJson
        .map((json) => Delivery.fromJson(jsonDecode(json)))
        .where((delivery) => delivery.senderId == userId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  static Future<void> createDelivery(Delivery delivery) async {
    final prefs = await SharedPreferences.getInstance();
    final deliveriesJson = prefs.getStringList(_deliveriesKey) ?? [];
    
    deliveriesJson.add(jsonEncode(delivery.toJson()));
    await prefs.setStringList(_deliveriesKey, deliveriesJson);
  }

  static Future<void> updateDeliveryStatus(String deliveryId, DeliveryStatus status) async {
    final prefs = await SharedPreferences.getInstance();
    final deliveriesJson = prefs.getStringList(_deliveriesKey) ?? [];
    
    final updatedDeliveries = deliveriesJson.map((json) {
      final delivery = Delivery.fromJson(jsonDecode(json));
      if (delivery.id == deliveryId) {
        final updatedDelivery = Delivery(
          id: delivery.id,
          senderId: delivery.senderId,
          pickupLocation: delivery.pickupLocation,
          dropoffLocations: delivery.dropoffLocations,
          package: delivery.package,
          vehicleType: delivery.vehicleType,
          paymentMethod: delivery.paymentMethod,
          scheduledTime: delivery.scheduledTime,
          status: status,
          cost: delivery.cost,
          driverId: delivery.driverId,
          driverName: delivery.driverName,
          driverPhone: delivery.driverPhone,
          driverRating: delivery.driverRating,
          createdAt: delivery.createdAt,
          completedAt: status == DeliveryStatus.delivered ? DateTime.now() : null,
          proofOfDeliveryUrl: delivery.proofOfDeliveryUrl,
          notes: delivery.notes,
        );
        return jsonEncode(updatedDelivery.toJson());
      }
      return json;
    }).toList();
    
    await prefs.setStringList(_deliveriesKey, updatedDeliveries);
  }

  static Future<List<Address>> getSavedAddresses(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final addressesJson = prefs.getStringList('${_savedAddressesKey}_$userId') ?? [];
    
    return addressesJson
        .map((json) => Address.fromJson(jsonDecode(json)))
        .toList();
  }

  static Future<void> saveAddress(String userId, Address address) async {
    final prefs = await SharedPreferences.getInstance();
    final addressesJson = prefs.getStringList('${_savedAddressesKey}_$userId') ?? [];
    
    final savedAddress = Address(
      id: address.id,
      label: address.label,
      fullAddress: address.fullAddress,
      latitude: address.latitude,
      longitude: address.longitude,
      instructions: address.instructions,
      isSaved: true,
    );
    
    addressesJson.add(jsonEncode(savedAddress.toJson()));
    await prefs.setStringList('${_savedAddressesKey}_$userId', addressesJson);
  }

  static double calculateDeliveryCost(Address pickup, List<Address> dropoffs, VehicleType vehicleType, Package package) {
    double baseCost = 50.0;
    double distanceMultiplier = 1.0;
    double vehicleMultiplier = 1.0;
    double weightMultiplier = 1.0;

    switch (vehicleType) {
      case VehicleType.motorcycle:
        vehicleMultiplier = 1.0;
        break;
      case VehicleType.van:
        vehicleMultiplier = 1.5;
        break;
      case VehicleType.truck:
        vehicleMultiplier = 2.0;
        break;
    }

    if (package.weight > 30) weightMultiplier = 2.0;
    else if (package.weight > 15) weightMultiplier = 1.5;
    else if (package.weight > 5) weightMultiplier = 1.2;

    double totalDistance = 0;
    for (final dropoff in dropoffs) {
      totalDistance += _calculateDistance(pickup.latitude, pickup.longitude, dropoff.latitude, dropoff.longitude);
    }

    distanceMultiplier = 1 + (totalDistance / 10);

    double totalCost = baseCost * vehicleMultiplier * weightMultiplier * distanceMultiplier;
    
    if (dropoffs.length > 1) {
      totalCost += (dropoffs.length - 1) * 25;
    }

    return double.parse(totalCost.toStringAsFixed(2));
  }

  static double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371;
    double dLat = (lat2 - lat1) * (pi / 180);
    double dLon = (lon2 - lon1) * (pi / 180);
    
    double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * (pi / 180)) * cos(lat2 * (pi / 180)) *
        sin(dLon / 2) * sin(dLon / 2);
    double c = 2 * asin(sqrt(a));
    
    return earthRadius * c;
  }

  static List<Delivery> generateSampleDeliveries(String userId) {
    final random = Random();
    final uuid = const Uuid();
    
    final samplePickups = [
      Address(
        id: uuid.v4(),
        label: 'Main Warehouse',
        fullAddress: 'Megenagna, Addis Ababa',
        latitude: 9.0317,
        longitude: 38.7467,
      ),
      Address(
        id: uuid.v4(),
        label: 'Shop Location',
        fullAddress: 'Piassa, Addis Ababa',
        latitude: 9.0458,
        longitude: 38.7578,
      ),
    ];

    final sampleDropoffs = [
      Address(
        id: uuid.v4(),
        label: 'Customer Location',
        fullAddress: 'Bole Atlas, Addis Ababa',
        latitude: 8.9806,
        longitude: 38.7578,
      ),
      Address(
        id: uuid.v4(),
        label: 'Office Building',
        fullAddress: 'CMC, Addis Ababa',
        latitude: 9.0054,
        longitude: 38.7636,
      ),
    ];

    return List.generate(5, (index) {
      final pickup = samplePickups[random.nextInt(samplePickups.length)];
      final dropoff = sampleDropoffs[random.nextInt(sampleDropoffs.length)];
      final vehicleType = VehicleType.values[random.nextInt(VehicleType.values.length)];
      final packageModel = Package(
        id: uuid.v4(),
        size: PackageSize.values[random.nextInt(PackageSize.values.length)],
        weight: 5.0 + random.nextDouble() * 25,
        description: ['Electronics', 'Documents', 'Food Items', 'Clothing'][random.nextInt(4)],
        isFragile: random.nextBool(),
      );

      final cost = calculateDeliveryCost(pickup, [dropoff], vehicleType, packageModel);

      return Delivery(
        id: uuid.v4(),
        senderId: userId,
        pickupLocation: pickup,
        dropoffLocations: [dropoff],
        package: packageModel,
        vehicleType: vehicleType,
        paymentMethod: PaymentMethod.values[random.nextInt(PaymentMethod.values.length)],
        scheduledTime: DateTime.now().add(Duration(hours: random.nextInt(24))),
        status: DeliveryStatus.values[random.nextInt(DeliveryStatus.values.length - 1)],
        cost: cost,
        driverId: random.nextBool() ? uuid.v4() : null,
        driverName: random.nextBool() ? ['Ahmed Ali', 'Meron Tadesse', 'Samuel Bekele'][random.nextInt(3)] : null,
        driverPhone: random.nextBool() ? '+251911234567' : null,
        driverRating: random.nextBool() ? 4.0 + random.nextDouble() : null,
        createdAt: DateTime.now().subtract(Duration(days: index)),
      );
    });
  }
}