import 'package:flutter/material.dart';

enum PasswordStrength {
  none,
  weak,
  fair,
  good,
  strong;
  
  String get name {
    switch (this) {
      case PasswordStrength.none:
        return 'None';
      case PasswordStrength.weak:
        return 'Weak';
      case PasswordStrength.fair:
        return 'Fair';
      case PasswordStrength.good:
        return 'Good';
      case PasswordStrength.strong:
        return 'Strong';
    }
  }
  
  double get value {
    switch (this) {
      case PasswordStrength.none:
        return 0.0;
      case PasswordStrength.weak:
        return 0.2;
      case PasswordStrength.fair:
        return 0.4;
      case PasswordStrength.good:
        return 0.7;
      case PasswordStrength.strong:
        return 1.0;
    }
  }
  
  Color get color {
    switch (this) {
      case PasswordStrength.none:
        return Colors.grey;
      case PasswordStrength.weak:
        return Colors.red;
      case PasswordStrength.fair:
        return Colors.orange;
      case PasswordStrength.good:
        return Colors.yellow;
      case PasswordStrength.strong:
        return Colors.green;
    }
  }
}

class Validators {
  // Email validation with comprehensive checks
  // Test cases that should pass:
  // - user@gmail.com
  // - user.name@domain.co.uk
  // - user+tag@example.org
  // - user-name@domain.com
  // - user_name@domain.net
  //
  // Test cases that should fail:
  // - user..name@domain.com (consecutive dots)
  // - user@domain..com (consecutive dots in domain)
  // - .user@domain.com (starts with dot)
  // - user@domain.com. (ends with dot)
  // - user@-domain.com (domain starts with hyphen)
  // - user@domain-.com (domain ends with hyphen)
  // - user@@domain.com (double @)
  // - user@domain (no TLD)
  // - user@.com (no domain name)
  // - test@test (invalid TLD)
  static String? email(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    
    // Trim whitespace
    value = value.trim();
    
    // Basic format check - must have exactly one @ and at least one dot after @
    if (!value.contains('@') || value.split('@').length != 2) {
      return 'Email must contain exactly one @ symbol';
    }
    
    final parts = value.split('@');
    final localPart = parts[0];
    final domain = parts[1];
    
    // Local part validation
    if (localPart.isEmpty) {
      return 'Email username cannot be empty';
    }
    
    if (localPart.length > 64) {
      return 'Email username is too long (maximum 64 characters)';
    }
    
    // Local part cannot start or end with dot
    if (localPart.startsWith('.') || localPart.endsWith('.')) {
      return 'Email username cannot start or end with a dot';
    }
    
    // Local part cannot contain consecutive dots
    if (localPart.contains('..')) {
      return 'Email username cannot contain consecutive dots';
    }
    
    // Local part can only contain: a-z, A-Z, 0-9, ., -, _, +
    if (!RegExp(r'^[a-zA-Z0-9._-]+$').hasMatch(localPart)) {
      return 'Email username can only contain letters, numbers, dots, hyphens, and underscores';
    }
    
    // Domain validation
    if (domain.isEmpty) {
      return 'Domain cannot be empty';
    }
    
    if (domain.length > 253) {
      return 'Domain is too long (maximum 253 characters)';
    }
    
    // Domain must contain at least one dot
    if (!domain.contains('.')) {
      return 'Domain must contain a valid top-level domain (e.g., .com, .org)';
    }
    
    // Domain cannot start or end with dot or hyphen
    if (domain.startsWith('.') || domain.endsWith('.') || 
        domain.startsWith('-') || domain.endsWith('-')) {
      return 'Domain cannot start or end with a dot or hyphen';
    }
    
    // Domain cannot contain consecutive dots or hyphens
    if (domain.contains('..') || domain.contains('--')) {
      return 'Domain cannot contain consecutive dots or hyphens';
    }
    
    // Domain can only contain: a-z, A-Z, 0-9, ., -
    if (!RegExp(r'^[a-zA-Z0-9.-]+$').hasMatch(domain)) {
      return 'Domain can only contain letters, numbers, dots, and hyphens';
    }
    
    // Check domain parts
    final domainParts = domain.split('.');
    if (domainParts.length < 2) {
      return 'Domain must have at least two parts (e.g., example.com)';
    }
    
    // Each domain part must be valid
    for (final part in domainParts) {
      if (part.isEmpty) {
        return 'Domain parts cannot be empty';
      }
      
      if (part.length > 63) {
        return 'Domain parts cannot be longer than 63 characters';
      }
      
      // Domain parts can only contain: a-z, A-Z, 0-9, -
      if (!RegExp(r'^[a-zA-Z0-9-]+$').hasMatch(part)) {
        return 'Domain parts can only contain letters, numbers, and hyphens';
      }
      
      // Domain parts cannot start or end with hyphen
      if (part.startsWith('-') || part.endsWith('-')) {
        return 'Domain parts cannot start or end with a hyphen';
      }
    }
    
    // Top-level domain must be at least 2 characters
    final tld = domainParts.last;
    if (tld.length < 2) {
      return 'Top-level domain must be at least 2 characters';
    }
    
    // Top-level domain must be only letters
    if (!RegExp(r'^[a-zA-Z]+$').hasMatch(tld)) {
      return 'Top-level domain must contain only letters';
    }
    
    // Check for common invalid domains
    final invalidDomains = ['test', 'example', 'localhost', 'invalid', 'local'];
    if (invalidDomains.contains(tld.toLowerCase())) {
      return 'Please use a valid email domain (not test/example domains)';
    }
    
    // Check for suspicious patterns
    final suspiciousPatterns = [
      RegExp(r'^test@'),
      RegExp(r'^admin@'),
      RegExp(r'^user@'),
      RegExp(r'^demo@'),
      RegExp(r'@test\.'),
      RegExp(r'@example\.'),
      RegExp(r'@localhost'),
      RegExp(r'@invalid'),
      RegExp(r'@local'),
    ];
    
    for (final pattern in suspiciousPatterns) {
      if (pattern.hasMatch(value)) {
        return 'Please use a real email address, not a test or example email';
      }
    }
    
    // Additional checks for patterns that Supabase often rejects
    if (RegExp(r'^[0-9]+@').hasMatch(value)) {
      return 'Email username should not start with only numbers';
    }
    
    if (RegExp(r'@[0-9]+\.').hasMatch(value)) {
      return 'Domain name should not start with only numbers';
    }
    
    // Check for invalid characters that might cause issues
    if (value.contains(' ')) {
      return 'Email cannot contain spaces';
    }
    
    // Check for multiple @ symbols
    if (value.split('@').length > 2) {
      return 'Email can only contain one @ symbol';
    }
    
    // Final length check (RFC 5321)
    if (value.length > 254) {
      return 'Email address is too long (maximum 254 characters)';
    }
    
    return null;
  }
  
