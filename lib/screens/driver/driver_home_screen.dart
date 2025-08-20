import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/supabase_service.dart';
import '../../models/delivery_job.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  final _authService = AuthService();
  final _supabaseService = SupabaseService();
  bool _isOnline = false;
  List<DeliveryJob> _availableJobs = [];
  List<DeliveryJob> _assignedJobs = [];
  List<DeliveryJob> _pastJobs = [];
  RealtimeChannel? _jobsChannel;
  RealtimeChannel? _ordersChannel;

  @override
  void initState() {
    super.initState();
    _bootstrapJobs();
  }

  Future<void> _bootstrapJobs() async {
    final user = _authService.currentUser;
    if (user == null) return;
    
    // Load available delivery jobs (pending, not yet assigned)
    final availableDeliveries = await _supabaseService.getAvailableDeliveryJobs();
    // Load available order jobs (pending)
    final availableOrders = await _supabaseService.getAvailableOrderJobs(driverId: user.id);
    // Load assigned delivery jobs (assigned to this driver)
    final assigned = await _supabaseService.getDriverAssignedJobs(user.id);

    // Merge and sort available jobs
    final mergedAvailable = <DeliveryJob>[...availableDeliveries, ...availableOrders]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    
    if (!mounted) return;
    // Split assigned into active (in transit) and past (delivered/cancelled)
    final activeAssigned = assigned
        .where((j) => j.status != DeliveryJobStatus.delivered && j.status != DeliveryJobStatus.cancelled)
        .toList();
    final past = assigned
        .where((j) => j.status == DeliveryJobStatus.delivered || j.status == DeliveryJobStatus.cancelled)
        .toList();

    setState(() {
      _availableJobs = mergedAvailable;
      _assignedJobs = activeAssigned;
      _pastJobs = past;
    });
    
    // Subscribe to real-time delivery updates
    _jobsChannel?.unsubscribe();
    _jobsChannel = _supabaseService.subscribeDriverJobs(
      driverId: user.id,
      onNewJob: (job) {
        if (!mounted) return;
        setState(() {
          if (job.driverId == user.id) {
            _assignedJobs.insert(0, job);
            _availableJobs.removeWhere((j) => j.id == job.id);
          } else {
            // Only add if still pending
            if (job.status == DeliveryJobStatus.pending) {
              _availableJobs.insert(0, job);
            }
          }
        });
      },
      onJobUpdate: (job) {
        if (!mounted) return;
        setState(() {
          final assignedIdx = _assignedJobs.indexWhere((j) => j.id == job.id);
          if (assignedIdx >= 0) {
            if (job.status == DeliveryJobStatus.delivered || job.status == DeliveryJobStatus.cancelled) {
              _assignedJobs.removeAt(assignedIdx);
              _pastJobs.insert(0, job);
            } else {
              _assignedJobs[assignedIdx] = job;
            }
          }
          final availableIdx = _availableJobs.indexWhere((j) => j.id == job.id);
          if (availableIdx >= 0) {
            if (job.status == DeliveryJobStatus.pending) {
              _availableJobs[availableIdx] = job;
            } else {
              _availableJobs.removeAt(availableIdx);
            }
          }
        });
      },
    );

    // Subscribe to order changes (insert/update) and refresh list
    _ordersChannel?.unsubscribe();
    _ordersChannel = Supabase.instance.client.channel('orders_stream_${user.id}');
    _ordersChannel!
      ..onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'orders',
        callback: (payload) {
          // Refresh to include newly created orders
          _bootstrapJobs();
        },
      )
      ..onPostgresChanges(
        event: PostgresChangeEvent.update,
        schema: 'public',
        table: 'orders',
        callback: (payload) {
          // Refresh to remove accepted/cancelled orders from available list
          _bootstrapJobs();
        },
      )
      ..subscribe();
  }

  @override
  void dispose() {
    _jobsChannel?.unsubscribe();
    _ordersChannel?.unsubscribe();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Driver Dashboard'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.badge_outlined),
            onPressed: () => Navigator.pushNamed(context, '/driver/profile-form'),
            tooltip: 'Driver Profile',
          ),
          IconButton(
            icon: const Icon(Icons.swap_horiz),
            onPressed: () => Navigator.pushNamed(context, '/role-switch'),
            tooltip: 'Switch Role',
          ),
        ],
      ),
      body: Column(
        children: [
          // Online Status Toggle
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Driver Status',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    Switch(
                      value: _isOnline,
                      onChanged: (value) {
                        setState(() => _isOnline = value);
                      },
                      activeColor: AppTheme.successGreen,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Toggle to start receiving jobs',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _isOnline ? AppTheme.successGreen : AppTheme.textHint,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isOnline ? 'Online' : 'Offline',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Stats Cards (always visible for quick glance)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: _buildMiniStatCard('Today\'s Jobs', _availableJobs.length.toString())),
                const SizedBox(width: 8),
                Expanded(child: _buildMiniStatCard('Earnings', '\$248')),
                const SizedBox(width: 8),
                Expanded(child: _buildMiniStatCard('Rating', '4.8')),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Available Jobs or Offline Message
          Expanded(
            child: _isOnline
                ? _buildJobsView()
                : Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.local_shipping_outlined,
                          size: 80,
                          color: AppTheme.textHint,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Go Online to Start Earning',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: AppTheme.textHint,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text('Toggle the switch above to see available deliveries'),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryBlue,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStatCard(String title, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildJobsView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Assigned Deliveries Section
        if (_assignedJobs.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Your Active Jobs',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryBlue,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _assignedJobs.length,
              itemBuilder: (context, index) {
                final job = _assignedJobs[index];
                return _buildAssignedJobCard(job);
              },
            ),
          ),
          const SizedBox(height: 24),
        ],

        // Available Deliveries Section
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Available Jobs',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.filter_list),
                tooltip: 'Filter',
                onPressed: () {},
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _availableJobs.isEmpty && _pastJobs.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.inbox_outlined,
                        size: 60,
                        color: AppTheme.textHint,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No jobs available',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppTheme.textHint,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'New delivery requests and orders will appear here',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textHint,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _availableJobs.length + (_pastJobs.isEmpty ? 0 : 1) + _pastJobs.length,
                  itemBuilder: (context, index) {
                    if (index < _availableJobs.length) {
                      final job = _availableJobs[index];
                      return _buildAvailableJobCard(job);
                    }
                    final pastIndex = index - _availableJobs.length;
                    if (_pastJobs.isNotEmpty && pastIndex == 0) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Divider(),
                            Text(
                              'Past Deliveries',
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      );
                    }
                    final job = _pastJobs[pastIndex - (_pastJobs.isNotEmpty ? 1 : 0)];
                    return _buildAvailableJobCard(job);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildAssignedJobCard(DeliveryJob job) {
    return Container(
      width: 200,
      margin: const EdgeInsets.only(right: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    job.jobTitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.successGreen.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      job.statusLabel,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.successGreen,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '\$${job.jobCost.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.successGreen,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                job.vehicleTypeLabel,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/driver/delivery', arguments: job);
                },
                style: AppButtonStyles.primaryButton.copyWith(
                  minimumSize: MaterialStateProperty.all(const Size(double.infinity, 28)),
                ),
                child: const Text('Start Delivery'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvailableJobCard(DeliveryJob job) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with price and quick meta
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: AppTheme.textSecondary, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Text('Pickup', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('\$${job.jobCost.toStringAsFixed(0)}', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                    Text('15 min', style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Text(job.pickupAddressText, style: Theme.of(context).textTheme.bodySmall),
            ),
            const SizedBox(height: 8),
            // Divider line representing route
            Container(height: 1, color: AppTheme.dividerColor),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: AppTheme.textSecondary, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text('Drop-off', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                const Spacer(),
                Row(children: [
                  const Icon(Icons.access_time, size: 16, color: AppTheme.textHint),
                  const SizedBox(width: 4),
                  Text('12 min', style: Theme.of(context).textTheme.bodySmall),
                ]),
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Text(job.dropoffAddressText, style: Theme.of(context).textTheme.bodySmall),
            ),
            const SizedBox(height: 8),
            // Chips row
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (job.jobType == JobType.delivery && job.package != null)
                  _chip(context, job.package!.description.isNotEmpty ? job.package!.description : 'Package'),
                if (job.scheduledTime != null)
                  _chip(context, 'ASAP'),
                _chip(context, job.vehicleTypeLabel),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _rejectJob(job),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 36),
                      side: BorderSide(color: AppTheme.errorRed),
                    ),
                    child: Text('Decline', style: TextStyle(color: AppTheme.errorRed)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _acceptJob(job),
                    style: AppButtonStyles.successButton.copyWith(
                      minimumSize: MaterialStateProperty.all(const Size(double.infinity, 36)),
                    ),
                    child: const Text('Accept Job'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(BuildContext context, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Text(text, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppTheme.textSecondary)),
    );
  }

  Future<void> _acceptJob(DeliveryJob job) async {
    try {
      final driverId = _authService.currentUser?.id ?? '';
      bool success = false;
      if (job.jobType == JobType.order) {
        success = await _supabaseService.acceptOrderJob(job.id, driverId);
      } else {
        success = await _supabaseService.acceptDeliveryJob(job.id, driverId);
      }
      if (success) {
        // Update order status if this is an order job
        if (job.jobType == JobType.order) {
          await SupabaseService.updateOrderStatus(job.id, 'accepted');
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Job accepted successfully!'),
            backgroundColor: AppTheme.successGreen,
          ),
        );
        
        // Navigate to delivery navigation screen
        Navigator.pushNamed(
          context, 
          '/driver/delivery', 
          arguments: job,
        );
        
        // Refresh the list
        _bootstrapJobs();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to accept job: $e'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
    }
  }

  Future<void> _rejectJob(DeliveryJob job) async {
    try {
      final driverId = _authService.currentUser?.id ?? '';
      bool success = false;
      if (job.jobType == JobType.order) {
        success = await _supabaseService.rejectOrderJob(job.id, driverId);
      } else {
        success = await _supabaseService.rejectDeliveryJob(job.id, driverId);
      }
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Job rejected'),
            backgroundColor: AppTheme.warningOrange,
          ),
        );
        _bootstrapJobs();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to reject job: $e'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
    }
  }
}