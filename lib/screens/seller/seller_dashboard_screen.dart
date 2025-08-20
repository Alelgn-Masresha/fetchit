import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/auth_service.dart';

class SellerDashboardScreen extends StatefulWidget {
  const SellerDashboardScreen({super.key});

  @override
  State<SellerDashboardScreen> createState() => _SellerDashboardScreenState();
}

class _SellerDashboardScreenState extends State<SellerDashboardScreen> {
  final _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Seller Dashboard'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.swap_horiz),
            onPressed: () => Navigator.pushNamed(context, '/role-switch'),
            tooltip: 'Switch Role',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.store_outlined,
                  size: 48,
                  color: AppTheme.primaryBlue,
                ),
                const SizedBox(width: 16),
                Text(
                  'Welcome, Seller!',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppTheme.primaryBlue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // Overview Cards
            Row(
              children: [
                Expanded(
                  child: Card(
                    color: AppTheme.surfaceColor,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text('Total Sales', style: Theme.of(context).textTheme.bodyMedium),
                          const SizedBox(height: 8),
                          Text(' 23,500', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Card(
                    color: AppTheme.surfaceColor,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text('Pending Orders', style: Theme.of(context).textTheme.bodyMedium),
                          const SizedBox(height: 8),
                          Text('7', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            // Quick Actions
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pushNamed(context, '/seller/add-product'),
                    icon: const Icon(Icons.add_box_outlined),
                    label: const Text('Add Product'),
                    style: AppButtonStyles.primaryButton,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pushNamed(context, '/seller/products'),
                    icon: const Icon(Icons.inventory_2_outlined),
                    label: const Text('My Products'),
                    style: AppButtonStyles.primaryButton,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pushNamed(context, '/seller/order-requests'),
                    icon: const Icon(Icons.shopping_cart_outlined),
                    label: const Text('Order Requests'),
                    style: AppButtonStyles.primaryButton,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pushNamed(context, '/seller/create-delivery'),
                    icon: const Icon(Icons.local_shipping_outlined),
                    label: const Text('Create Delivery'),
                    style: AppButtonStyles.primaryButton,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            // Optionally, add more dashboard content here
          ],
        ),
      ),
    );
  }
}