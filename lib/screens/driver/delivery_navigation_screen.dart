import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../models/delivery_job.dart';
import '../../models/address.dart';

class DeliveryNavigationScreen extends StatefulWidget {
  final DeliveryJob job;

  const DeliveryNavigationScreen({super.key, required this.job});

  @override
  State<DeliveryNavigationScreen> createState() => _DeliveryNavigationScreenState();
}

class _DeliveryNavigationScreenState extends State<DeliveryNavigationScreen> {
  late MapController _mapController;
  late LatLng _currentLocation;
  late LatLng _pickupLocation;
  late LatLng _deliveryLocation;
  bool _isAtPickup = false;
  bool _isAtDelivery = false;
  String _currentStep = 'Navigate to pickup location';
  int _currentStepIndex = 0;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _initializeLocations();
  }

  void _initializeLocations() {
    // For demo purposes, using Addis Ababa coordinates
    // In production, you'd get the driver's actual location
    _currentLocation = const LatLng(9.0320, 38.7636); // Addis Ababa center
    
    if (widget.job.jobType == JobType.delivery) {
      // For delivery jobs, use pickup and dropoff locations
      _pickupLocation = _addressToLatLng(widget.job.pickupLocation!);
      _deliveryLocation = _addressToLatLng(widget.job.dropoffLocations!.first);
    } else {
      // For order jobs, use product location and delivery address
      _pickupLocation = _addressToLatLng(widget.job.pickupAddress!);
      _deliveryLocation = _addressToLatLng(widget.job.deliveryAddress!);
    }
  }

  LatLng _addressToLatLng(Address address) {
    // Prefer exact coordinates if available
    if (address.latitude != 0 && address.longitude != 0) {
      return LatLng(address.latitude, address.longitude);
    }
    // Parse coordinates embedded in address text, e.g. "... (9.01234, 38.76543)"
    final match = RegExp(r"\(([\-\d\.]+),\s*([\-\d\.]+)\)").firstMatch(address.fullAddress);
    if (match != null) {
      final lat = double.tryParse(match.group(1)!);
      final lng = double.tryParse(match.group(2)!);
      if (lat != null && lng != null) return LatLng(lat, lng);
    }

    // Fallback demo coordinates based on address content
    final addressText = address.fullAddress.toLowerCase();
    if (addressText.contains('bole')) {
      return const LatLng(8.9806, 38.7578); // Bole area
    } else if (addressText.contains('kirkos')) {
      return const LatLng(9.0000, 38.7500); // Kirkos area
    } else if (addressText.contains('arada')) {
      return const LatLng(9.0200, 38.7600); // Arada area
    } else {
      // Random location around Addis Ababa
      return LatLng(
        9.0320 + (DateTime.now().millisecond % 100 - 50) / 1000,
        38.7636 + (DateTime.now().millisecond % 100 - 50) / 1000,
      );
    }
  }

  void _nextStep() {
    if (_currentStepIndex == 0) {
      // Arrived at pickup
      setState(() {
        _currentStepIndex = 1;
        _currentStep = 'Pick up the package';
        _isAtPickup = true;
      });
    } else if (_currentStepIndex == 1) {
      // Picked up, now go to delivery
      setState(() {
        _currentStepIndex = 2;
        _currentStep = 'Navigate to delivery location';
        _isAtPickup = false;
      });
      _centerMapOnDelivery();
    } else if (_currentStepIndex == 2) {
      // Arrived at delivery
      setState(() {
        _currentStepIndex = 3;
        _currentStep = 'Deliver the package';
        _isAtDelivery = true;
      });
    }
  }

  void _centerMapOnPickup() {
    _mapController.move(_pickupLocation, 15.0);
  }

  void _centerMapOnDelivery() {
    _mapController.move(_deliveryLocation, 15.0);
  }

  void _openNavigationApp(LatLng destination, String label) async {
    final url = 'https://www.google.com/maps/dir/?api=1&destination=${destination.latitude},${destination.longitude}&travelmode=driving';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open navigation app')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Delivery Navigation'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _mapController.move(_currentLocation, 13.0),
            tooltip: 'Reset Map',
          ),
        ],
      ),
      body: Column(
        children: [
          // Progress indicator
          Container(
            padding: const EdgeInsets.all(16),
            color: AppTheme.primaryBlue.withOpacity(0.1),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      _currentStepIndex >= 0 ? Icons.location_on : Icons.location_off,
                      color: _currentStepIndex >= 0 ? AppTheme.successGreen : AppTheme.textHint,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Go to pickup location',
                        style: TextStyle(
                          fontWeight: _currentStepIndex >= 0 ? FontWeight.bold : FontWeight.normal,
                          color: _currentStepIndex >= 0 ? AppTheme.successGreen : AppTheme.textHint,
                        ),
                      ),
                    ),
                    if (_currentStepIndex > 0)
                      Icon(Icons.check_circle, color: AppTheme.successGreen),
                  ],
                ),
                if (_currentStepIndex >= 1) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        _currentStepIndex >= 1 ? Icons.inventory : Icons.inventory_2,
                        color: _currentStepIndex >= 1 ? AppTheme.successGreen : AppTheme.textHint,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Pick up package',
                          style: TextStyle(
                            fontWeight: _currentStepIndex >= 1 ? FontWeight.bold : FontWeight.normal,
                            color: _currentStepIndex >= 1 ? AppTheme.successGreen : AppTheme.textHint,
                          ),
                        ),
                      ),
                      if (_currentStepIndex > 1)
                        Icon(Icons.check_circle, color: AppTheme.successGreen),
                    ],
                  ),
                ],
                if (_currentStepIndex >= 2) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        _currentStepIndex >= 2 ? Icons.location_on : Icons.location_off,
                        color: _currentStepIndex >= 2 ? AppTheme.successGreen : AppTheme.textHint,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Go to delivery location',
                          style: TextStyle(
                            fontWeight: _currentStepIndex >= 2 ? FontWeight.bold : FontWeight.normal,
                            color: _currentStepIndex >= 2 ? AppTheme.successGreen : AppTheme.textHint,
                          ),
                        ),
                      ),
                      if (_currentStepIndex > 2)
                        Icon(Icons.check_circle, color: AppTheme.successGreen),
                    ],
                  ),
                ],
                if (_currentStepIndex >= 3) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        _currentStepIndex >= 3 ? Icons.delivery_dining : Icons.delivery_dining_outlined,
                        color: _currentStepIndex >= 3 ? AppTheme.successGreen : AppTheme.textHint,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Deliver package',
                          style: TextStyle(
                            fontWeight: _currentStepIndex >= 3 ? FontWeight.bold : FontWeight.normal,
                            color: _currentStepIndex >= 3 ? AppTheme.successGreen : AppTheme.textHint,
                          ),
                        ),
                      ),
                      if (_currentStepIndex > 3)
                        Icon(Icons.check_circle, color: AppTheme.successGreen),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // Current step display
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  _getStepIcon(),
                  color: AppTheme.primaryBlue,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _currentStep,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Map
          Expanded(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _pickupLocation,
                initialZoom: 13.0,
                onMapReady: () {
                  _centerMapOnPickup();
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                  userAgentPackageName: 'com.fetchit.app',
                ),
                
                // Current location marker
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentLocation,
                      width: 40,
                      height: 40,
                      child: Icon(
                        Icons.my_location,
                        color: AppTheme.primaryBlue,
                        size: 40,
                      ),
                    ),
                  ],
                ),

                // Pickup location marker
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _pickupLocation,
                      width: 50,
                      height: 50,
                      child: Container(
                        decoration: BoxDecoration(
                          color: _isAtPickup ? AppTheme.successGreen : AppTheme.primaryBlue,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Icon(
                          Icons.location_on,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                    ),
                  ],
                ),

                // Delivery location marker
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _deliveryLocation,
                      width: 50,
                      height: 50,
                      child: Container(
                        decoration: BoxDecoration(
                          color: _isAtDelivery ? AppTheme.successGreen : AppTheme.accentAmber,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Icon(
                          Icons.flag,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Action buttons
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                if (_currentStepIndex == 0) ...[
                  // Navigation to pickup
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _openNavigationApp(_pickupLocation, 'Pickup Location'),
                          icon: const Icon(Icons.navigation),
                          label: const Text('Navigate to Pickup'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: _nextStep,
                        icon: const Icon(Icons.check),
                        label: const Text('Arrived'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.successGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ],
                  ),
                ] else if (_currentStepIndex == 1) ...[
                  // Pickup confirmation
                  ElevatedButton.icon(
                    onPressed: _nextStep,
                    icon: const Icon(Icons.inventory),
                    label: const Text('Package Picked Up'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.successGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                ] else if (_currentStepIndex == 2) ...[
                  // Navigation to delivery
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _openNavigationApp(_deliveryLocation, 'Delivery Location'),
                          icon: const Icon(Icons.navigation),
                          label: const Text('Navigate to Delivery'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.accentAmber,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: _nextStep,
                        icon: const Icon(Icons.check),
                        label: const Text('Arrived'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.successGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ],
                  ),
                ] else if (_currentStepIndex == 3) ...[
                  // Delivery confirmation
                  ElevatedButton.icon(
                    onPressed: () {
                      // Mark delivery as completed
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Delivery completed successfully!'),
                          backgroundColor: AppTheme.successGreen,
                        ),
                      );
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.done_all),
                    label: const Text('Delivery Completed'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.successGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                ],

                const SizedBox(height: 8),
                
                // Quick actions
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _centerMapOnPickup,
                        icon: const Icon(Icons.location_on),
                        label: const Text('Show Pickup'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.primaryBlue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _centerMapOnDelivery,
                        icon: const Icon(Icons.flag),
                        label: const Text('Show Delivery'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.accentAmber,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _getStepIcon() {
    switch (_currentStepIndex) {
      case 0:
        return Icons.navigation;
      case 1:
        return Icons.inventory;
      case 2:
        return Icons.navigation;
      case 3:
        return Icons.delivery_dining;
      default:
        return Icons.navigation;
    }
  }
}
