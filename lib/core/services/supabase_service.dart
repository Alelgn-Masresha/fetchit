import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:convert';
import '../config/supabase_config.dart';
import '../../models/user.dart';
import '../../models/product.dart';
import '../../models/order.dart';
import '../../models/delivery.dart';
import '../../models/delivery_job.dart';
import '../../models/address.dart';
import '../../models/package.dart';

class SupabaseService {
  static final SupabaseClient _client = Supabase.instance.client;
  // Recursively cast dynamic-keyed maps/lists to Map<String, dynamic>
 static Map<String, dynamic> _deepCastToStringKeyedMap(Map<dynamic, dynamic> source) {
  final map = <String, dynamic>{};
  source.forEach((key, value) {
    if (key is! String) {
      throw ArgumentError('Invalid key type: ${key.runtimeType}');
    }
    if (value is Map) {
      map[key] = _deepCastToStringKeyedMap(value as Map<dynamic, dynamic>);
    } else if (value is List) {
      map[key] = value
          .map((element) => element is Map
              ? _deepCastToStringKeyedMap(element as Map<dynamic, dynamic>)
              : element)
          .toList();
    } else {
      map[key] = value;
    }
  });
  return map;
}
  
  // Convert deliveries DB row (snake_case + jsonb) into Delivery model-shaped map (camelCase)
  static Map<String, dynamic> _deliveryDbToModel(Map<String, dynamic> db) {
    final createdAtStr = (db['created_at'] ?? DateTime.now().toIso8601String()).toString();
    final pickup = (db['pickup_location'] is Map)
        ? Map<String, dynamic>.from(db['pickup_location'] as Map)
        : <String, dynamic>{};
    final dropoff = (db['dropoff_location'] is Map)
        ? Map<String, dynamic>.from(db['dropoff_location'] as Map)
        : <String, dynamic>{};
    final pkg = (db['package_details'] is Map)
        ? Map<String, dynamic>.from(db['package_details'] as Map)
        : <String, dynamic>{};

    int _vehicleTypeToIndex(String? value) {
      final v = (value ?? '').toLowerCase();
      if (v.contains('motor')) return 0; // motorcycle
      if (v.contains('truck')) return 2; // truck
      // default car/van -> van
      return 1; // van
    }

    int _statusToIndex(String? value) {
      switch ((value ?? '').toLowerCase()) {
        case 'pending':
          return 0;
        case 'accepted':
          return 1;
        case 'pickedup':
        case 'picked_up':
        case 'picked up':
          return 2;
        case 'enroute':
        case 'en_route':
        case 'on the way':
          return 3;
        case 'delivered':
          return 4;
        case 'cancelled':
        case 'canceled':
          return 5;
        default:
          return 0;
      }
    }

    int _sizeIndexFromWeight(num? weight) {
      final w = (weight ?? 0).toDouble();
      if (w < 5) return 0; // small
      if (w < 15) return 1; // medium
      if (w < 30) return 2; // large
      return 3; // extraLarge
    }

    final weight = (pkg['weight'] is num) ? (pkg['weight'] as num).toDouble() : 0.0;
    final isFragile = (() {
      final type = (pkg['type'] ?? pkg['package_type'] ?? '').toString().toLowerCase();
      if (pkg['isFragile'] is bool) return pkg['isFragile'] as bool;
      return type.contains('fragile');
    })();

    Map<String, dynamic> _addressDbToModel(Map<String, dynamic> dbAddr) {
      return {
        'id': dbAddr['id'] ?? '',
        'label': dbAddr['label'] ?? '',
        'fullAddress': dbAddr['fullAddress'] ?? dbAddr['full_address'] ?? '',
        'latitude': (dbAddr['latitude'] is num) ? (dbAddr['latitude'] as num).toDouble() : 0.0,
        'longitude': (dbAddr['longitude'] is num) ? (dbAddr['longitude'] as num).toDouble() : 0.0,
        'instructions': dbAddr['instructions'],
        'isSaved': dbAddr['isSaved'] ?? false,
      };
    }

    final pickupModel = _addressDbToModel(pickup);
    final dropoffModel = _addressDbToModel(dropoff);

    return {
      'id': db['id'] ?? '',
      'senderId': db['seller_id'] ?? db['sender_id'] ?? '',
      'pickupLocation': pickupModel,
      'dropoffLocations': [dropoffModel],
      'package': {
        'id': pkg['id'] ?? '',
        'size': _sizeIndexFromWeight(weight),
        'weight': weight,
        'description': pkg['description'] ?? '',
        'isFragile': isFragile,
        'specialInstructions': pkg['specialInstructions'] ?? pkg['special_instructions'],
      },
      'vehicleType': _vehicleTypeToIndex(db['vehicle_type']?.toString()),
      'paymentMethod': 0, // default wallet (not stored in DB)
      'scheduledTime': createdAtStr,
      'status': _statusToIndex(db['status']?.toString()),
      'cost': (db['cost'] is num) ? (db['cost'] as num).toDouble() : 0.0,
      'driverId': db['driver_id'],
      'driverName': db['driver_name'],
      'driverPhone': db['driver_phone'],
      'driverRating': (db['driver_rating'] is num) ? (db['driver_rating'] as num).toDouble() : null,
      'createdAt': createdAtStr,
      'completedAt': db['completed_at']?.toString(),
      'proofOfDeliveryUrl': db['proof_of_delivery_url'],
      'notes': db['notes'],
    };
  }
  
