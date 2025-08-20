import 'package:flutter/material.dart';
import '../../constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/services/supabase_service.dart';
import '../../core/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _quantityController = TextEditingController();
  final _locationController = TextEditingController();
  double? _locLat;
  double? _locLng;

  String _composeLocation() {
    final label = _locationController.text.trim();
    if (_locLat != null && _locLng != null) {
      return '$label (${_locLat!.toStringAsFixed(5)}, ${_locLng!.toStringAsFixed(5)})';
    }
    return label;
  }
  
  String _selectedCategory = AppConstants.productCategories.first;
  bool _isLoading = false;
  bool _isNegotiable = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _addProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // Build DB payload (snake_case) matching Supabase schema
      final authUserId = Supabase.instance.client.auth.currentUser?.id ?? AuthService().currentUser?.id ?? '';
      final sellerName = AuthService().currentUser?.name ?? _nameController.text.trim();

      final dbProduct = {
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'price': double.parse(_priceController.text.trim()),
        'quantity': int.parse(_quantityController.text.trim()),
        'category': _selectedCategory,
        'seller_id': authUserId,
        'seller_name': sellerName,
        'location': _composeLocation(),
        'images': <String>[],
        'is_available': true,
        'is_negotiable': _isNegotiable,
      };

      // TODO: replace seller_id/seller_name with real auth user/profile values

      final success = await SupabaseService.createProductFromDbMap(dbProduct);
      if (!success) throw Exception('Failed to create product');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product added successfully!'),
          backgroundColor: AppTheme.successGreen,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add product: $e'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Add Product'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Product Image Upload Placeholder
              Container(
                height: 200,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.dividerColor),
                ),
                child: InkWell(
                  onTap: () {
                    // Photo upload functionality
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_a_photo,
                        size: 48,
                        color: AppTheme.textHint,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Add Product Photos',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textHint,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Product Name
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Product Name',
                  prefixIcon: Icon(Icons.inventory_2_outlined),
                ),
                validator: (value) => Validators.required(value, 'Product name'),
              ),
              const SizedBox(height: 16),

              // Category Dropdown
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: AppConstants.productCategories
                    .map((category) => DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedCategory = value);
                  }
                },
              ),
              const SizedBox(height: 16),

              // Description
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  prefixIcon: Icon(Icons.description_outlined),
                ),
                maxLines: 3,
                validator: (value) => Validators.required(value, 'Description'),
              ),
              const SizedBox(height: 16),

              // Location picker
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _locationController,
                      decoration: const InputDecoration(
                        labelText: 'Location (label)',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                      validator: (value) => Validators.required(value, 'Location'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final picked = await Navigator.pushNamed(context, '/location-picker');
                      if (picked != null && mounted) {
                        // picked is LatLng
                        final latLng = picked as dynamic; // avoid import dependency here
                        setState(() {
                          _locLat = latLng.latitude as double;
                          _locLng = latLng.longitude as double;
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Location set: ${_locLat!.toStringAsFixed(5)}, ${_locLng!.toStringAsFixed(5)}')),
                        );
                      }
                    },
                    icon: const Icon(Icons.map),
                    label: const Text('Pick on Map'),
                    style: AppButtonStyles.primaryButton,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Price and Quantity Row
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceController,
                      decoration: const InputDecoration(
                        labelText: 'Price',
                        prefixIcon: Icon(Icons.attach_money),
                      ),
                      keyboardType: TextInputType.number,
                      validator: Validators.price,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _quantityController,
                      decoration: const InputDecoration(
                        labelText: 'Quantity',
                        prefixIcon: Icon(Icons.inventory_outlined),
                      ),
                      keyboardType: TextInputType.number,
                      validator: Validators.quantity,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // Negotiable Toggle
              Row(
                children: [
                  Icon(
                    _isNegotiable ? Icons.attach_money : Icons.tag,
                    color: _isNegotiable ? AppTheme.accentAmber : AppTheme.successGreen,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Pricing Type',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Switch(
                    value: _isNegotiable,
                    onChanged: (value) => setState(() => _isNegotiable = value),
                    activeColor: AppTheme.accentAmber,
                  ),
                  Text(
                    _isNegotiable ? 'Negotiable' : 'Fixed',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: _isNegotiable ? AppTheme.accentAmber : AppTheme.successGreen,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Add Product Button
              ElevatedButton(
                onPressed: _isLoading ? null : _addProduct,
                style: AppButtonStyles.primaryButton,
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text('Add Product'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}