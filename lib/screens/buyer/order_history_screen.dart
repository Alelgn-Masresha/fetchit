import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../constants.dart';
import '../../core/utils/formatters.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  String _selectedFilter = 'all';
  
  final List<OrderHistoryItem> _orders = [
    OrderHistoryItem(
      id: 'ORD-2024-001',
      productName: 'iPhone 15 Pro',
      sellerName: 'TechStore Pro',
      date: DateTime.now().subtract(const Duration(hours: 2)),
      totalPrice: 999.99,
      status: AppConstants.orderOnTheWay,
      productImage: 'https://via.placeholder.com/60x60/1976D2/FFFFFF?text=iPhone',
    ),
    OrderHistoryItem(
      id: 'ORD-2024-002',
      productName: 'Nike Air Max',
      sellerName: 'SportZone',
      date: DateTime.now().subtract(const Duration(days: 2)),
      totalPrice: 149.99,
      status: AppConstants.orderDelivered,
      productImage: 'https://via.placeholder.com/60x60/4CAF50/FFFFFF?text=Nike',
    ),
    OrderHistoryItem(
      id: 'ORD-2024-003',
      productName: 'MacBook Air M2',
      sellerName: 'Digital Hub',
      date: DateTime.now().subtract(const Duration(days: 5)),
      totalPrice: 1299.99,
      status: AppConstants.orderDelivered,
      productImage: 'https://via.placeholder.com/60x60/FF9800/FFFFFF?text=MacBook',
    ),
    OrderHistoryItem(
      id: 'ORD-2024-004',
      productName: 'Samsung Galaxy S24',
      sellerName: 'Mobile World',
      date: DateTime.now().subtract(const Duration(days: 10)),
      totalPrice: 899.99,
      status: AppConstants.orderCancelled,
      productImage: 'https://via.placeholder.com/60x60/E53935/FFFFFF?text=Samsung',
    ),
  ];

  List<OrderHistoryItem> get _filteredOrders {
    if (_selectedFilter == 'all') return _orders;
    return _orders.where((order) => order.status == _selectedFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Order History'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Filter Chips
          SizedBox(
            height: 60,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildFilterChip('all', 'All Orders'),
                _buildFilterChip(AppConstants.orderOnTheWay, 'Active'),
                _buildFilterChip(AppConstants.orderDelivered, 'Delivered'),
                _buildFilterChip(AppConstants.orderCancelled, 'Cancelled'),
              ],
            ),
          ),

          // Orders List
          Expanded(
            child: _filteredOrders.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.shopping_bag_outlined,
                          size: 64,
                          color: AppTheme.textHint,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No orders found',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppTheme.textHint,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Your order history will appear here',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _filteredOrders.length,
                    itemBuilder: (context, index) {
                      final order = _filteredOrders[index];
                      return _buildOrderCard(order);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _selectedFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: FilterChip(
        label: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppTheme.textOnPrimary : AppTheme.textSecondary,
            fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
          ),
        ),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedFilter = value;
          });
        },
        selectedColor: AppTheme.primaryBlue,
        backgroundColor: AppTheme.surfaceColor,
        checkmarkColor: AppTheme.textOnPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }

  Widget _buildOrderCard(OrderHistoryItem order) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (order.status == AppConstants.orderOnTheWay) {
            Navigator.pushNamed(context, '/buyer/tracking');
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Order Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    order.id,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  _buildStatusChip(order.status),
                ],
              ),
              const SizedBox(height: 12),

              // Product Info
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 60,
                      height: 60,
                      color: AppTheme.dividerColor,
                      child: Image.network(
                        order.productImage,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: AppTheme.primaryBlue.withOpacity(0.1),
                            child: Icon(
                              Icons.image,
                              color: AppTheme.primaryBlue,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.productName,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Sold by ${order.sellerName}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          Formatters.dateTime(order.date),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        Formatters.currency(order.totalPrice),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (order.status == AppConstants.orderOnTheWay) ...[
                        ElevatedButton(
                          onPressed: () => Navigator.pushNamed(context, '/buyer/tracking'),
                          style: AppButtonStyles.primaryButton.copyWith(
                            padding: MaterialStateProperty.all(
                              const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            ),
                          ),
                          child: const Text('Track'),
                        ),
                      ] else if (order.status == AppConstants.orderDelivered) ...[
                        OutlinedButton(
                          onPressed: () {
                            // Reorder functionality
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          ),
                          child: const Text('Reorder'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color backgroundColor;
    Color textColor;
    String displayText;

    switch (status) {
      case AppConstants.orderPending:
        backgroundColor = AppTheme.warningOrange.withOpacity(0.2);
        textColor = AppTheme.warningOrange;
        displayText = 'Pending';
        break;
      case AppConstants.orderAccepted:
        backgroundColor = AppTheme.primaryBlue.withOpacity(0.2);
        textColor = AppTheme.primaryBlue;
        displayText = 'Accepted';
        break;
      case AppConstants.orderPickedUp:
        backgroundColor = AppTheme.primaryBlue.withOpacity(0.2);
        textColor = AppTheme.primaryBlue;
        displayText = 'Picked Up';
        break;
      case AppConstants.orderOnTheWay:
        backgroundColor = AppTheme.primaryBlue.withOpacity(0.2);
        textColor = AppTheme.primaryBlue;
        displayText = 'On the Way';
        break;
      case AppConstants.orderDelivered:
        backgroundColor = AppTheme.successGreen.withOpacity(0.2);
        textColor = AppTheme.successGreen;
        displayText = 'Delivered';
        break;
      case AppConstants.orderCancelled:
        backgroundColor = AppTheme.errorRed.withOpacity(0.2);
        textColor = AppTheme.errorRed;
        displayText = 'Cancelled';
        break;
      default:
        backgroundColor = AppTheme.dividerColor;
        textColor = AppTheme.textHint;
        displayText = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        displayText,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: textColor,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class OrderHistoryItem {
  final String id;
  final String productName;
  final String sellerName;
  final DateTime date;
  final double totalPrice;
  final String status;
  final String productImage;

  OrderHistoryItem({
    required this.id,
    required this.productName,
    required this.sellerName,
    required this.date,
    required this.totalPrice,
    required this.status,
    required this.productImage,
  });
}