  // Mapping helpers between DB snake_case and model camelCase
  static Map<String, dynamic> _productDbToModel(Map<String, dynamic> db) {
    return {
      'id': db['id'],
      'name': db['name'],
      'description': db['description'],
      'price': db['price'],
      'quantity': db['quantity'],
      'category': db['category'],
      'sellerId': db['seller_id'],
      'sellerName': db['seller_name'],
      'location': db['location'],
      'images': db['images'] ?? [],
      'rating': db['rating'] ?? 0,
      'reviewCount': db['review_count'] ?? 0,
      'createdAt': db['created_at'],
      'isAvailable': db['is_available'] ?? true,
      'isNegotiable': db['is_negotiable'] ?? false,
    };
  }
  
  static Map<String, dynamic> _productModelToDb(Map<String, dynamic> model) {
    final map = <String, dynamic>{
      'name': model['name'],
      'description': model['description'],
      'price': model['price'],
      'quantity': model['quantity'],
      'category': model['category'],
      'seller_id': model['sellerId'],
      'seller_name': model['sellerName'],
      'location': model['location'],
      'images': model['images'] ?? [],
      'rating': model['rating'] ?? 0,
      'review_count': model['reviewCount'] ?? 0,
      'created_at': model['createdAt'] ?? DateTime.now().toIso8601String(),
      'is_available': model['isAvailable'] ?? true,
      'is_negotiable': model['isNegotiable'] ?? false,
    };
    if (model['id'] != null && (model['id'] as String).isNotEmpty) {
      map['id'] = model['id'];
    }
    return map;
  }

  // Orders mapping (model -> DB snake_case)
  static Map<String, dynamic> _orderModelToDb(Order order) {
    return {
      'buyer_id': order.buyerId,
      'seller_id': order.sellerId,
      'product_id': order.product.id,
      'quantity': order.quantity,
      'total_price': order.totalPrice,
      'status': order.status,
      'delivery_address': order.deliveryAddress.toJson(),
      'created_at': order.createdAt.toIso8601String(),
      // 'driver_id': order.driverId, // REMOVE from creation
      // Do NOT store driver_name in orders (column does not exist)
    };
  }
  
  // User operations
  static Future<AppUser?> getUserById(String userId) async {
    try {
      final response = await _client
          .from(SupabaseConfig.usersTable)
          .select()
          .eq('id', userId)
          .maybeSingle();
      if (response == null) return null;
      return AppUser.fromJson(response);
    } catch (e) {
      print('Error getting user: $e');
      return null;
    }
  }
  
  static Future<AppUser?> getUserByEmail(String email) async {
    try {
      final response = await _client
          .from(SupabaseConfig.usersTable)
          .select()
          .eq('email', email)
          .maybeSingle();
      if (response == null) return null;
      return AppUser.fromJson(response);
    } catch (e) {
      print('Error getting user by email: $e');
      return null;
    }
  }
  
  static Future<bool> createUser(AppUser user) async {
    try {
      // Map to DB snake_case
      final dbUser = {
        'id': user.id,
        'name': user.name,
        'email': user.email,
        'phone': user.phone,
        'roles': user.roles,
        'created_at': user.createdAt.toIso8601String(),
        'business_id': user.businessId,
        'business_name': user.businessName,
        'vehicle_type': user.vehicleType,
        'address': user.address,
        'profile_image_url': user.profileImageUrl,
        'rating': user.rating,
        'total_deliveries': user.totalDeliveries,
      };
      await _client
          .from(SupabaseConfig.usersTable)
          .insert(dbUser);
      return true;
    } catch (e) {
      print('Error creating user: $e');
      return false;
    }
  }
  
  static Future<bool> updateUser(AppUser user) async {
    try {
      final dbUser = {
        'name': user.name,
        'email': user.email,
        'phone': user.phone,
        'roles': user.roles,
        'business_id': user.businessId,
        'business_name': user.businessName,
        'vehicle_type': user.vehicleType,
        'address': user.address,
        'profile_image_url': user.profileImageUrl,
        'rating': user.rating,
        'total_deliveries': user.totalDeliveries,
      };
      await _client
          .from(SupabaseConfig.usersTable)
          .update(dbUser)
          .eq('id', user.id);
      return true;
    } catch (e) {
      print('Error updating user: $e');
      return false;
    }
  }
  
  // Product operations
  static Future<List<Product>> getProducts() async {
    try {
      final response = await _client
          .from(SupabaseConfig.productsTable)
          .select()
          .order('created_at', ascending: false);
      
      return response.map((json) => Product.fromJson(_productDbToModel(json))).toList();
    } catch (e) {
      print('Error getting products: $e');
      return [];
    }
  }
  
  static Future<List<Product>> getProductsBySeller(String sellerId) async {
    try {
      final response = await _client
          .from(SupabaseConfig.productsTable)
          .select()
          .eq('seller_id', sellerId)
          .order('created_at', ascending: false);
      
      return response.map((json) => Product.fromJson(_productDbToModel(json))).toList();
    } catch (e) {
      print('Error getting seller products: $e');
      return [];
    }
  }
  
  static Future<Product?> getProductById(String productId) async {
    try {
      final response = await _client
          .from(SupabaseConfig.productsTable)
          .select()
          .eq('id', productId)
          .single();
      
      return Product.fromJson(_productDbToModel(response));
    } catch (e) {
      print('Error getting product: $e');
      return null;
    }
  }
  
