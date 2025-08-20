import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants.dart';
import '../../models/user.dart';
import 'supabase_service.dart';
import '../utils/validators.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();
  
  AppUser? _currentUser;
  String? _currentRole;
  DateTime? _lastSignupAttemptAt;
  
  AppUser? get currentUser => _currentUser;
  String? get currentRole => _currentRole;
  bool get isAuthenticated => _currentUser != null;
  
  Future<bool> login({
    required String identifier, // phone, email, or business ID
    required String password,
    required String role,
  }) async {
    try {
      // Always use email+password for now
      final response = await Supabase.instance.client.auth.signInWithPassword(
        email: identifier,
        password: password,
      );
      
      if (response.user != null) {
        // Get user data from our users table
        final userData = await SupabaseService.getUserByEmail(identifier);
        if (userData != null) {
          if (!userData.roles.contains(role)) {
            // Allow login but keep requested role; server-side role mgmt can be added later
          }
          _currentUser = userData;
          _currentRole = role;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(AppConstants.userDataKey, jsonEncode(userData.toJson()));
          await prefs.setString(AppConstants.userRoleKey, role);
          return true;
        }

        // Fallback: if profile row does not exist yet, create it now (RLS allows auth.uid() = id)
        final authUser = Supabase.instance.client.auth.currentUser;
        if (authUser != null) {
          final created = await SupabaseService.createUser(
            AppUser(
              id: authUser.id,
              name: authUser.userMetadata?['name'] ?? '',
              email: authUser.email ?? identifier,
              phone: authUser.userMetadata?['phone'] ?? '',
              roles: [role],
              createdAt: DateTime.now(),
              businessId: authUser.userMetadata?['businessId'],
              businessName: authUser.userMetadata?['businessName'],
              vehicleType: authUser.userMetadata?['vehicleType'],
              address: authUser.userMetadata?['address'],
              profileImageUrl: null,
              rating: null,
              totalDeliveries: null,
            ),
          );
          if (created) {
            final fresh = await SupabaseService.getUserById(authUser.id);
            if (fresh != null) {
              _currentUser = fresh;
              _currentRole = role;
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString(AppConstants.userDataKey, jsonEncode(fresh.toJson()));
              await prefs.setString(AppConstants.userRoleKey, role);
              return true;
            }
          }
        }
      }
      return false;
    } catch (e) {
      print('Login error: $e');
      
      // Handle specific Supabase errors
      if (e is AuthException) {
        final errorMessage = _handleAuthException(e);
        throw Exception(errorMessage);
      }
      
      return false;
    }
  }
  
  Future<bool> signup({
    required String name,
    required String identifier,
    required String password,
    required String role,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      print('Starting signup process for: $identifier');

      // Rate-limit guard to avoid Supabase 429 over_email_send_rate_limit
      final now = DateTime.now();
      if (_lastSignupAttemptAt != null &&
          now.difference(_lastSignupAttemptAt!).inSeconds < 5) {
        throw Exception('Please wait a few seconds before trying again.');
      }
      
      // Pre-validate email format before sending to Supabase
      if (identifier.contains('@')) {
        print('Validating email format...');
        final emailValidation = Validators.email(identifier);
        if (emailValidation != null) {
          print('Email validation failed: $emailValidation');
          throw Exception(emailValidation);
        }
        print('Email validation passed');
        
        // Additional Supabase-specific validation
        print('Running Supabase-specific validation...');
        final supabaseValidation = _validateEmailForSupabase(identifier);
        if (supabaseValidation != null) {
          print('Supabase validation failed: $supabaseValidation');
          throw Exception(supabaseValidation);
        }
        print('Supabase validation passed');
      }
      
      print('Sending signup request to Supabase...');
      _lastSignupAttemptAt = DateTime.now();
      // Create user in Supabase Auth and pass metadata for trigger consumption
      final response = await Supabase.instance.client.auth.signUp(
        email: identifier,
        password: password,
        data: {
          'name': name,
          'phone': additionalData?['phone'] ?? '',
          'roles': [role],
          'businessId': additionalData?['businessId'],
          'businessName': additionalData?['businessName'],
          'vehicleType': additionalData?['vehicleType'],
          'address': additionalData?['address'],
        },
      );
      
      print('Supabase response received: ${response.user != null ? 'Success' : 'Failed'}');
      
      if (response.user != null) {
        // Do not insert into public.users here; trigger handles creation.
        // Optionally, attempt to fetch the created profile to cache locally.
        final fetched = await SupabaseService.getUserById(response.user!.id);
        if (fetched != null) {
          _currentUser = fetched;
          _currentRole = role;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(AppConstants.userDataKey, jsonEncode(fetched.toJson()));
          await prefs.setString(AppConstants.userRoleKey, role);
          print('Signup completed successfully');
          return true;
        } else {
          // If no profile yet, require confirmed session before letting user proceed.
          final session = Supabase.instance.client.auth.currentSession;
          if (session == null) {
            print('Profile not yet available after signup and no session; email confirmation likely required.');
            throw Exception('Account created. Please confirm your email, then log in to continue.');
          }
          // With a valid session but no profile (rare), create a minimal local cache and continue
          _currentUser = AppUser(
          id: response.user!.id,
          name: name,
          email: identifier,
          phone: additionalData?['phone'] ?? '',
          roles: [role],
          createdAt: DateTime.now(),
          businessId: additionalData?['businessId'],
          businessName: additionalData?['businessName'],
          vehicleType: additionalData?['vehicleType'],
          address: additionalData?['address'],
          profileImageUrl: null,
          rating: null,
          totalDeliveries: null,
        );
          _currentRole = role;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(AppConstants.userDataKey, jsonEncode(_currentUser!.toJson()));
          await prefs.setString(AppConstants.userRoleKey, role);
          print('Signup completed with active session; profile will sync shortly.');
          return true;
        }
      }
      return false;
    } catch (e) {
      print('Signup error: $e');
      
      // Handle specific Supabase errors
      if (e is AuthException) {
        final errorMessage = _handleAuthException(e);
        throw Exception(errorMessage);
      }
      
      // Re-throw the error so the UI can handle it properly
      rethrow;
    }
  }
  
  String? _validateEmailForSupabase(String email) {
    // Additional validation specifically for Supabase requirements
    print('Validating email for Supabase: $email');
    
    // Check for common patterns that Supabase rejects
    if (email.contains('..')) {
      print('Rejected: consecutive dots');
      return 'Email cannot contain consecutive dots';
    }
    
    if (email.startsWith('.') || email.endsWith('.')) {
      print('Rejected: starts or ends with dot');
      return 'Email cannot start or end with a dot';
    }
    
    // Check for specific Supabase restrictions
    final parts = email.split('@');
    final localPart = parts[0];
    final domain = parts[1];
    
    // Local part restrictions
    if (localPart.startsWith('-') || localPart.endsWith('-')) {
      print('Rejected: local part starts or ends with hyphen');
      return 'Email username cannot start or end with a hyphen';
    }
    
    if (localPart.startsWith('_') || localPart.endsWith('_')) {
      print('Rejected: local part starts or ends with underscore');
      return 'Email username cannot start or end with an underscore';
    }
    
    // Domain restrictions
    if (domain.startsWith('-') || domain.endsWith('-')) {
      print('Rejected: domain starts or ends with hyphen');
      return 'Domain cannot start or end with a hyphen';
    }
    
    // Check for invalid characters that Supabase might reject
    if (email.contains(' ')) {
      print('Rejected: contains spaces');
      return 'Email cannot contain spaces';
    }
    
    // Check for suspicious patterns
    if (email.toLowerCase().startsWith('test') || 
        email.toLowerCase().startsWith('admin') ||
        email.toLowerCase().startsWith('user') ||
        email.toLowerCase().startsWith('demo')) {
      print('Rejected: suspicious pattern detected');
      return 'Please use a real email address, not a test email';
    }
    
    // Check for invalid TLDs
    final domainParts = domain.split('.');
    final tld = domainParts.last.toLowerCase();
    final invalidTlds = ['test', 'example', 'localhost', 'invalid', 'local', 'dev'];
    if (invalidTlds.contains(tld)) {
      print('Rejected: invalid TLD: $tld');
      return 'Please use a valid email domain with a real top-level domain';
    }
    
    // Additional checks for patterns that Supabase often rejects
    if (RegExp(r'^[0-9]+@').hasMatch(email)) {
      print('Rejected: starts with only numbers');
      return 'Email username should not start with only numbers';
    }
    
    if (RegExp(r'@[0-9]+\.').hasMatch(email)) {
      print('Rejected: domain starts with only numbers');
      return 'Domain name should not start with only numbers';
    }
    
    // Check for multiple @ symbols
    if (email.split('@').length > 2) {
      print('Rejected: multiple @ symbols');
      return 'Email can only contain one @ symbol';
    }
    
    print('Email validation for Supabase passed');
    return null;
  }
  
  String _handleAuthException(AuthException e) {
    // Handle specific Supabase error codes
    switch (e.code) {
      case 'over_email_send_rate_limit':
        return 'Too many requests. Please wait a few seconds and try again.';
      case 'validation_failed':
        if (e.message?.contains('email') == true) {
          return 'Email validation failed. Please check your email format and try again.';
        }
        return 'Validation failed. Please check your input and try again.';
        
      case 'email_address_invalid':
        return 'The email address format is invalid. Please use a valid email address.';
        
      case 'user_already_exists':
        return 'An account with this email already exists. Please login instead.';
        
      case 'weak_password':
        return 'Password is too weak. Please choose a stronger password.';
        
      case 'invalid_credentials':
        return 'Invalid email or password. If you just signed up, confirm your email first, then try again.';
        
      case 'too_many_requests':
        return 'Too many attempts. Please wait a moment before trying again.';
        
      case 'email_not_confirmed':
        return 'Please check your email and confirm your account before logging in.';
        
      default:
        // Check for common error patterns in the message
        if (e.message?.contains('validation_failed') == true) {
          return 'Email validation failed. Please check your email format and try again.';
        }
        if (e.message?.contains('invalid format') == true) {
          return 'The email format is invalid. Please check and try again.';
        }
        if (e.message?.contains('email_address_invalid') == true) {
          return 'The email address format is invalid. Please use a valid email address.';
        }
        if (e.message?.contains('Unable to validate email address') == true) {
          return 'Email validation failed. Please check your email format and try again.';
        }
        if (e.message?.contains('over_email_send_rate_limit') == true ||
            e.message?.contains('429') == true) {
          return 'Too many requests. Please wait a few seconds and try again.';
        }
        
        return e.message ?? 'An authentication error occurred.';
    }
  }
  
  Future<bool> switchRole(String newRole) async {
    if (_currentUser == null) return false;
    
    try {
      // In a real app, this might require server validation
      _currentRole = newRole;
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.userRoleKey, newRole);
      
      return true;
    } catch (e) {
      print('Role switch error: $e');
      return false;
    }
  }
  
  Future<void> logout() async {
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (e) {
      print('Logout error: $e');
    }
    
    _currentUser = null;
    _currentRole = null;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.userTokenKey);
    await prefs.remove(AppConstants.userRoleKey);
    await prefs.remove(AppConstants.userDataKey);
  }
  
  Future<bool> loadUserData() async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session != null) {
        final prefs = await SharedPreferences.getInstance();
        final role = prefs.getString(AppConstants.userRoleKey);
        final userData = prefs.getString(AppConstants.userDataKey);
        
        if (role != null && userData != null) {
          _currentRole = role;
          _currentUser = AppUser.fromJson(jsonDecode(userData));
          return true;
        }
      }
      return false;
    } catch (e) {
      print('Load user data error: $e');
      return false;
    }
  }
  
  String getHomeRoute() {
    switch (_currentRole) {
      case AppConstants.buyerRole:
        return '/buyer/home';
      case AppConstants.sellerRole:
        return '/seller/dashboard';
      case AppConstants.driverRole:
        return '/driver/home';
      default:
        return '/login';
    }
  }
}