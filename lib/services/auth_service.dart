import 'package:flutter/material.dart';
import 'package:fetchit/models/user.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  static AppUser? _currentUser;
  static String? _currentRole;

  static AppUser? get currentUser => _currentUser;
  static String? get currentRole => _currentRole;
  static bool get isAuthenticated => _currentUser != null;

  static Future<bool> login({
    required String identifier,
    required String password,
    required String role,
  }) async {
    // Mock login for demo
    await Future.delayed(const Duration(seconds: 1));
    
    final mockUser = AppUser(
      id: '1',
      name: 'Test User',
      email: 'test@example.com',
      phone: '1234567890',
      roles: [role],
      createdAt: DateTime.now(),
      businessId: null,
      businessName: null,
      vehicleType: null,
      address: null,
      profileImageUrl: null,
      rating: null,
      totalDeliveries: null,
    );
    
    _currentUser = mockUser;
    _currentRole = role;
    return true;
  }

  static Future<AppUser?> getCurrentUser() async {
    return _currentUser;
  }

  static Future<void> logout() async {
    _currentUser = null;
    _currentRole = null;
  }

  static String getHomeRoute() {
    switch (_currentRole) {
      case 'Buyer':
        return '/buyer/home';
      case 'Seller':
        return '/seller/dashboard';
      case 'Driver':
        return '/driver/home';
      default:
        return '/login';
    }
  }
}