  static Future<bool> createProduct(Product product) async {
    try {
      await _client
          .from(SupabaseConfig.productsTable)
          .insert(_productModelToDb(product.toJson()));
      return true;
    } catch (e) {
      print('Error creating product: $e');
      return false;
    }
  }

  static Future<bool> createProductFromDbMap(Map<String, dynamic> dbProduct) async {
    try {
      await _client
          .from(SupabaseConfig.productsTable)
          .insert(dbProduct);
      return true;
    } catch (e) {
      print('Error creating product (db map): $e');
      return false;
    }
  }
  
  static Future<bool> updateProduct(Product product) async {
    try {
      await _client
          .from(SupabaseConfig.productsTable)
          .update(_productModelToDb(product.toJson()))
          .eq('id', product.id);
      return true;
    } catch (e) {
      print('Error updating product: $e');
      return false;
    }
  }
  
  static Future<bool> deleteProduct(String productId) async {
    try {
      await _client
          .from(SupabaseConfig.productsTable)
          .delete()
          .eq('id', productId);
      return true;
    } catch (e) {
      print('Error deleting product: $e');
      return false;
    }
  }
  
  // Order operations
static Future<List<Order>> getOrdersByBuyer(String buyerId) async {
  try {
    final response = await _client
        .from(SupabaseConfig.ordersTable)
        .select()
        .eq('buyer_id', buyerId)
        .order('created_at', ascending: false);
    final rows = (response as List).cast<dynamic>();

    // Hydrate product details for each order
    final productIds = <String>{};
    for (final r in rows) {
      final m = Map<String, dynamic>.from(r as Map);
      final pid = m['product_id']?.toString();
      if (pid != null && pid.isNotEmpty) productIds.add(pid);
    }

    final Map<String, Product> productById = {};
    if (productIds.isNotEmpty) {
      final productsResp = await _client
          .from(SupabaseConfig.productsTable)
          .select()
          .inFilter('id', productIds.toList());
      for (final p in productsResp) {
        final prod = Product.fromJson(
          _productDbToModel(Map<String, dynamic>.from(p as Map)),
        );
        productById[prod.id] = prod;
      }
    }

    final List<Order> orders = [];
    for (final r in rows) {
      final map = Map<String, dynamic>.from(r as Map);
      final pid = map['product_id']?.toString();
      final prod = pid != null ? productById[pid] : null;
      if (prod != null) {
        map['product'] = prod.toJson();
        map['seller_name'] = prod.sellerName;
      }
      orders.add(
        Order.fromJson(
          _deepCastToStringKeyedMap(map),
        ),
      );
    }

    return orders;
  } catch (e) {
    print('Error getting buyer orders: $e');
    return [];
  }
}
  
 static Future<List<Order>> getOrdersBySeller(String sellerId) async {
  try {
    final response = await _client
        .from(SupabaseConfig.ordersTable)
        .select()
        .eq('seller_id', sellerId)
        .order('created_at', ascending: false);
    print('response: $response');

    final rows = (response as List).cast<dynamic>();

    // Hydrate product details for each order
    final productIds = <String>{};
    final buyerIds = <String>{};
    for (final r in rows) {
      final m = Map<String, dynamic>.from(r as Map);
      final pid = m['product_id']?.toString();
      final bid = m['buyer_id']?.toString();
      if (pid != null && pid.isNotEmpty) productIds.add(pid);
      if (bid != null && bid.isNotEmpty) buyerIds.add(bid);
    }

    final Map<String, Product> productById = {};
    if (productIds.isNotEmpty) {
      final productsResp = await _client
          .from(SupabaseConfig.productsTable)
          .select()
          .inFilter('id', productIds.toList());
      for (final p in productsResp) {
        final prod = Product.fromJson(
          _productDbToModel(Map<String, dynamic>.from(p as Map)),
        );
        productById[prod.id] = prod;
      }
    }

    // Hydrate buyer details for each order
    final Map<String, String> buyerNameById = {};
    if (buyerIds.isNotEmpty) {
      final buyersResp = await _client
          .from(SupabaseConfig.usersTable)
          .select('id, name')
          .inFilter('id', buyerIds.toList());
      for (final b in buyersResp) {
        final buyer = Map<String, dynamic>.from(b as Map);
        final bid = buyer['id']?.toString();
        final name = buyer['name']?.toString() ?? 'Unknown';
        if (bid != null && bid.isNotEmpty) buyerNameById[bid] = name;
      }
    }

    final List<Order> orders = [];
    for (final r in rows) {
      final map = Map<String, dynamic>.from(r as Map);
      final pid = map['product_id']?.toString();
      final bid = map['buyer_id']?.toString();
      final prod = pid != null ? productById[pid] : null;
      final buyerName = bid != null ? buyerNameById[bid] : 'Unknown';
      
      if (prod != null) {
        map['product'] = prod.toJson();
        map['seller_name'] = prod.sellerName;
      }
      map['buyer_name'] = buyerName;
      
      orders.add(
        Order.fromJson(
          _deepCastToStringKeyedMap(map),
        ),
      );
    }

    return orders;
  } catch (e) {
    print('Error getting seller orders: $e');
    return [];
  }
}
  
