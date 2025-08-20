import 'address.dart';

class AppUser {
  final String id;
  final String name;
  final String email;
  final String phone;
  final List<String> roles;
  final DateTime createdAt;
  final String? businessId;
  final String? businessName;
  final String? vehicleType;
  final Map<String, dynamic>? address;
  final String? profileImageUrl;
  final double? rating;
  final int? totalDeliveries;

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.roles,
    required this.createdAt,
    this.businessId,
    this.businessName,
    this.vehicleType,
    this.address,
    this.profileImageUrl,
    this.rating,
    this.totalDeliveries,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      roles: List<String>.from(json['roles'] ?? []),
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : DateTime.now(),
      businessId: json['business_id'],
      businessName: json['business_name'],
      vehicleType: json['vehicle_type'],
      address: json['address'] != null 
          ? Map<String, dynamic>.from(json['address']) 
          : null,
      profileImageUrl: json['profile_image_url'],
      rating: json['rating']?.toDouble(),
      totalDeliveries: json['total_deliveries'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'roles': roles,
      'created_at': createdAt.toIso8601String(),
      'business_id': businessId,
      'business_name': businessName,
      'vehicle_type': vehicleType,
      'address': address,
      'profile_image_url': profileImageUrl,
      'rating': rating,
      'total_deliveries': totalDeliveries,
    };
  }

  AppUser copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    List<String>? roles,
    DateTime? createdAt,
    String? businessId,
    String? businessName,
    String? vehicleType,
    Map<String, dynamic>? address,
    String? profileImageUrl,
    double? rating,
    int? totalDeliveries,
  }) {
    return AppUser(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      roles: roles ?? this.roles,
      createdAt: createdAt ?? this.createdAt,
      businessId: businessId ?? this.businessId,
      businessName: businessName ?? this.businessName,
      vehicleType: vehicleType ?? this.vehicleType,
      address: address ?? this.address,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      rating: rating ?? this.rating,
      totalDeliveries: totalDeliveries ?? this.totalDeliveries,
    );
  }
}