import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class DeliveryAssignmentScreen extends StatefulWidget {
  const DeliveryAssignmentScreen({super.key});

  @override
  State<DeliveryAssignmentScreen> createState() => _DeliveryAssignmentScreenState();
}

class _DeliveryAssignmentScreenState extends State<DeliveryAssignmentScreen> {
  String _selectedDriver = 'Platform Driver';
  TimeOfDay? _selectedTime;

  void _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  void _confirmAssignment() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delivery Assigned'),
        content: Text('Driver: $_selectedDriver\nTime: ${_selectedTime?.format(context) ?? 'Not set'}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Assign Delivery'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Choose Driver:', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: RadioListTile<String>(
                    title: const Text('Platform Driver'),
                    value: 'Platform Driver',
                    groupValue: _selectedDriver,
                    onChanged: (value) => setState(() => _selectedDriver = value!),
                  ),
                ),
                Expanded(
                  child: RadioListTile<String>(
                    title: const Text('My Driver'),
                    value: 'My Driver',
                    groupValue: _selectedDriver,
                    onChanged: (value) => setState(() => _selectedDriver = value!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Select Delivery Time:', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.access_time),
                    label: Text(_selectedTime == null ? 'Pick Time' : _selectedTime!.format(context)),
                    onPressed: _pickTime,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _selectedTime != null ? _confirmAssignment : null,
              style: AppButtonStyles.primaryButton,
              child: const Text('Confirm Assignment'),
            ),
          ],
        ),
      ),
    );
  }
}