  static Future<String?> createOrder(Order order) async {
    try {
      final payload = Map<String, dynamic>.from(_orderModelToDb(order));
      final response = await _client
          .from(SupabaseConfig.ordersTable)
          .insert(payload)
          .select('id')
          .single();
      final insertedId = response['id']?.toString();
      return insertedId;
    } catch (e) {
      print('Error creating order: $e');
      return null;
    }
  }
  
  static Future<bool> updateOrderStatus(String orderId, String status) async {
    try {
      print('Updating order $orderId to status $status');
      final response = await _client
          .from(SupabaseConfig.ordersTable)
          .update({'status': status})
          .eq('id', orderId)
          .select('id');
      print('Update response: $response');
      if (response is List && response.isEmpty) {
        print('Warning: No order found with id $orderId');
        return false;
      }
      return true;
    } catch (e) {
      print('Error updating order status: $e');
      return false;
    }
  }
  
  // Delivery operations
  static Future<List<Delivery>> getDeliveriesBySeller(String sellerId) async {
    try {
      final response = await _client
          .from(SupabaseConfig.deliveriesTable)
          .select()
          .eq('seller_id', sellerId)
          .order('created_at', ascending: false);
      
      return (response as List)
          .map((row) => Delivery.fromJson(
                _deliveryDbToModel(
                  _deepCastToStringKeyedMap(Map<String, dynamic>.from(row)),
                ),
              ))
          .toList();
    } catch (e) {
      print('Error getting seller deliveries: $e');
      return [];
    }
  }
  
  static Future<List<Delivery>> getDeliveriesByDriver(String driverId) async {
    try {
      final response = await _client
          .from(SupabaseConfig.deliveriesTable)
          .select()
          .eq('driver_id', driverId)
          .order('created_at', ascending: false);
      
      return (response as List)
          .map((row) => Delivery.fromJson(
                _deliveryDbToModel(
                  _deepCastToStringKeyedMap(Map<String, dynamic>.from(row)),
                ),
              ))
          .toList();
    } catch (e) {
      print('Error getting driver deliveries: $e');
      return [];
    }
  }
  
  static Future<bool> createDelivery(Delivery delivery) async {
    try {
      await _client
          .from(SupabaseConfig.deliveriesTable)
          .insert({
            'id': delivery.id,
            'seller_id': delivery.senderId,
            'driver_id': delivery.driverId,
            'pickup_location': delivery.pickupLocation.toJson(),
            'dropoff_location': delivery.dropoffLocations.isNotEmpty ? delivery.dropoffLocations.first.toJson() : null,
            'package_details': delivery.package.toJson(),
            'vehicle_type': delivery.vehicleTypeLabel,
            'status': delivery.statusLabel,
            'created_at': delivery.createdAt.toIso8601String(),
          });
      return true;
    } catch (e) {
      print('Error creating delivery: $e');
      return false;
    }
  }

  static Future<bool> createDeliveryFromDbMap(Map<String, dynamic> dbDelivery) async {
    try {
      await _client
          .from(SupabaseConfig.deliveriesTable)
          .insert(dbDelivery);
      return true;
    } catch (e) {
      print('Error creating delivery (db map): $e');
      return false;
    }
  }
  
  static Future<bool> updateDeliveryStatus(String deliveryId, String status) async {
    try {
      await _client
          .from(SupabaseConfig.deliveriesTable)
          .update({'status': status})
          .eq('id', deliveryId);
      return true;
    } catch (e) {
      print('Error updating delivery status: $e');
      return false;
    }
  }
  
  // Driver operations
  static Future<List<Map<String, dynamic>>> getAvailableDrivers(String vehicleType) async {
    try {
      final response = await _client
          .from(SupabaseConfig.driversTable)
          .select()
          .eq('vehicle_type', vehicleType)
          .eq('status', 'Available');
      final List<Map<String, dynamic>> drivers = [];
      for (final row in response) {
        final user = await _client
            .from(SupabaseConfig.usersTable)
            .select('name')
            .eq('id', row['user_id'])
            .maybeSingle();
        drivers.add({
          'id': row['user_id'],
          'name': user != null ? (user['name'] ?? 'Unknown') : 'Unknown',
          'vehicle': row['vehicle_type'],
          'rating': row['rating'],
          'status': row['status'],
        });
      }
      return drivers;
    } catch (e) {
      print('Error getting available drivers: $e');
      return [];
    }
  }
  
  // Get available deliveries (pending, not yet assigned to any driver)
  Future<List<Delivery>> getAvailableDeliveries() async {
    try {
      final response = await _client
          .from(SupabaseConfig.deliveriesTable)
          .select()
          .isFilter('driver_id', null) // Not assigned to any driver
          .eq('status', 'pending')
          .order('created_at', ascending: false);

      return (response as List)
          .map((row) => Delivery.fromJson(
                _deepCastToStringKeyedMap(Map<String, dynamic>.from(row)),
              ))
          .toList();
    } catch (e) {
      print('Error getting available deliveries: $e');
      return [];
    }
  }

  // Get deliveries assigned to a specific driver
  Future<List<Delivery>> getDriverAssignedDeliveries(String driverId) async {
    try {
      final response = await _client
          .from(SupabaseConfig.deliveriesTable)
          .select()
          .eq('driver_id', driverId)
          .inFilter('status', ['accepted', 'picked_up', 'en_route'])
          .order('created_at', ascending: false);

      return (response as List)
          .map((row) => Delivery.fromJson(
                _deepCastToStringKeyedMap(Map<String, dynamic>.from(row)),
              ))
          .toList();
    } catch (e) {
      print('Error getting driver assigned deliveries: $e');
      return [];
    }
  }

