import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/supabase_service.dart';
import '../../core/services/auth_service.dart';

class DriverProfileFormScreen extends StatefulWidget {
  const DriverProfileFormScreen({super.key});

  @override
  State<DriverProfileFormScreen> createState() => _DriverProfileFormScreenState();
}

class _DriverProfileFormScreenState extends State<DriverProfileFormScreen> {
  final _formKey = GlobalKey<FormState>();
  String _vehicleType = 'Car';
  final _vehicleModelController = TextEditingController();
  final _licenseNumberController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _vehicleModelController.dispose();
    _licenseNumberController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final user = AuthService().currentUser;
      if (user == null) {
        throw Exception('Not authenticated');
      }

      final success = await SupabaseService.upsertDriverProfile(
        userId: user.id,
        vehicleType: _vehicleType,
        vehicleModel: _vehicleModelController.text.trim(),
        licenseNumber: _licenseNumberController.text.trim(),
      );

      if (!mounted) return;
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Driver profile saved'),
            backgroundColor: AppTheme.successGreen,
          ),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to save driver profile'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Driver Profile'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              value: _vehicleType,
              items: const [
                DropdownMenuItem(value: 'Motorcycle', child: Text('Motorcycle')),
                DropdownMenuItem(value: 'Car', child: Text('Car')),
                DropdownMenuItem(value: 'Van', child: Text('Van')),
                DropdownMenuItem(value: 'Truck', child: Text('Truck')),
              ],
              decoration: const InputDecoration(
                labelText: 'Vehicle Type',
                prefixIcon: Icon(Icons.two_wheeler),
              ),
              onChanged: (v) => setState(() => _vehicleType = v ?? _vehicleType),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _vehicleModelController,
              decoration: const InputDecoration(
                labelText: 'Vehicle Model',
                prefixIcon: Icon(Icons.directions_car),
              ),
              validator: (v) => v == null || v.trim().isEmpty ? 'Vehicle model is required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _licenseNumberController,
              decoration: const InputDecoration(
                labelText: 'License Number',
                prefixIcon: Icon(Icons.credit_card),
              ),
              validator: (v) => v == null || v.trim().isEmpty ? 'License number is required' : null,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isSaving ? null : _save,
              style: AppButtonStyles.primaryButton,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
                    )
                  : const Text('Save'),
            )
          ],
        ),
      ),
    );
  }
}


