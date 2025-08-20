import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../models/delivery_job.dart';
import '../../models/address.dart';
import '../../core/services/supabase_service.dart';

class ActiveDeliveryScreen extends StatefulWidget {
  final DeliveryJob job;

  const ActiveDeliveryScreen({super.key, required this.job});

  @override
  State<ActiveDeliveryScreen> createState() => _ActiveDeliveryScreenState();
}

class _ActiveDeliveryScreenState extends State<ActiveDeliveryScreen> {
  late MapController _mapController;
  late LatLng _pickupLocation;
  late LatLng _dropoffLocation;
  late LatLng _currentLocation;
  int _currentStep = 0; // 0: Navigate to pickup, 1: Picked Up, 2: In Transit, 3: Delivered
  List<LatLng> _routeToPickup = [];
  List<LatLng> _routePickupToDropoff = [];
  bool _loadingRoutes = true;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _initializeLocations();
    _currentStep = _statusToStep(widget.job.status);
    _loadRoutes();
  }

  void _initializeLocations() {
    if (widget.job.jobType == JobType.delivery) {
      _pickupLocation = _toLatLng(widget.job.pickupLocation);
      _dropoffLocation = _toLatLng(
        (widget.job.dropoffLocations != null && widget.job.dropoffLocations!.isNotEmpty)
            ? widget.job.dropoffLocations!.first
            : null,
      );
    } else {
      _pickupLocation = _toLatLng(widget.job.pickupAddress);
      _dropoffLocation = _toLatLng(widget.job.deliveryAddress);
    }

    // Demo current location around Addis Ababa; replace with geolocator if needed
    _currentLocation = const LatLng(9.0320, 38.7636);
  }

  LatLng _toLatLng(Address? address) {
    if (address == null) return const LatLng(9.0320, 38.7636);
    if (address.latitude != 0 && address.longitude != 0) {
      return LatLng(address.latitude, address.longitude);
    }
    // Fallback: pseudo-random nearby point (demo only)
    return LatLng(9.0320 + (address.hashCode % 50) / 1000, 38.7636 + (address.hashCode % 50) / 1000);
  }

  Future<void> _loadRoutes() async {
    setState(() => _loadingRoutes = true);
    try {
      final toPickup = await _fetchRoute(_currentLocation, _pickupLocation);
      final pickupToDrop = await _fetchRoute(_pickupLocation, _dropoffLocation);
      if (!mounted) return;
      setState(() {
        _routeToPickup = toPickup;
        _routePickupToDropoff = pickupToDrop;
        _loadingRoutes = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        // Fallback straight lines
        _routeToPickup = [_currentLocation, _pickupLocation];
        _routePickupToDropoff = [_pickupLocation, _dropoffLocation];
        _loadingRoutes = false;
      });
    }
  }

  Future<List<LatLng>> _fetchRoute(LatLng start, LatLng end) async {
    final uri = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/'
      '${start.longitude},${start.latitude};${end.longitude},${end.latitude}'
      '?overview=full&geometries=geojson',
    );
    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      return [start, end];
    }
    final data = json.decode(res.body) as Map<String, dynamic>;
    final routes = data['routes'] as List?;
    if (routes == null || routes.isEmpty) return [start, end];
    final geometry = routes.first['geometry'] as Map<String, dynamic>;
    final coords = geometry['coordinates'] as List<dynamic>;
    return coords
        .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
        .toList();
  }

  int _statusToStep(DeliveryJobStatus status) {
    switch (status) {
      case DeliveryJobStatus.pending:
      case DeliveryJobStatus.accepted:
        return 0;
      case DeliveryJobStatus.pickedUp:
        return 1;
      case DeliveryJobStatus.enRoute:
        return 2;
      case DeliveryJobStatus.delivered:
        return 3;
      case DeliveryJobStatus.cancelled:
        return 0;
    }
  }

  // Simple demo ETA/distance
  String get _etaText => _currentStep >= 2 ? '15 min' : '—';
  String get _distanceText => _currentStep >= 2 ? '2.3 km' : '—';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Active Delivery'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Call',
            icon: const Icon(Icons.call),
            onPressed: _onCall,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeaderProgress(context),
            _buildMap(context),
            _buildProgressList(context),
            _buildStatsRow(context),
            _buildPackageDetails(context),
            _buildPrimaryActions(context),
            _buildQuickActions(context),
            _buildRecipient(context),
            _buildReportIssue(context),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderProgress(BuildContext context) {
    final stages = 3;
    final completedSegments = _currentStep.clamp(0, stages - 1);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Order #${_shortId(widget.job.id)}',
                  style: Theme.of(context).textTheme.bodyMedium),
              Text(
                _currentStep < 3 ? 'In Transit' : 'Completed',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppTheme.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Stack(
            children: [
              Container(
                height: 6,
                decoration: BoxDecoration(
                  color: AppTheme.dividerColor,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              FractionallySizedBox(
                widthFactor: (completedSegments + 1) / stages,
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('${(_currentStep + 1).clamp(1, 3)} of $stages',
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _buildMap(BuildContext context) {
    return Container(
      height: 396,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _pickupLocation,
            initialZoom: 13,
            onMapReady: () {
              _mapController.move(_pickupLocation, 13);
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.fetchit.app',
            ),
            if (_routeToPickup.isNotEmpty)
              PolylineLayer(
                polylines: [
                  Polyline(points: _routeToPickup, color: AppTheme.primaryBlue.withOpacity(0.8), strokeWidth: 4),
                ],
              ),
            if (_routePickupToDropoff.isNotEmpty)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: _routePickupToDropoff,
                    color: _currentStep >= 2 ? Colors.red : AppTheme.accentAmber.withOpacity(0.9),
                    strokeWidth: 4,
                  ),
                ],
              ),
            MarkerLayer(
              markers: [
                Marker(
                  point: _currentLocation,
                  width: 36,
                  height: 36,
                  child: const Icon(Icons.my_location, color: AppTheme.primaryBlue, size: 28),
                ),
                Marker(
                  point: _pickupLocation,
                  width: 40,
                  height: 40,
                  child: const Icon(Icons.location_on, color: AppTheme.primaryBlue, size: 36),
                ),
                Marker(
                  point: _dropoffLocation,
                  width: 40,
                  height: 40,
                  child: const Icon(Icons.flag, color: AppTheme.accentAmber, size: 32),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressList(BuildContext context) {
    final items = [
      {
        'title': 'Package Picked Up',
        'subtitle': widget.job.pickupAddressText,
        'completed': _currentStep >= 1,
      },
      {
        'title': 'In Transit',
        'subtitle': 'En route to destination',
        'completed': _currentStep >= 2,
      },
      {
        'title': 'Delivery',
        'subtitle': widget.job.dropoffAddressText,
        'completed': _currentStep >= 3,
      },
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Delivery Progress', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ...List.generate(items.length, (i) {
            final item = items[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    (item['completed'] as bool) ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: (item['completed'] as bool) ? AppTheme.successGreen : AppTheme.textHint,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item['title'] as String, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(item['subtitle'] as String, style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          Expanded(child: _smallStatTile(context, 'Distance Remaining', _distanceText)),
          const SizedBox(width: 12),
          Expanded(child: _smallStatTile(context, 'Estimated Time', _etaText)),
        ],
      ),
    );
  }

  Widget _smallStatTile(BuildContext context, String title, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildPackageDetails(BuildContext context) {
    final isDelivery = widget.job.jobType == JobType.delivery;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.inventory_2_outlined),
                const SizedBox(width: 8),
                Text('Package Details', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 12),
            if (isDelivery && widget.job.package != null) ...[
              Text(widget.job.package!.description, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 4),
              Text('Weight: ${widget.job.package!.weight} kg | Size: ${widget.job.package!.sizeLabel}',
                  style: Theme.of(context).textTheme.bodySmall),
            ] else if (widget.job.product != null) ...[
              Text(widget.job.product!.name, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 4),
              Text('Qty: ${widget.job.quantity ?? 1} | Unit: ${widget.job.unitPrice?.toStringAsFixed(2) ?? '-'}',
                  style: Theme.of(context).textTheme.bodySmall),
            ] else ...[
              Text('No additional details', style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryActions(BuildContext context) {
    final canConfirmPickup = _currentStep == 0;
    final canConfirmDelivery = _currentStep >= 2 && _currentStep < 3;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: canConfirmPickup ? _confirmPickup : null,
              icon: const Icon(Icons.inventory),
              label: const Text('Pickup Confirmed'),
              style: ElevatedButton.styleFrom(
                backgroundColor: canConfirmPickup ? AppTheme.successGreen : AppTheme.textHint,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: canConfirmDelivery ? _confirmDelivery : null,
              icon: const Icon(Icons.done_all),
              label: const Text('Confirm Delivery'),
              style: ElevatedButton.styleFrom(
                backgroundColor: canConfirmDelivery ? AppTheme.successGreen : AppTheme.textHint,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _showToast('Photo captured (demo)'),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Take Photo'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _showToast('Signature saved (demo)'),
              icon: const Icon(Icons.edit_document),
              label: const Text('Get Signature'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipient(BuildContext context) {
    final name = widget.job.buyerName ?? 'Recipient';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const CircleAvatar(child: Icon(Icons.person)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: Theme.of(context).textTheme.bodyMedium),
                  Text('Recipient', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            IconButton(
              onPressed: _onCall,
              icon: const Icon(Icons.call),
              tooltip: 'Call',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportIssue(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: OutlinedButton.icon(
        onPressed: () => _showToast('Issue reported (demo)'),
        icon: const Icon(Icons.report_problem_outlined),
        label: const Text('Report Issue'),
      ),
    );
  }

  void _confirmPickup() async {
    setState(() {
      _currentStep = 2; // Jump to in-transit in this demo
    });
    // Update order status if this is an order job
    if (widget.job.jobType == JobType.order) {
      await SupabaseService.updateOrderStatus(widget.job.id, 'picked_up');
    }
    _showToast('Pickup confirmed');
  }

  void _confirmDelivery() async {
    setState(() {
      _currentStep = 3;
    });
    // Update order status if this is an order job
    if (widget.job.jobType == JobType.order) {
      await SupabaseService.updateOrderStatus(widget.job.id, 'delivered');
    }
    _showToast('Delivery completed');
    Navigator.pop(context);
  }

  void _onCall() async {
    final uri = Uri.parse('tel:');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      _showToast('Call not available');
    }
  }

  void _showToast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppTheme.primaryBlue),
    );
  }

  String _shortId(String id) {
    final end = id.length > 8 ? 8 : id.length;
    return id.substring(0, end);
  }
}