  // Accept a delivery (driver accepts the job)
  Future<bool> acceptDelivery(String deliveryId, String driverId) async {
    try {
      await _client
          .from(SupabaseConfig.deliveriesTable)
          .update({
            'driver_id': driverId,
            'status': 'accepted',
            'accepted_at': DateTime.now().toIso8601String(),
          })
          .eq('id', deliveryId);
      return true;
    } catch (e) {
      print('Error accepting delivery: $e');
      return false;
    }
  }

  // Reject a delivery (driver rejects the job)
  Future<bool> rejectDelivery(String deliveryId, String driverId) async {
    try {
      // For now, just remove the driver assignment and keep status as pending
      // This allows other drivers to see the delivery
      await _client
          .from(SupabaseConfig.deliveriesTable)
          .update({
            'driver_id': null,
            'status': 'pending',
          })
          .eq('id', deliveryId);
      return true;
    } catch (e) {
      print('Error rejecting delivery: $e');
      return false;
    }
  }

  RealtimeChannel subscribeDriverDeliveries({
    required String driverId,
    required void Function(Delivery delivery) onNewAssignment,
    required void Function(Delivery delivery) onStatusUpdate,
  }) {
    final channel = _client.channel('deliveries_driver_$driverId');
    
    // Subscribe to INSERT events for new deliveries
    channel.onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: SupabaseConfig.deliveriesTable,
      callback: (payload) {
        try {
          final record = payload.newRecord as Map<String, dynamic>;
          final delivery = Delivery.fromJson(_deepCastToStringKeyedMap(record));
          onNewAssignment(delivery);
        } catch (e) {
          print('Driver deliveries insert handler error: $e');
        }
      },
    );
    
    // Subscribe to UPDATE events for status changes and driver assignments
    channel.onPostgresChanges(
      event: PostgresChangeEvent.update,
      schema: 'public',
      table: SupabaseConfig.deliveriesTable,
      callback: (payload) {
        try {
          final record = payload.newRecord as Map<String, dynamic>;
          final delivery = Delivery.fromJson(_deepCastToStringKeyedMap(record));
          onStatusUpdate(delivery);
        } catch (e) {
          print('Driver deliveries update handler error: $e');
        }
      },
    );
    
