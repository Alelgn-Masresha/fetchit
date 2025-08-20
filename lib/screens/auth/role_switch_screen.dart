import 'package:flutter/material.dart';
import '../../constants.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/app_theme.dart';

class RoleSwitchScreen extends StatefulWidget {
  const RoleSwitchScreen({super.key});

  @override
  State<RoleSwitchScreen> createState() => _RoleSwitchScreenState();
}

class _RoleSwitchScreenState extends State<RoleSwitchScreen> {
  final _authService = AuthService();
  bool _isLoading = false;

  Future<void> _switchRole(String newRole) async {
    if (newRole == _authService.currentRole) return;

    setState(() => _isLoading = true);

    final success = await _authService.switchRole(newRole);

    setState(() => _isLoading = false);

    if (success) {
      if (mounted) {
        // Navigate to appropriate home screen
        Navigator.pushNamedAndRemoveUntil(
          context, 
          _authService.getHomeRoute(),
          (route) => false,
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to switch role'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _authService.currentUser;
    final currentRole = _authService.currentRole;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Switch Role'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Profile Info Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: AppTheme.primaryBlue.withOpacity(0.1),
                      child: Text(
                        currentUser?.name.substring(0, 1).toUpperCase() ?? 'U',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      currentUser?.name ?? 'User',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      currentUser?.email ?? '',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        'Current: $currentRole',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.primaryBlue,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Role Selection Title
            Text(
              'Switch to Different Role',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              'Choose the role you want to use for this session',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),

            // Role Options
            ...AppConstants.userRoles.map((role) {
              final isCurrentRole = role == currentRole;
              final icon = _getRoleIcon(role);
              final description = _getRoleDescription(role);
              
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Card(
                  elevation: isCurrentRole ? 0 : 2,
                  color: isCurrentRole ? AppTheme.dividerColor.withOpacity(0.3) : null,
                  child: ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isCurrentRole 
                            ? AppTheme.textHint
                            : AppTheme.primaryBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        icon,
                        color: isCurrentRole 
                            ? AppTheme.textHint
                            : AppTheme.primaryBlue,
                      ),
                    ),
                    title: Text(
                      role,
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        color: isCurrentRole ? AppTheme.textHint : null,
                      ),
                    ),
                    subtitle: Text(
                      description,
                      style: TextStyle(
                        color: isCurrentRole ? AppTheme.textHint : AppTheme.textSecondary,
                      ),
                    ),
                    trailing: isCurrentRole
                        ? const Icon(Icons.check_circle, color: AppTheme.textHint)
                        : _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.arrow_forward_ios),
                    onTap: isCurrentRole || _isLoading
                        ? null
                        : () => _switchRole(role),
                  ),
                ),
              );
            }).toList(),

            const Spacer(),

            // Logout Button
            OutlinedButton(
              onPressed: _isLoading ? null : () async {
                await _authService.logout();
                if (mounted) {
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    '/login',
                    (route) => false,
                  );
                }
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.errorRed,
                side: const BorderSide(color: AppTheme.errorRed),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Logout'),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getRoleIcon(String role) {
    switch (role) {
      case AppConstants.buyerRole:
        return Icons.shopping_cart_outlined;
      case AppConstants.sellerRole:
        return Icons.store_outlined;
      case AppConstants.driverRole:
        return Icons.local_shipping_outlined;
      default:
        return Icons.person_outline;
    }
  }

  String _getRoleDescription(String role) {
    switch (role) {
      case AppConstants.buyerRole:
        return 'Search and purchase products from local sellers';
      case AppConstants.sellerRole:
        return 'List products and manage your business orders';
      case AppConstants.driverRole:
        return 'Accept delivery jobs and earn money';
      default:
        return '';
    }
  }
}