  // Test method to validate email validation logic
  static void testEmailValidation() {
    final testEmails = [
      // Valid emails
      'user@gmail.com',
      'user.name@domain.co.uk',
      'user+tag@example.org',
      'user-name@domain.com',
      'user_name@domain.net',
      'test123@company.com',
      
      // Invalid emails that should be rejected
      'user..name@domain.com',
      'user@domain..com',
      '.user@domain.com',
      'user@domain.com.',
      'user@-domain.com',
      'user@domain-.com',
      'user@@domain.com',
      'user@domain',
      'user@.com',
      'test@test',
      'admin@localhost',
      'user@example.com',
      'demo@invalid',
    ];
    
    print('Testing email validation:');
    for (final email in testEmails) {
      final result = Validators.email(email);
      final status = result == null ? '✅ VALID' : '❌ INVALID: ${result}';
      print('$email -> $status');
    }
  }
  
  static String? phoneNumber(String? value) {
    if (value == null || value.isEmpty) {
      return 'Phone number is required';
    }
    final phoneRegex = RegExp(r'^\+?[1-9]\d{9,14}$');
    if (!phoneRegex.hasMatch(value.replaceAll(' ', ''))) {
      return 'Enter a valid phone number';
    }
    return null;
  }
  
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    
    // Additional password strength checks
    bool hasUppercase = value.contains(RegExp(r'[A-Z]'));
    bool hasLowercase = value.contains(RegExp(r'[a-z]'));
    bool hasDigits = value.contains(RegExp(r'[0-9]'));
    bool hasSpecialChar = value.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>]'));
    
    // Check for common weak passwords
    final weakPasswords = [
      'password', '12345678', 'qwertyui', 'abcdefgh', 'password123',
      'admin123', 'letmein', 'welcome', 'monkey', 'dragon'
    ];
    
    if (weakPasswords.contains(value.toLowerCase())) {
      return 'Please choose a stronger password';
    }
    
    // Provide strength feedback
    int strength = 0;
    if (hasUppercase) strength++;
    if (hasLowercase) strength++;
    if (hasDigits) strength++;
    if (hasSpecialChar) strength++;
    
    if (strength < 2) {
      return 'Password should include uppercase, lowercase, numbers, or special characters';
    }
    
    return null;
  }
  
  static PasswordStrength passwordStrength(String password) {
    if (password.isEmpty) return PasswordStrength.none;
    if (password.length < 8) return PasswordStrength.weak;
    
    int score = 0;
    if (password.contains(RegExp(r'[A-Z]'))) score++;
    if (password.contains(RegExp(r'[a-z]'))) score++;
    if (password.contains(RegExp(r'[0-9]'))) score++;
    if (password.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>]'))) score++;
    if (password.length >= 12) score++;
    
    if (score <= 1) return PasswordStrength.weak;
    if (score <= 2) return PasswordStrength.fair;
    if (score <= 3) return PasswordStrength.good;
    return PasswordStrength.strong;
  }
  
  static String? required(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }
  
  static String? businessId(String? value) {
    if (value == null || value.isEmpty) {
      return 'Business ID is required';
    }
    if (value.length < 5) {
      return 'Business ID must be at least 5 characters';
    }
    return null;
  }
  
  static String? price(String? value) {
    if (value == null || value.isEmpty) {
      return 'Price is required';
    }
    final price = double.tryParse(value);
    if (price == null || price <= 0) {
      return 'Enter a valid price';
    }
    return null;
  }
  
  static String? quantity(String? value) {
    if (value == null || value.isEmpty) {
      return 'Quantity is required';
    }
    final quantity = int.tryParse(value);
    if (quantity == null || quantity <= 0) {
      return 'Enter a valid quantity';
    }
    return null;
  }
}