import 'package:flutter/material.dart';
import 'package:fetchit/models/delivery.dart';
import 'package:fetchit/models/user.dart';
import 'package:fetchit/core/services/auth_service.dart';
import 'package:fetchit/services/delivery_service.dart';
import 'package:fetchit/widgets/delivery_card.dart';
import 'package:fetchit/screens/tracking_screen.dart';
import 'package:intl/intl.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  User? _user;
  List<Delivery> _allDeliveries = [];
  List<Delivery> _filteredDeliveries = [];
  bool _isLoading = true;
  String _selectedFilter = 'All';
  final List<String> _filterOptions = ['All', 'Delivered', 'Cancelled', 'This Month'];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    _user = await AuthService.getCurrentUser();
    if (_user != null) {
      _allDeliveries = await DeliveryService.getDeliveries(_user!.id);
      _applyFilter();
    }
    
    setState(() => _isLoading = false);
  }

  void _applyFilter() {
    switch (_selectedFilter) {
      case 'Delivered':
        _filteredDeliveries = _allDeliveries
            .where((d) => d.status == DeliveryStatus.delivered)
            .toList();
        break;
      case 'Cancelled':
        _filteredDeliveries = _allDeliveries
            .where((d) => d.status == DeliveryStatus.cancelled)
            .toList();
        break;
      case 'This Month':
        final now = DateTime.now();
        final thisMonth = DateTime(now.year, now.month);
        _filteredDeliveries = _allDeliveries
            .where((d) => d.createdAt.isAfter(thisMonth))
            .toList();
        break;
      default:
        _filteredDeliveries = _allDeliveries;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: CustomScrollView(
          slivers: [
            _buildAppBar(),
            SliverToBoxAdapter(child: _buildStatsSection()),
            SliverToBoxAdapter(child: _buildFilterChips()),
            _buildDeliveriesList(),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 120,
      floating: true,
      pinned: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
              ],
            ),
          ),
        ),
      ),
      title: Row(
        children: [
          Icon(
            Icons.history,
            color: Theme.of(context).colorScheme.secondary,
          ),
          const SizedBox(width: 8),
          Text(
            'Delivery History',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(
            Icons.search,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          onPressed: () => _showSearchDialog(),
        ),
      ],
    );
  }

  Widget _buildStatsSection() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.all(24.0),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final totalDeliveries = _allDeliveries.length;
    final deliveredCount = _allDeliveries.where((d) => d.status == DeliveryStatus.delivered).length;
    final totalSpent = _allDeliveries.fold<double>(0, (sum, d) => sum + d.cost);
    final thisMonthCount = _allDeliveries.where((d) {
      final now = DateTime.now();
      final thisMonth = DateTime(now.year, now.month);
      return d.createdAt.isAfter(thisMonth);
    }).length;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Delivery Stats',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Total Deliveries',
                  totalDeliveries.toString(),
                  Icons.local_shipping_outlined,
                  Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  'Completed',
                  deliveredCount.toString(),
                  Icons.check_circle_outline,
                  Theme.of(context).colorScheme.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'This Month',
                  thisMonthCount.toString(),
                  Icons.calendar_today_outlined,
                  Theme.of(context).colorScheme.tertiary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  'Total Spent',
                  '${totalSpent.toStringAsFixed(0)} ETB',
                  Icons.payments_outlined,
                  Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 32, color: color),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _filterOptions.map((filter) {
            final isSelected = _selectedFilter == filter;
            return Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilterChip(
                label: Text(
                  filter,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    _selectedFilter = filter;
                    _applyFilter();
                  });
                },
                backgroundColor: Theme.of(context).colorScheme.surface,
                selectedColor: Theme.of(context).colorScheme.primary,
                checkmarkColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isSelected 
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildDeliveriesList() {
    if (_filteredDeliveries.isEmpty) {
      return SliverToBoxAdapter(
        child: _buildEmptyState(),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final delivery = _filteredDeliveries[index];
          return Padding(
            padding: EdgeInsets.fromLTRB(
              24.0,
              index == 0 ? 24 : 0,
              24.0,
              index == _filteredDeliveries.length - 1 ? 24 : 16,
            ),
            child: DeliveryCard(
              delivery: delivery,
              onTap: () => _navigateToTracking(delivery),
            ),
          );
        },
        childCount: _filteredDeliveries.length,
      ),
    );
  }

  Widget _buildEmptyState() {
    String message;
    IconData icon;
    
    switch (_selectedFilter) {
      case 'Delivered':
        message = 'No completed deliveries yet';
        icon = Icons.check_circle_outline;
        break;
      case 'Cancelled':
        message = 'No cancelled deliveries';
        icon = Icons.cancel_outlined;
        break;
      case 'This Month':
        message = 'No deliveries this month';
        icon = Icons.calendar_today_outlined;
        break;
      default:
        message = 'No delivery history yet';
        icon = Icons.inbox_outlined;
    }

    return Padding(
      padding: const EdgeInsets.all(40.0),
      child: Column(
        children: [
          Icon(
            icon,
            size: 80,
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your delivery history will appear here',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _navigateToTracking(Delivery delivery) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => TrackingScreen(delivery: delivery)),
    );
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Search Deliveries'),
        content: TextFormField(
          decoration: const InputDecoration(
            hintText: 'Search by delivery ID, address, or item...',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (value) {
            // Implement search functionality
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Search'),
          ),
        ],
      ),
    );
  }
}