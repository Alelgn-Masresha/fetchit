import 'package:flutter/material.dart';
import '../../constants.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  
  String _selectedRole = AppConstants.buyerRole;
  String _selectedLoginType = 'email';
  bool _isLoading = false;
  bool _isSignupMode = false;
  
  final _nameController = TextEditingController();
  final _authService = AuthService();

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleAuth() async {
    if (!_formKey.currentState!.validate()) return;

    // Additional validation based on login type
    final identifierError = _validateIdentifier();
    if (identifierError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(identifierError),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    // Additional validation for signup mode
    if (_isSignupMode) {
      final signupValidationError = _validateSignupData();
      if (signupValidationError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(signupValidationError),
            backgroundColor: AppTheme.errorRed,
          ),
        );
        return;
      }
    }

    // Final comprehensive validation
    final comprehensiveError = _validateComprehensive();
    if (comprehensiveError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(comprehensiveError),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    // Check for suspicious email patterns
    if (_isSignupMode && _selectedLoginType == 'email') {
      final identifier = _identifierController.text.trim();
      final isEmailValid = await _validateSuspiciousEmail(identifier);
      if (!isEmailValid) {
        return; // User cancelled the suspicious email dialog
      }
    }

    // Enforce email login for password-based auth
    if (!_isSignupMode && _selectedLoginType != 'email') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please use Email login for now'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      setState(() => _selectedLoginType = 'email');
      return;
    }

    setState(() => _isLoading = true);

    bool success;
    try {
      if (_isSignupMode) {
        final email = _identifierController.text.trim();
        success = await _authService.signup(
          name: _nameController.text.trim(),
          identifier: email,
          password: _passwordController.text,
          role: _selectedRole,
          additionalData: _getAdditionalSignupData(),
        );
      } else {
        final email = _identifierController.text.trim();
        success = await _authService.login(
          identifier: email,
          password: _passwordController.text,
          role: _selectedRole,
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        String errorMessage = 'An error occurred';
        
        // Handle specific error types
        if (e.toString().contains('validation_failed') || e.toString().contains('invalid format')) {
          errorMessage = 'Please check your email format and try again';
        } else if (e.toString().contains('email_address_invalid')) {
          errorMessage = 'The email address format is invalid. Please use a valid email address.';
        } else if (e.toString().contains('Email is required') || e.toString().contains('Enter a valid email address')) {
          errorMessage = e.toString();
        } else if (e.toString().contains('Signup failed')) {
          errorMessage = 'Signup failed. Please check your information and try again.';
        } else if (e.toString().contains('Login failed')) {
          errorMessage = 'Login failed. Please check your credentials and try again.';
        } else {
          errorMessage = 'Error: $e';
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: AppTheme.errorRed,
            duration: const Duration(seconds: 4),
          ),
        );
      }
      return;
    }

    setState(() => _isLoading = false);

    if (success) {
      if (mounted) {
        if (_isSignupMode) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Account created successfully! Welcome to FetchIt!'),
              backgroundColor: AppTheme.successGreen,
              duration: const Duration(seconds: 3),
            ),
          );
        }
        Navigator.pushReplacementNamed(context, _authService.getHomeRoute());
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isSignupMode ? 'Signup failed' : 'Login failed'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    }
  }

  Map<String, dynamic> _getAdditionalSignupData() {
    Map<String, dynamic> data = {};
    
    switch (_selectedRole) {
      case AppConstants.sellerRole:
        break;
      case AppConstants.driverRole:
        break;
    }
    
    return data;
  }

  String? _validateIdentifier() {
    final identifier = _identifierController.text.trim();
    
    switch (_selectedLoginType) {
      case 'phone':
        return Validators.phoneNumber(identifier);
      case 'email':
        return Validators.email(identifier);
      case 'business':
        return Validators.businessId(identifier);
      default:
        return Validators.phoneNumber(identifier);
    }
  }

  String? _validateSignupData() {
    // Validate name
    if (_nameController.text.trim().isEmpty) {
      return 'Name is required';
    }
    
    if (_nameController.text.trim().length < 2) {
      return 'Name must be at least 2 characters long';
    }
    
    // Validate password strength
    final password = _passwordController.text;
    if (password.length < 8) {
      return 'Password must be at least 8 characters long';
    }
    
    // Check for common weak passwords
    if (password.toLowerCase() == 'password' || 
        password.toLowerCase() == '12345678' ||
        password.toLowerCase() == 'qwertyui') {
      return 'Please choose a stronger password';
    }
    
    return null;
  }

  String? _validateComprehensive() {
    // Check for common issues that might cause Supabase to reject the request
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;
    
    if (_selectedLoginType == 'email' && _isSignupMode) {
      // Additional email checks for signup
      if (identifier.contains(' ')) {
        return 'Email address cannot contain spaces';
      }
      
      if (identifier.length > 254) {
        return 'Email address is too long (maximum 254 characters)';
      }
      
      // Check for common problematic patterns that Supabase rejects
      if (identifier.contains('..')) {
        return 'Email cannot contain consecutive dots';
      }
      
      if (identifier.startsWith('.') || identifier.endsWith('.')) {
        return 'Email cannot start or end with a dot';
      }
      
      // Check for suspicious patterns
      if (identifier.startsWith('test') || identifier.startsWith('admin') || 
          identifier.startsWith('user') || identifier.startsWith('demo')) {
        // This is just a warning, not a hard rejection
        // You might want to show a dialog asking for confirmation
      }
      
      // Check for invalid TLDs
      final parts = identifier.split('@');
      if (parts.length == 2) {
        final domain = parts[1];
        final domainParts = domain.split('.');
        if (domainParts.isNotEmpty) {
          final tld = domainParts.last.toLowerCase();
          final invalidTlds = ['test', 'example', 'localhost', 'invalid', 'local', 'dev'];
          if (invalidTlds.contains(tld)) {
            return 'Please use a valid email domain with a real top-level domain (e.g., .com, .org, .net)';
          }
        }
      }
    }
    
    // Check password strength for signup
    if (_isSignupMode) {
      final passwordStrength = Validators.passwordStrength(password);
      if (passwordStrength == PasswordStrength.weak) {
        return 'Please choose a stronger password';
      }
    }
    
    return null;
  }
  
  Future<bool> _validateSuspiciousEmail(String email) async {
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
      if (pattern.hasMatch(email)) {
        return await _showSuspiciousEmailDialog(email);
      }
    }
    
    return true; // No suspicious patterns found
  }
  
  Future<bool> _showSuspiciousEmailDialog(String email) async {
    return await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('⚠️ Potentially Problematic Email'),
          content: Text(
            'The email "$email" contains a pattern that might be rejected by our system.\n\n'
            'Common issues:\n'
            '• Test/example domains (test, example, localhost)\n'
            '• Generic usernames (admin, user, demo)\n'
            '• Invalid top-level domains\n\n'
            'Please make sure you\'re using a real email address.\n\n'
            'Are you sure you want to continue?'
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Continue'),
            ),
          ],
        );
      },
    ) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 40),
                
                Icon(
                  Icons.local_shipping_rounded,
                  size: 80,
                  color: AppTheme.primaryBlue,
                ),
                const SizedBox(height: 16),
                Text(
                  AppConstants.appName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryBlue,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  _isSignupMode ? AppConstants.signupTitle : AppConstants.loginTitle,
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),

                Text(
                  'Select Role',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Row(
                  children: AppConstants.userRoles.map((role) {
                    final isSelected = _selectedRole == role;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(
                            role,
                            style: TextStyle(
                              color: isSelected ? AppTheme.textOnPrimary : AppTheme.textSecondary,
                              fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
                            ),
                          ),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() => _selectedRole = role);
                            }
                          },
                          selectedColor: AppTheme.primaryBlue,
                          backgroundColor: AppTheme.surfaceColor,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),

                Text(
                  'Login Method',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: RadioListTile<String>(
                        title: const Text('📱 Phone'),
                        value: 'phone',
                        groupValue: _selectedLoginType,
                        onChanged: (value) => setState(() => _selectedLoginType = value!),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        activeColor: AppTheme.primaryBlue,
                      ),
                    ),
                    Expanded(
                      child: RadioListTile<String>(
                        title: const Text('📧 Email'),
                        value: 'email',
                        groupValue: _selectedLoginType,
                        onChanged: (value) => setState(() => _selectedLoginType = value!),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        activeColor: AppTheme.primaryBlue,
                      ),
                    ),
                    if (_selectedRole == AppConstants.sellerRole)
                      Expanded(
                        child: RadioListTile<String>(
                          title: const Text('🏢 Business ID'),
                          value: 'business',
                          groupValue: _selectedLoginType,
                          onChanged: (value) => setState(() => _selectedLoginType = value!),
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          activeColor: AppTheme.primaryBlue,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),

                if (_isSignupMode) ...[
                  TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: _selectedRole == AppConstants.sellerRole ? 'Business Name' : 'Full Name',
                      prefixIcon: const Icon(Icons.person_outline),
                    ),
                    validator: (value) => Validators.required(value, 'Name'),
                  ),
                  const SizedBox(height: 16),
                ],

                TextFormField(
                  controller: _identifierController,
                  decoration: InputDecoration(
                    labelText: _getLabelText(),
                    prefixIcon: Icon(_getPrefixIcon()),
                    helperText: _isSignupMode && _selectedLoginType == 'email' 
                        ? 'Enter a valid email address (e.g., user@gmail.com)'
                        : null,
                    errorMaxLines: 3,
                  ),
                  keyboardType: _getKeyboardType(),
                  validator: _getValidator(),
                  onChanged: (_) {
                    // Clear validation errors when user types
                    if (_formKey.currentState != null) {
                      _formKey.currentState!.validate();
                    }
                  },
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  obscureText: true,
                  validator: Validators.password,
                  onChanged: (_) {
                    // Update password strength indicator
                    if (_isSignupMode) {
                      setState(() {});
                    }
                  },
                ),
                
                if (_isSignupMode) ...[
                  const SizedBox(height: 8),
                  _buildPasswordStrengthIndicator(),
                ],
                const SizedBox(height: 32),

                ElevatedButton(
                  onPressed: _isLoading ? null : _handleAuth,
                  style: AppButtonStyles.primaryButton,
                  child: _isLoading
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(_isSignupMode ? 'Creating Account...' : 'Signing In...'),
                          ],
                        )
                      : Text(_isSignupMode ? 'Sign Up' : 'Login'),
                ),
                
                if (_isLoading) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryBlue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.primaryBlue.withOpacity(0.3)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _isSignupMode 
                                  ? 'Creating your account...'
                                  : 'Signing you in...',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: AppTheme.primaryBlue,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isSignupMode 
                              ? 'Please wait while we set up your account. This may take a few moments.'
                              : 'Please wait while we authenticate your credentials.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                TextButton(
                  onPressed: () => setState(() => _isSignupMode = !_isSignupMode),
                  child: Text(
                    _isSignupMode
                        ? 'Already have an account? Login'
                        : 'Don\'t have an account? Sign Up',
                  ),
                ),
                
                if (_isSignupMode) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceColor,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '📧 Email Requirements:',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '• Use a valid email format (e.g., user@gmail.com)\n'
                          '• Avoid special characters at the beginning or end\n'
                          '• Use a real email domain (not test/example domains)\n'
                          '• Password must be at least 8 characters long\n'
                          '• Strong passwords include uppercase, lowercase, numbers, and symbols',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '✅ Good examples: john.doe@gmail.com, user+tag@company.co.uk\n'
                          '❌ Bad examples: test@test, user..name@domain.com, .user@domain.com',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.textSecondary,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '💡 Tip: Use your real email address from providers like Gmail, Outlook, or your company domain.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.primaryBlue,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getLabelText() {
    switch (_selectedLoginType) {
      case 'phone':
        return 'Phone Number';
      case 'email':
        return 'Email Address';
      case 'business':
        return 'Business ID';
      default:
        return 'Phone Number';
    }
  }

  IconData _getPrefixIcon() {
    switch (_selectedLoginType) {
      case 'phone':
        return Icons.phone_outlined;
      case 'email':
        return Icons.email_outlined;
      case 'business':
        return Icons.business_outlined;
      default:
        return Icons.phone_outlined;
    }
  }

  TextInputType _getKeyboardType() {
    switch (_selectedLoginType) {
      case 'phone':
        return TextInputType.phone;
      case 'email':
        return TextInputType.emailAddress;
      case 'business':
        return TextInputType.text;
      default:
        return TextInputType.phone;
    }
  }

  String? Function(String?) _getValidator() {
    switch (_selectedLoginType) {
      case 'phone':
        return Validators.phoneNumber;
      case 'email':
        return Validators.email;
      case 'business':
        return Validators.businessId;
      default:
        return Validators.phoneNumber;
    }
  }

  Widget _buildPasswordStrengthIndicator() {
    final password = _passwordController.text;
    final strength = Validators.passwordStrength(password);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Password Strength: ${strength.name}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: strength.value,
          backgroundColor: AppTheme.surfaceColor,
          color: strength.color,
        ),
      ],
    );
  }
}