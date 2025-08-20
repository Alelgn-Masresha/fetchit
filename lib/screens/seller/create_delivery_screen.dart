import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/supabase_service.dart';
import '../../core/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CreateDeliveryScreen extends StatefulWidget {
  const CreateDeliveryScreen({super.key});

  @override
  State<CreateDeliveryScreen> createState() => _CreateDeliveryScreenState();
}

class _CreateDeliveryScreenState extends State<CreateDeliveryScreen> {
  final _pickupLocationController = TextEditingController();
  double? _pickupLat;
  double? _pickupLng;
  final _pickupInstructionsController = TextEditingController();
  final _dropoffLocationController = TextEditingController();
  double? _dropoffLat;
  double? _dropoffLng;
  final _dropoffInstructionsController = TextEditingController();
  final _weightController = TextEditingController();
  final _packageDescriptionController = TextEditingController();
  
  String _selectedPackageType = 'Regular';
  String _selectedVehicleType = 'Car';
  String? _selectedDriverId;
  
  final List<String> _packageTypes = ['Regular', 'Fragile', 'Electronics', 'Food', 'Documents'];
  
  final List<Map<String, dynamic>> _vehicleTypes = [
    {
      'type': 'Motorcycle',
      'icon': Icons.motorcycle,
      'weightLimit': 'Up to 5kg',
      'price': '\$8',
    },
    {
      'type': 'Car',
      'icon': Icons.directions_car,
      'weightLimit': 'Up to 20kg',
      'price': '\$15',
    },
    {
      'type': 'Van',
      'icon': Icons.local_shipping,
      'weightLimit': 'Up to 100kg',
      'price': '\$35',
    },
    {
      'type': 'Truck',
      'icon': Icons.local_shipping,
      'weightLimit': 'Up to 500kg',
      'price': '\$65',
    },
  ];

  List<Map<String, dynamic>> _availableDrivers = [];
  bool _isLoadingDrivers = false;

  @override
  void initState() {
    super.initState();
    _loadAvailableDrivers();
  }

  Future<void> _loadAvailableDrivers() async {
    setState(() => _isLoadingDrivers = true);
    try {
      final drivers = await SupabaseService.getAvailableDrivers(_selectedVehicleType);
      setState(() {
        _availableDrivers = drivers;
        _isLoadingDrivers = false;
      });
    } catch (e) {
      print('Error loading drivers: $e');
      setState(() => _isLoadingDrivers = false);
    }
  }

  void _onVehicleTypeChanged(String vehicleType) {
    setState(() {
      _selectedVehicleType = vehicleType;
      _selectedDriverId = null; // Reset driver selection when vehicle changes
    });
    _loadAvailableDrivers(); // Load drivers for new vehicle type
  }

  @override
  void dispose() {
    _pickupLocationController.dispose();
    _pickupInstructionsController.dispose();
    _dropoffLocationController.dispose();
    _dropoffInstructionsController.dispose();
    _weightController.dispose();
    _packageDescriptionController.dispose();
    super.dispose();
  }

