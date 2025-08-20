import 'package:flutter/material.dart';
import 'package:fetchit/models/address.dart';
import 'package:fetchit/models/package.dart';
import 'package:fetchit/models/delivery.dart';
import 'package:fetchit/core/services/auth_service.dart';
import 'package:fetchit/services/delivery_service.dart';
import 'package:fetchit/widgets/step_indicator.dart';
import 'package:uuid/uuid.dart';

class CreateDeliveryScreen extends StatefulWidget {
  const CreateDeliveryScreen({super.key});

  @override
  State<CreateDeliveryScreen> createState() => _CreateDeliveryScreenState();
}

class _CreateDeliveryScreenState extends State<CreateDeliveryScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  bool _isLoading = false;

  Address? _pickupLocation;
  List<Address> _dropoffLocations = [];
  Package? _package;
  VehicleType _vehicleType = VehicleType.van;
  DateTime _scheduledTime = DateTime.now();
  PaymentMethod _paymentMethod = PaymentMethod.chapa;

  final List<String> _stepTitles = [
    'Pickup Location',
    'Drop-off Location',
    'Package Details',
    'Vehicle & Schedule',
    'Payment & Confirm',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Delivery'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
      ),
      body: Column(
        children: [
          StepIndicator(
            currentStep: _currentStep,
            totalSteps: _stepTitles.length,
            stepTitles: _stepTitles,
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildPickupStep(),
                _buildDropoffStep(),
                _buildPackageStep(),
                _buildVehicleScheduleStep(),
                _buildPaymentConfirmStep(),
              ],
            ),
          ),
          _buildNavigationButtons(),
        ],
      ),
    );
  }

  Widget _buildPickupStep() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            'Where should we pick up?',
            'Select or enter pickup location',
            Icons.my_location_outlined,
          ),
          const SizedBox(height: 24),
          _buildLocationOption(
            'Use Current Location',
            'Auto-detect GPS location',
            Icons.gps_fixed,
            () => _setCurrentLocation(),
          ),
          const SizedBox(height: 16),
          _buildLocationOption(
            'Main Warehouse',
            'Megenagna, Addis Ababa',
            Icons.warehouse_outlined,
            () => _setPickupLocation('Main Warehouse', 'Megenagna, Addis Ababa', 9.0317, 38.7467),
          ),
          const SizedBox(height: 16),
          _buildLocationOption(
            'Shop Location',
            'Piassa, Addis Ababa',
            Icons.store_outlined,
            () => _setPickupLocation('Shop Location', 'Piassa, Addis Ababa', 9.0458, 38.7578),
          ),
          const SizedBox(height: 16),
          _buildLocationOption(
            'Enter Manually',
            'Type address manually',
            Icons.edit_location_outlined,
            () => _showManualLocationEntry(true),
          ),
        ],
      ),
    );
  }

  Widget _buildDropoffStep() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            'Where to deliver?',
            'Add one or more delivery locations',
            Icons.location_on_outlined,
          ),
          const SizedBox(height: 24),
          if (_dropoffLocations.isNotEmpty) ...[
            ..._dropoffLocations.asMap().entries.map((entry) {
              final index = entry.key;
              final location = entry.value;
              return _buildDropoffLocationCard(location, index);
            }),
            const SizedBox(height: 16),
          ],
          _buildAddLocationButton(),
        ],
      ),
    );
  }

  Widget _buildPackageStep() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStepHeader(
              'Package Details',
              'Tell us about what you\'re sending',
              Icons.inventory_2_outlined,
            ),
            const SizedBox(height: 24),
            _buildPackageForm(),
          ],
        ),
      ),
    );
  }

  Widget _buildVehicleScheduleStep() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            'Vehicle & Schedule',
            'Choose vehicle type and delivery time',
            Icons.schedule_outlined,
          ),
          const SizedBox(height: 24),
          _buildVehicleSelection(),
          const SizedBox(height: 24),
          _buildScheduleSelection(),
        ],
      ),
    );
  }

  Widget _buildPaymentConfirmStep() {
    final cost = _pickupLocation != null && _dropoffLocations.isNotEmpty && _package != null
        ? DeliveryService.calculateDeliveryCost(_pickupLocation!, _dropoffLocations, _vehicleType, _package!)
        : 0.0;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            'Payment & Confirm',
            'Review and complete your delivery',
            Icons.payment_outlined,
          ),
          const SizedBox(height: 24),
          _buildPaymentMethodSelection(),
          const SizedBox(height: 24),
          _buildCostBreakdown(cost),
          const SizedBox(height: 24),
          _buildDeliverySummary(),
        ],
      ),
    );
  }

  Widget _buildStepHeader(String title, String subtitle, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Theme.of(context).colorScheme.primary),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Divider(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2)),
      ],
    );
  }

  Widget _buildLocationOption(String title, String subtitle, IconData icon, VoidCallback onTap) {
    final isSelected = _pickupLocation?.label == title;
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected 
              ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3)
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected 
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected 
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Theme.of(context).colorScheme.primary : null,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: Theme.of(context).colorScheme.primary,
              ),
          ],
        ),
      ),
    );
  }

  // Additional widget methods would continue here...
  // For brevity, I'll implement the key navigation and form methods

  Widget _buildNavigationButtons() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          if (_currentStep > 0)
            Expanded(
              child: OutlinedButton(
                onPressed: _previousStep,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Back'),
              ),
            ),
          if (_currentStep > 0) const SizedBox(width: 16),
          Expanded(
            flex: _currentStep == 0 ? 1 : 1,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _nextStep,
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : Text(
                      _currentStep == _stepTitles.length - 1 ? 'Create Delivery' : 'Next',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  void _nextStep() {
    if (_currentStep < _stepTitles.length - 1) {
      if (_canProceedToNextStep()) {
        setState(() => _currentStep++);
        _pageController.nextPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    } else {
      _createDelivery();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  bool _canProceedToNextStep() {
    switch (_currentStep) {
      case 0:
        return _pickupLocation != null;
      case 1:
        return _dropoffLocations.isNotEmpty;
      case 2:
        return _package != null;
      case 3:
        return true;
      case 4:
        return true;
      default:
        return false;
    }
  }

  void _setCurrentLocation() {
    setState(() {
      _pickupLocation = Address(
        id: const Uuid().v4(),
        label: 'Current Location',
        fullAddress: 'Current GPS Location',
        latitude: 9.0317,
        longitude: 38.7467,
      );
    });
  }

  void _setPickupLocation(String label, String address, double lat, double lng) {
    setState(() {
      _pickupLocation = Address(
        id: const Uuid().v4(),
        label: label,
        fullAddress: address,
        latitude: lat,
        longitude: lng,
      );
    });
  }

  void _showManualLocationEntry(bool isPickup) {
    // Implementation for manual location entry dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isPickup ? 'Enter Pickup Location' : 'Enter Drop-off Location'),
        content: const Text('Manual location entry would be implemented here with address input and map integration.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              if (isPickup) {
                _setPickupLocation('Custom Location', 'Manually entered address', 9.0317, 38.7467);
              } else {
                _addDropoffLocation('Custom Drop-off', 'Manually entered address', 8.9806, 38.7578);
              }
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  void _addDropoffLocation(String label, String address, double lat, double lng) {
    setState(() {
      _dropoffLocations.add(Address(
        id: const Uuid().v4(),
        label: label,
        fullAddress: address,
        latitude: lat,
        longitude: lng,
      ));
    });
  }

  Widget _buildDropoffLocationCard(Address location, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                '${index + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  location.label,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  location.fullAddress,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.delete_outline,
              color: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => _removeDropoffLocation(index),
          ),
        ],
      ),
    );
  }

  Widget _buildAddLocationButton() {
    return GestureDetector(
      onTap: () => _showAddDropoffDialog(),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
            style: BorderStyle.solid,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_location_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Text(
              'Add Drop-off Location',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddDropoffDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Add Drop-off Location',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(Icons.location_on_outlined),
              title: const Text('Customer Office'),
              subtitle: const Text('Bole Atlas, Addis Ababa'),
              onTap: () {
                Navigator.pop(context);
                _addDropoffLocation('Customer Office', 'Bole Atlas, Addis Ababa', 8.9806, 38.7578);
              },
            ),
            ListTile(
              leading: const Icon(Icons.business_outlined),
              title: const Text('Branch Office'),
              subtitle: const Text('CMC, Addis Ababa'),
              onTap: () {
                Navigator.pop(context);
                _addDropoffLocation('Branch Office', 'CMC, Addis Ababa', 9.0054, 38.7636);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_location_outlined),
              title: const Text('Enter Manually'),
              subtitle: const Text('Type address or pin on map'),
              onTap: () {
                Navigator.pop(context);
                _showManualLocationEntry(false);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _removeDropoffLocation(int index) {
    setState(() => _dropoffLocations.removeAt(index));
  }

  Widget _buildPackageForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Package Size',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: PackageSize.values.map((size) {
            final isSelected = _package?.size == size;
            return GestureDetector(
              onTap: () => _updatePackageSize(size),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected 
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected 
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
                  ),
                ),
                child: Text(
                  _getSizeLabel(size),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: isSelected ? Colors.white : Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
        TextFormField(
          decoration: InputDecoration(
            labelText: 'Weight (kg)',
            hintText: 'Enter package weight',
            prefixIcon: const Icon(Icons.scale_outlined),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: Theme.of(context).colorScheme.surface,
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (value) => _updatePackageWeight(double.tryParse(value) ?? 0),
        ),
        const SizedBox(height: 16),
        TextFormField(
          decoration: InputDecoration(
            labelText: 'Package Description',
            hintText: 'e.g., 20 cartons of milk',
            prefixIcon: const Icon(Icons.description_outlined),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: Theme.of(context).colorScheme.surface,
          ),
          maxLines: 2,
          onChanged: (value) => _updatePackageDescription(value),
        ),
        const SizedBox(height: 16),
        SwitchListTile(
          title: const Text('Fragile Item'),
          subtitle: const Text('Requires special handling'),
          value: _package?.isFragile ?? false,
          onChanged: (value) => _updatePackageFragile(value),
          activeColor: Theme.of(context).colorScheme.tertiary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          tileColor: Theme.of(context).colorScheme.surface,
        ),
      ],
    );
  }

  Widget _buildVehicleSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Vehicle Type',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: VehicleType.values.map((type) {
            final isSelected = _vehicleType == type;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _vehicleType = type),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isSelected 
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected 
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _getVehicleIcon(type),
                        color: isSelected ? Colors.white : Theme.of(context).colorScheme.onSurface,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        type.name.toUpperCase(),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: isSelected ? Colors.white : Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildScheduleSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Schedule',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildScheduleOption('Now', 'Deliver immediately', DateTime.now()),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildScheduleOption('Later', 'Schedule for later', DateTime.now().add(const Duration(hours: 2))),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildScheduleOption(String title, String subtitle, DateTime time) {
    final isSelected = _scheduledTime.difference(DateTime.now()).inHours < 1;
    final isNow = title == 'Now';
    
    return GestureDetector(
      onTap: () => setState(() => _scheduledTime = time),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: (isNow ? isSelected : !isSelected)
              ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3)
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: (isNow ? isSelected : !isSelected)
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethodSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Payment Method',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        ...PaymentMethod.values.map((method) {
          final isSelected = _paymentMethod == method;
          return GestureDetector(
            onTap: () => setState(() => _paymentMethod = method),
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isSelected 
                    ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3)
                    : Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected 
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _getPaymentIcon(method),
                    color: isSelected 
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                  const SizedBox(width: 16),
                  Text(
                    _getPaymentLabel(method),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Theme.of(context).colorScheme.primary : null,
                    ),
                  ),
                  const Spacer(),
                  if (isSelected)
                    Icon(
                      Icons.check_circle,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildCostBreakdown(double cost) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Base Cost',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              Text(
                '50 ETB',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Vehicle & Distance',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              Text(
                '${(cost - 50).toStringAsFixed(0)} ETB',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
          if (_dropoffLocations.length > 1) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Multiple Stops',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  '${(_dropoffLocations.length - 1) * 25} ETB',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ],
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${cost.toStringAsFixed(0)} ETB',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDeliverySummary() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Delivery Summary',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildSummaryRow('Pickup', _pickupLocation?.fullAddress ?? ''),
          _buildSummaryRow('Drop-off', '${_dropoffLocations.length} location(s)'),
          _buildSummaryRow('Vehicle', _vehicleType.name.toUpperCase()),
          _buildSummaryRow('Schedule', _scheduledTime.difference(DateTime.now()).inHours < 1 ? 'Now' : 'Later'),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getVehicleIcon(VehicleType type) {
    switch (type) {
      case VehicleType.motorcycle:
        return Icons.two_wheeler_outlined;
      case VehicleType.van:
        return Icons.airport_shuttle_outlined;
      case VehicleType.truck:
        return Icons.local_shipping_outlined;
    }
  }

  IconData _getPaymentIcon(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.wallet:
        return Icons.account_balance_wallet_outlined;
      case PaymentMethod.chapa:
        return Icons.payment_outlined;
      case PaymentMethod.cod:
        return Icons.money_outlined;
    }
  }

  String _getPaymentLabel(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.wallet:
        return 'In-app Wallet';
      case PaymentMethod.chapa:
        return 'Chapa';
      case PaymentMethod.cod:
        return 'Cash on Delivery';
    }
  }

  Future<void> _createDelivery() async {
    if (_pickupLocation == null || _dropoffLocations.isEmpty || _package == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete all required fields')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = await AuthService.getCurrentUser();
      if (user == null) throw Exception('User not found');

      final cost = DeliveryService.calculateDeliveryCost(
        _pickupLocation!,
        _dropoffLocations,
        _vehicleType,
        _package!,
      );

      final delivery = Delivery(
        id: const Uuid().v4(),
        senderId: user.id,
        pickupLocation: _pickupLocation!,
        dropoffLocations: _dropoffLocations,
        package: _package!,
        vehicleType: _vehicleType,
        paymentMethod: _paymentMethod,
        scheduledTime: _scheduledTime,
        cost: cost,
        createdAt: DateTime.now(),
      );

      await DeliveryService.createDelivery(delivery);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Delivery created successfully!'),
            backgroundColor: Theme.of(context).colorScheme.secondary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create delivery: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _getSizeLabel(PackageSize size) {
    switch (size) {
      case PackageSize.small:
        return 'Small (< 5kg)';
      case PackageSize.medium:
        return 'Medium (5-15kg)';
      case PackageSize.large:
        return 'Large (15-30kg)';
      case PackageSize.extraLarge:
        return 'Extra Large (30kg+)';
    }
  }

  void _updatePackageSize(PackageSize size) {
    setState(() {
      _package = Package(
        id: _package?.id ?? const Uuid().v4(),
        size: size,
        weight: _package?.weight ?? 5.0,
        description: _package?.description ?? '',
        isFragile: _package?.isFragile ?? false,
      );
    });
  }

  void _updatePackageWeight(double weight) {
    if (_package != null) {
      setState(() {
        _package = Package(
          id: _package!.id,
          size: _package!.size,
          weight: weight,
          description: _package!.description,
          isFragile: _package!.isFragile,
        );
      });
    }
  }

  void _updatePackageDescription(String description) {
    setState(() {
      _package = Package(
        id: _package?.id ?? const Uuid().v4(),
        size: _package?.size ?? PackageSize.medium,
        weight: _package?.weight ?? 5.0,
        description: description,
        isFragile: _package?.isFragile ?? false,
      );
    });
  }

  void _updatePackageFragile(bool isFragile) {
    if (_package != null) {
      setState(() {
        _package = Package(
          id: _package!.id,
          size: _package!.size,
          weight: _package!.weight,
          description: _package!.description,
          isFragile: isFragile,
        );
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }
}