    channel.subscribe();
    return channel;
  }

  RealtimeChannel subscribeDriverJobs({
    required String driverId,
    required void Function(DeliveryJob job) onNewJob,
    required void Function(DeliveryJob job) onJobUpdate,
  }) {
    final channel = _client.channel('delivery_jobs_driver_$driverId');
    
    // Subscribe to INSERT events for new delivery jobs
    channel.onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: SupabaseConfig.deliveriesTable, // Temporarily use deliveries table
      callback: (payload) {
        try {
          final record = payload.newRecord as Map<String, dynamic>;
          final job = _convertDeliveryToJob(_deepCastToStringKeyedMap(record));
          onNewJob(job);
        } catch (e) {
          print('Driver jobs insert handler error: $e');
        }
      },
    );
    
    // Subscribe to UPDATE events for status changes and driver assignments
    channel.onPostgresChanges(
      event: PostgresChangeEvent.update,
      schema: 'public',
      table: SupabaseConfig.deliveriesTable, // Temporarily use deliveries table
      callback: (payload) {
        try {
          final record = payload.newRecord as Map<String, dynamic>;
          final job = _convertDeliveryToJob(_deepCastToStringKeyedMap(record));
          onJobUpdate(job);
        } catch (e) {
          print('Driver jobs update handler error: $e');
        }
      },
    );
    
    channel.subscribe();
    return channel;
  }

  static Future<bool> upsertDriverProfile({
    required String userId,
    required String vehicleType,
    required String vehicleModel,
    required String licenseNumber,
  }) async {
    try {
      // Build payload
      final payload = {
        'user_id': userId,
        'vehicle_type': vehicleType,
        'vehicle_model': vehicleModel,
        'license_number': licenseNumber,
      };

      // Check if a driver profile exists for this user
      final existing = await _client
          .from(SupabaseConfig.driversTable)
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();

      if (existing == null) {
        await _client.from(SupabaseConfig.driversTable).insert(payload);
      } else {
        await _client
            .from(SupabaseConfig.driversTable)
            .update(payload)
            .eq('user_id', userId);
      }
      return true;
    } catch (e) {
      print('Error upserting driver profile: $e');
      return false;
    }
  }
  
  // Chat operations
  static Future<List<Map<String, dynamic>>> getChatMessages(String orderId) async {
    try {
      final response = await _client
          .from(SupabaseConfig.chatMessagesTable)
          .select()
          .eq('order_id', orderId)
          .order('created_at', ascending: true);
      
      return response;
    } catch (e) {
      print('Error getting chat messages: $e');
      return [];
    }
  }
  
  static Future<bool> sendChatMessage(Map<String, dynamic> message) async {
    try {
      await _client
          .from(SupabaseConfig.chatMessagesTable)
          .insert(message);
      return true;
    } catch (e) {
      print('Error sending chat message: $e');
      return false;
    }
  }

  // Create a new delivery job (from seller creating delivery)
  static Future<bool> createDeliveryJob(DeliveryJob deliveryJob) async {
    try {
      await _client
          .from(SupabaseConfig.deliveryJobsTable)
          .insert(deliveryJob.toJson());
      return true;
    } catch (e) {
      print('Error creating delivery job: $e');
      return false;
    }
  }

  // Create a delivery job from existing delivery data
  static Future<bool> createDeliveryJobFromDelivery(Delivery delivery) async {
    try {
      final deliveryJob = DeliveryJob.fromDelivery(
        id: delivery.id,
        senderId: delivery.senderId,
        pickupLocation: delivery.pickupLocation,
        dropoffLocations: delivery.dropoffLocations,
        package: delivery.package,
        vehicleType: delivery.vehicleType,
        paymentMethod: delivery.paymentMethod,
        scheduledTime: delivery.scheduledTime,
        cost: delivery.cost,
        status: _mapDeliveryStatus(delivery.status),
        driverId: delivery.driverId,
        driverName: delivery.driverName,
        driverPhone: delivery.driverPhone,
        driverRating: delivery.driverRating,
        createdAt: delivery.createdAt,
        completedAt: delivery.completedAt,
        proofOfDeliveryUrl: delivery.proofOfDeliveryUrl,
        notes: delivery.notes,
      );

      return await createDeliveryJob(deliveryJob);
    } catch (e) {
      print('Error creating delivery job from delivery: $e');
      return false;
    }
  }

  // Create a delivery job from existing order data
  static Future<bool> createDeliveryJobFromOrder(Order order) async {
    try {
      final deliveryJob = DeliveryJob.fromOrder(
        id: order.id,
        buyerId: order.buyerId,
        buyerName: order.buyerName,
        sellerId: order.sellerId,
        sellerName: order.sellerName,
        product: order.product,
        quantity: order.quantity,
        unitPrice: order.unitPrice,
        totalPrice: order.totalPrice,
        deliveryFee: order.deliveryFee,
        pickupAddress: order.pickupAddress,
        deliveryAddress: order.deliveryAddress,
        status: order.status,
        driverId: order.driverId,
        driverName: order.driverName,
        createdAt: order.createdAt,
        acceptedAt: order.acceptedAt,
        pickedUpAt: order.pickedUpAt,
        deliveredAt: order.deliveredAt,
        notes: order.notes,
        trackingId: order.trackingId,
        negotiationData: order.negotiationData,
      );

      return await createDeliveryJob(deliveryJob);
    } catch (e) {
      print('Error creating delivery job from order: $e');
      return false;
    }
  }

  // Map DeliveryStatus to DeliveryJobStatus
  static DeliveryJobStatus _mapDeliveryStatus(DeliveryStatus status) {
    switch (status) {
      case DeliveryStatus.pending:
        return DeliveryJobStatus.pending;
      case DeliveryStatus.accepted:
        return DeliveryJobStatus.accepted;
      case DeliveryStatus.pickedUp:
        return DeliveryJobStatus.pickedUp;
      case DeliveryStatus.enRoute:
        return DeliveryJobStatus.enRoute;
      case DeliveryStatus.delivered:
        return DeliveryJobStatus.delivered;
      case DeliveryStatus.cancelled:
        return DeliveryJobStatus.cancelled;
    }
  }

  // Get available delivery jobs (pending, not yet assigned to any driver)
  Future<List<DeliveryJob>> getAvailableDeliveryJobs() async {
    try {
      // Temporarily work with existing deliveries table until delivery_jobs is created
      final response = await _client
          .from(SupabaseConfig.deliveriesTable)
          .select()
          .isFilter('driver_id', null) // Not assigned to any driver
          .eq('status', 'pending') // pending status stored as text
          .order('created_at', ascending: false);

      return (response as List)
          .map((row) => _convertDeliveryToJob(
                _deepCastToStringKeyedMap(Map<String, dynamic>.from(row)),
              ))
          .toList();
    } catch (e) {
      print('Error getting available delivery jobs: $e');
      return [];
    }
  }

  // Get delivery jobs assigned to a specific driver
  Future<List<DeliveryJob>> getDriverAssignedJobs(String driverId) async {
    try {
      // Temporarily work with existing deliveries table
      final response = await _client
          .from(SupabaseConfig.deliveriesTable)
          .select()
          .eq('driver_id', driverId)
          .inFilter('status', ['accepted', 'picked_up', 'en_route']) // string statuses
          .order('created_at', ascending: false);

      return (response as List)
          .map((row) => _convertDeliveryToJob(
                _deepCastToStringKeyedMap(Map<String, dynamic>.from(row)),
              ))
          .toList();
    } catch (e) {
      print('Error getting driver assigned jobs: $e');
      return [];
    }
  }

  // Helper method to convert existing delivery data to DeliveryJob
  DeliveryJob _convertDeliveryToJob(Map<String, dynamic> deliveryData) {
    // This is a temporary conversion until we migrate to the unified table
    return DeliveryJob.fromDelivery(
      id: deliveryData['id'] ?? '',
      senderId: (deliveryData['seller_id'] ?? deliveryData['sender_id'] ?? '').toString(),
      pickupLocation: Address.fromJson(
        Map<String, dynamic>.from(deliveryData['pickup_location'] ?? {}),
      ),
      // Some schemas use a single dropoff_location jsonb
      dropoffLocations: (() {
        final multi = deliveryData['dropoff_locations'];
        if (multi is List) {
          return multi.map((e) => Address.fromJson(Map<String, dynamic>.from(e as Map))).toList();
        }
        final single = deliveryData['dropoff_location'];
        if (single is Map) {
          return [Address.fromJson(Map<String, dynamic>.from(single))];
        }
        return <Address>[];
      })(),
      package: Package.fromJson(
        Map<String, dynamic>.from(deliveryData['package_details'] ?? {}),
      ),
      // Handle string vehicle types from DB (e.g., 'Car', 'Motorcycle', 'Truck')
      vehicleType: (() {
        final v = deliveryData['vehicle_type'];
        if (v is int) {
          final idx = (v >= 0 && v < VehicleType.values.length) ? v : 0;
          return VehicleType.values[idx];
        }
        final s = v?.toString().toLowerCase() ?? '';
        if (s.contains('motor')) return VehicleType.motorcycle;
        if (s.contains('truck')) return VehicleType.truck;
        return VehicleType.van;
      })(),
      paymentMethod: PaymentMethod.values[deliveryData['payment_method'] ?? 0],
      scheduledTime: DateTime.tryParse(deliveryData['scheduled_time'] ?? '') ?? DateTime.now(),
      cost: (deliveryData['cost'] is num)
          ? (deliveryData['cost'] as num).toDouble()
          : double.tryParse(deliveryData['cost']?.toString() ?? '0') ?? 0.0,
      // Map string or int status to enum
      status: (() {
        final statusVal = deliveryData['status'];
        if (statusVal is int) {
          final idx = (statusVal >= 0 && statusVal < DeliveryJobStatus.values.length) ? statusVal : 0;
          return DeliveryJobStatus.values[idx];
        }
        return DeliveryJob.parseStatusFromString(statusVal?.toString() ?? 'pending');
      })(),
      driverId: deliveryData['driver_id'],
      driverName: deliveryData['driver_name'],
      driverPhone: deliveryData['driver_phone'],
      driverRating: (deliveryData['driver_rating'] ?? 0).toDouble(),
      createdAt: DateTime.tryParse(deliveryData['created_at'] ?? '') ?? DateTime.now(),
      completedAt: deliveryData['completed_at'] != null 
          ? DateTime.tryParse(deliveryData['completed_at']) 
          : null,
      proofOfDeliveryUrl: deliveryData['proof_of_delivery_url'],
      notes: deliveryData['notes'],
    );
  }

  // Accept a delivery job (driver accepts the job) with concurrency guard
  Future<bool> acceptDeliveryJob(String jobId, String driverId) async {
    try {
      final updated = await _client
          .from(SupabaseConfig.deliveriesTable)
          .update({
            'driver_id': driverId,
            'status': 'accepted',
            'accepted_at': DateTime.now().toIso8601String(),
          })
          .eq('id', jobId)
          .eq('status', 'pending')
          .or('driver_id.is.null,driver_id.eq.$driverId')
          .select('id');
      return updated is List && updated.isNotEmpty;
    } catch (e) {
      print('Error accepting delivery job: $e');
      return false;
    }
  }

  // Reject a delivery job (driver rejects the job)
  Future<bool> rejectDeliveryJob(String jobId, String driverId) async {
    try {
      // For now, just remove the driver assignment and keep status as pending
      // This allows other drivers to see the job
      await _client
          .from(SupabaseConfig.deliveriesTable)
          .update({
            'driver_id': null,
            'status': 'pending', // pending status as text
          })
          .eq('id', jobId);
      return true;
    } catch (e) {
      print('Error rejecting delivery job: $e');
      return false;
    }
  }

  // Get available order jobs (orders requested by buyers, pending status)
  Future<List<DeliveryJob>> getAvailableOrderJobs({required String driverId}) async {
    try {
      // Fetch pending orders only (no driver_id dependency)
      final ordersResp = await _client
          .from(SupabaseConfig.ordersTable)
          .select()
          .eq('status', 'pending')
          .order('created_at', ascending: false);

      final List<Map<String, dynamic>> rows = (ordersResp as List)
        .map((e) => _deepCastToStringKeyedMap(Map<String, dynamic>.from(e as Map)))
        .toList();

      // Collect product and user ids to hydrate names and pickup address
      final productIds = <String>{};
      final buyerIds = <String>{};
      final sellerIds = <String>{};
      for (final r in rows) {
        final pid = r['product_id']?.toString();
        final bid = r['buyer_id']?.toString();
        final sid = r['seller_id']?.toString();
        if (pid != null && pid.isNotEmpty) productIds.add(pid);
        if (bid != null && bid.isNotEmpty) buyerIds.add(bid);
        if (sid != null && sid.isNotEmpty) sellerIds.add(sid);
      }

      // Hydrate products
      final Map<String, Map<String, dynamic>> productById = {};
      if (productIds.isNotEmpty) {
        final prods = await _client
            .from(SupabaseConfig.productsTable)
            .select('id, name, price, seller_id, location')
            .inFilter('id', productIds.toList());
        for (final p in prods as List) {
          final m = _deepCastToStringKeyedMap(Map<String, dynamic>.from(p as Map));
          final id = m['id']?.toString();
          if (id != null) productById[id] = m;
        }
      }

      // Hydrate user names
      final Map<String, String> userNameById = {};
      final allUserIds = {...buyerIds, ...sellerIds};
      if (allUserIds.isNotEmpty) {
        final usersResp = await _client
            .from(SupabaseConfig.usersTable)
            .select('id, name')
            .inFilter('id', allUserIds.toList());
        for (final u in usersResp as List) {
          final m = _deepCastToStringKeyedMap(Map<String, dynamic>.from(u as Map));
          final id = m['id']?.toString();
          final name = m['name']?.toString() ?? 'Unknown';
          if (id != null) userNameById[id] = name;
        }
      }

      // Build DeliveryJob list from rows
      final List<DeliveryJob> jobs = [];
      for (final r in rows) {
        final id = r['id']?.toString() ?? '';
        final buyerId = r['buyer_id']?.toString() ?? '';
        final sellerId = r['seller_id']?.toString() ?? '';
        final productId = r['product_id']?.toString();
        final createdAtStr = r['created_at']?.toString();
        final createdAt = DateTime.tryParse(createdAtStr ?? '') ?? DateTime.now();

        final productRow = productId != null ? productById[productId] : null;
        final productLocation = productRow != null ? (productRow['location']?.toString() ?? '') : '';
        final productName = productRow != null ? (productRow['name']?.toString() ?? 'Product') : 'Product';
        final productPrice = productRow != null ? ((productRow['price'] is num) ? (productRow['price'] as num).toDouble() : 0.0) : 0.0;

        final productJson = {
          'id': productId ?? '',
          'name': productName,
          'price': productPrice,
          'seller_id': sellerId,
          'location': productLocation,
        };

        // Map product location string into Address for pickup, parsing embedded coordinates if available
        final _coordMatch = RegExp(r"\(([\-\d\.]+),\s*([\-\d\.]+)\)").firstMatch(productLocation);
        final parsedLat = _coordMatch != null ? double.tryParse(_coordMatch.group(1)!) : null;
        final parsedLng = _coordMatch != null ? double.tryParse(_coordMatch.group(2)!) : null;
        final pickupAddress = Address(
          id: '',
          label: 'Pickup',
          fullAddress: productLocation,
          latitude: parsedLat ?? 0,
          longitude: parsedLng ?? 0,
          instructions: null,
          isSaved: false,
        );

        // Delivery address comes from order
        final deliveryAddrMap = _deepCastToStringKeyedMap(Map<String, dynamic>.from((r['delivery_address'] ?? {}) as Map));
        final deliveryAddress = Address.fromJson(deliveryAddrMap);

        // Derive delivery fee if present, otherwise 0
        final deliveryFee = (() {
          final v = r['delivery_fee'];
          if (v is num) return v.toDouble();
          if (v is String) return double.tryParse(v) ?? 0.0;
          return 0.0;
        })();

        // Quantity and unit price if present
        final quantity = (r['quantity'] is num) ? (r['quantity'] as num).toInt() : 1;
        final unitPrice = (() {
          final v = r['unit_price'];
          if (v is num) return v.toDouble();
          if (v is String) return double.tryParse(v) ?? productPrice;
          return productPrice;
        })();

        final job = DeliveryJob.fromOrder(
          id: id,
          buyerId: buyerId,
          buyerName: userNameById[buyerId] ?? 'Buyer',
          sellerId: sellerId,
          sellerName: userNameById[sellerId] ?? 'Seller',
          product: Product.fromJson(productJson),
          quantity: quantity,
          unitPrice: unitPrice,
          totalPrice: unitPrice * quantity,
          deliveryFee: deliveryFee,
          pickupAddress: pickupAddress,
          deliveryAddress: deliveryAddress,
          status: (r['status']?.toString() ?? 'pending'),
          driverId: null,
          driverName: null,
          createdAt: createdAt,
          acceptedAt: null,
          pickedUpAt: null,
          deliveredAt: null,
          notes: r['notes']?.toString(),
          trackingId: r['tracking_id']?.toString(),
          negotiationData: r['negotiation_data'] as Map<String, dynamic>?,
        );
        jobs.add(job);
      }

      return jobs;
    } catch (e) {
      print('Error getting available order jobs: $e');
      return [];
    }
  }

  // Accept an order job: mark order as accepted (with concurrency guard)