  Future<void> _createDelivery() async {
    if (_pickupLocationController.text.isEmpty || _dropoffLocationController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in pickup and drop-off locations'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }
    if (_selectedDriverId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a driver'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    try {
      final authUserId = Supabase.instance.client.auth.currentUser?.id ?? AuthService().currentUser?.id ?? '';

      final dbDelivery = {
        'seller_id': authUserId,
        'driver_id': _selectedDriverId,
        'pickup_location': {
          'label': 'Pickup',
          'fullAddress': _pickupLocationController.text.trim(),
          if (_pickupLat != null) 'latitude': _pickupLat,
          if (_pickupLng != null) 'longitude': _pickupLng,
        },
        'dropoff_location': {
          'label': 'Dropoff',
          'fullAddress': _dropoffLocationController.text.trim(),
          if (_dropoffLat != null) 'latitude': _dropoffLat,
          if (_dropoffLng != null) 'longitude': _dropoffLng,
        },
        'package_details': {
          'description': _packageDescriptionController.text.trim(),
          'weight': double.tryParse(_weightController.text.trim()) ?? 0.0,
          'type': _selectedPackageType,
        },
        'vehicle_type': _selectedVehicleType,
        'status': 'pending',
      };

      final success = await SupabaseService.createDeliveryFromDbMap(dbDelivery);
      if (!success) throw Exception('Failed to create delivery');

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Delivery created successfully!'),
          backgroundColor: AppTheme.successGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create delivery: $e'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Create Delivery'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Pickup Address Section
            _buildSection(
              title: 'Pickup Address',
              icon: Icons.circle,
              iconColor: Colors.grey[600]!,
              children: [
                TextFormField(
                  controller: _pickupLocationController,
                  decoration: const InputDecoration(
                    hintText: 'Search pickup location',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await Navigator.pushNamed(context, '/location-picker');
                      if (picked != null && mounted) {
                        final latLng = picked as dynamic;
                        setState(() {
                          _pickupLat = latLng.latitude as double;
                          _pickupLng = latLng.longitude as double;
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Pickup pin set: ${_pickupLat!.toStringAsFixed(5)}, ${_pickupLng!.toStringAsFixed(5)}')),
                        );
                      }
                    },
                    icon: const Icon(Icons.map),
                    label: const Text('Pick on Map'),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _pickupInstructionsController,
                  decoration: const InputDecoration(
                    hintText: 'Additional pickup instructions',
                    prefixIcon: Icon(Icons.note_add),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // Drop-off Address Section
            _buildSection(
              title: 'Drop-off Address',
              icon: Icons.location_on,
              iconColor: AppTheme.primaryBlue,
              children: [
                TextFormField(
                  controller: _dropoffLocationController,
                  decoration: const InputDecoration(
                    hintText: 'Search drop-off location',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await Navigator.pushNamed(context, '/location-picker');
                      if (picked != null && mounted) {
                        final latLng = picked as dynamic;
                        setState(() {
                          _dropoffLat = latLng.latitude as double;
                          _dropoffLng = latLng.longitude as double;
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Drop-off pin set: ${_dropoffLat!.toStringAsFixed(5)}, ${_dropoffLng!.toStringAsFixed(5)}')),
                        );
                      }
                    },
                    icon: const Icon(Icons.map),
                    label: const Text('Pick on Map'),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _dropoffInstructionsController,
                  decoration: const InputDecoration(
                    hintText: 'Additional drop-off instructions',
                    prefixIcon: Icon(Icons.note_add),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // Package Details Section
            _buildSection(
              title: 'Package Details',
              icon: Icons.inventory_2,
              iconColor: AppTheme.accentAmber,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _weightController,
                        decoration: const InputDecoration(
                          hintText: 'Weight (kg)',
                          prefixIcon: Icon(Icons.scale),
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedPackageType,
                        decoration: const InputDecoration(
                          labelText: 'Package Type',
                          prefixIcon: Icon(Icons.category),
                        ),
                        items: _packageTypes.map((type) => DropdownMenuItem(
                          value: type,
                          child: Text(type),
                        )).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedPackageType = value);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _packageDescriptionController,
                  decoration: const InputDecoration(
                    hintText: 'Package description',
                    prefixIcon: Icon(Icons.description),
                  ),
                  maxLines: 3,
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // Vehicle Type Section
            _buildSection(
              title: 'Vehicle Type',
              icon: Icons.local_shipping,
              iconColor: AppTheme.secondaryGreen,
              children: [
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.2,
                  ),
                  itemCount: _vehicleTypes.length,
                  itemBuilder: (context, index) {
                    final vehicle = _vehicleTypes[index];
                    final isSelected = _selectedVehicleType == vehicle['type'];
                    
                    return GestureDetector(
                      onTap: () {
                        _onVehicleTypeChanged(vehicle['type']);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected ? AppTheme.primaryBlue.withOpacity(0.1) : AppTheme.surfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? AppTheme.primaryBlue : AppTheme.dividerColor,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                vehicle['icon'],
                                size: 32,
                                color: isSelected ? AppTheme.primaryBlue : AppTheme.textSecondary,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                vehicle['type'],
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: isSelected ? AppTheme.primaryBlue : AppTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                vehicle['weightLimit'],
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                vehicle['price'],
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: isSelected ? AppTheme.primaryBlue : AppTheme.successGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // Driver Selection Section
            if (_selectedVehicleType.isNotEmpty)
              _buildSection(
                title: 'Select Driver',
                icon: Icons.person,
                iconColor: AppTheme.primaryBlue,
                children: [
                  Text(
                    'Available drivers for ${_selectedVehicleType}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_isLoadingDrivers)
                    const Center(child: CircularProgressIndicator())
                  else if (_availableDrivers.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.dividerColor),
                      ),
                      child: Text(
                        'No drivers available for ${_selectedVehicleType}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    ..._availableDrivers.map((driver) {
                      final isSelected = _selectedDriverId == driver['id'];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: RadioListTile<String>(
                          title: Text(
                            driver['name'] ?? 'Unknown Driver',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Vehicle: ${driver['vehicle'] ?? 'N/A'}'),
                              Row(
                                children: [
                                  Icon(Icons.star, size: 16, color: AppTheme.accentAmber),
                                  const SizedBox(width: 4),
                                  Text('${driver['rating'] ?? 'N/A'}'),
                                  const SizedBox(width: 16),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppTheme.successGreen.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      driver['status'] ?? 'Unknown',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: AppTheme.successGreen,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          value: driver['id'],
                          groupValue: _selectedDriverId,
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedDriverId = value);
                            }
                          },
                          activeColor: AppTheme.primaryBlue,
                        ),
                      );
                    }).toList(),
                ],
              ),
            
            const SizedBox(height: 32),
            
            // Create Delivery Button
            ElevatedButton(
              onPressed: _createDelivery,
              style: AppButtonStyles.primaryButton,
              child: const Text('Create Delivery'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: iconColor, size: 24),
            const SizedBox(width: 12),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...children,
      ],
    );
  }
}