Future<bool> acceptOrderJob(String orderId, String driverId) async {
  try {
    final updated = await _client
        .from(SupabaseConfig.ordersTable)
        .update({
          'status': 'accepted',
        })
        .eq('id', orderId)
        .eq('status', 'pending')
        .select('id')
        .maybeSingle();  // returns null if no row is updated

    return updated != null;
  } catch (e) {
    print('Error accepting order job: $e');
    return false;
  }
}

  // Reject an order job: revert to pending (best-effort)
  Future<bool> rejectOrderJob(String orderId, String driverId) async {
    try {
      await _client
          .from(SupabaseConfig.ordersTable)
          .update({
            'status': 'pending',
          })
          .eq('id', orderId);
      return true;
    } catch (e) {
      print('Error rejecting order job: $e');
      return false;
    }
  }

  // Subscribe to a single order's status updates
  static RealtimeChannel subscribeOrderStatus({
    required String orderId,
    required void Function(String status) onStatus,
  }) {
    final channel = _client.channel('order_status_$orderId');
    channel.onPostgresChanges(
      event: PostgresChangeEvent.update,
      schema: 'public',
      table: SupabaseConfig.ordersTable,
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'id',
        value: orderId,
      ),
      callback: (payload) {
        try {
          final record = Map<String, dynamic>.from(payload.newRecord as Map);
          final status = (record['status'] ?? '').toString();
          onStatus(status);
        } catch (e) {
          print('order status subscription handler error: $e');
        }
      },
    );
    channel.subscribe();
    return channel;
  }
}
