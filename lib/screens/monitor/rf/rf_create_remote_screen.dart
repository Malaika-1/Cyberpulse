
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class RfCreateRemoteScreen extends StatefulWidget {
  final bool isStudentResearcher;

  const RfCreateRemoteScreen({
    super.key,
    required this.isStudentResearcher,
  });

  @override
  State<RfCreateRemoteScreen> createState() =>
      _RfCreateRemoteScreenState();
}

class _RfCreateRemoteScreenState
    extends State<RfCreateRemoteScreen> {
  final _brandController = TextEditingController();
  final _deviceController = TextEditingController();
  final _buttonController = TextEditingController();

  final List<Map<String, dynamic>> _buttons = [];

  bool _saving = false;

  // ============================================================
  // ADD BUTTON - AVAILABLE TO EVERYONE
  // ============================================================

  void _addButton() {
    if (_saving) return;

    final name = _buttonController.text.trim();

    if (name.isEmpty) {
      _showMessage('Enter a button name.');
      return;
    }

    final exists = _buttons.any(
      (button) =>
          button['name'].toString().toLowerCase() ==
          name.toLowerCase(),
    );

    if (exists) {
      _showMessage('This button already exists.');
      return;
    }

    setState(() {
      _buttons.add({
        'id': 'button_${DateTime.now().millisecondsSinceEpoch}',
        'name': name,
        'learned': false,
        'signal': null,
      });
    });

    _buttonController.clear();
  }

  // ============================================================
  // REMOVE BUTTON - AVAILABLE TO EVERYONE
  // ============================================================

  void _removeButton(int index) {
    if (_saving) return;

    if (index < 0 || index >= _buttons.length) return;

    setState(() {
      _buttons.removeAt(index);
    });
  }

  // ============================================================
  // SAVE REMOTE - AVAILABLE TO EVERYONE
  // ============================================================

  Future<void> _saveRemote() async {
    if (_saving) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('Please log in first.');
      return;
    }

    final brand = _brandController.text.trim();
    final deviceName = _deviceController.text.trim();

    if (brand.isEmpty || deviceName.isEmpty) {
      _showMessage('Enter brand and device name.');
      return;
    }

    if (_buttons.isEmpty) {
      _showMessage('Add at least one remote button.');
      return;
    }

    setState(() => _saving = true);

    try {
      final deviceId =
          'manual_rf_${DateTime.now().millisecondsSinceEpoch}';

      final remote = {
        'device_id': deviceId,
        'brand': brand,
        'model': deviceName,
        'device_name': deviceName,
        'category': 'subghz',
        'source_file': 'manual',
        'source_database': 'manual',
        'signal_count': 0,
        'signals': [],
        'buttons': _buttons,
        'created_at': ServerValue.timestamp,
        'updated_at': ServerValue.timestamp,
      };

      await FirebaseDatabase.instance
          .ref('rf_saved_remotes/${user.uid}/$deviceId')
          .set(remote);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('RF remote saved successfully.'),
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save remote: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _brandController.dispose();
    _deviceController.dispose();
    _buttonController.dispose();
    super.dispose();
  }

  // ============================================================
  // INPUT DECORATION
  // ============================================================

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    IconData? icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon != null ? Icon(icon) : null,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create RF Remote'),
      ),
      body: _buildCreateRemoteForm(colors),
    );
  }

  // ============================================================
  // CREATE REMOTE FORM
  // ============================================================

  Widget _buildCreateRemoteForm(ColorScheme colors) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Remote Information',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),

          const SizedBox(height: 8),

          Text(
            'Enter the details of your physical RF remote.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
          ),

          const SizedBox(height: 20),

          TextField(
            controller: _brandController,
            enabled: !_saving,
            textCapitalization: TextCapitalization.words,
            decoration: _inputDecoration(
              label: 'Brand',
              hint: 'e.g. Generic, Gree, Haier',
              icon: Icons.branding_watermark,
            ),
          ),

          const SizedBox(height: 14),

          TextField(
            controller: _deviceController,
            enabled: !_saving,
            textCapitalization: TextCapitalization.words,
            decoration: _inputDecoration(
              label: 'Device Name',
              hint: 'e.g. Ceiling Fan Remote',
              icon: Icons.devices,
            ),
          ),

          const SizedBox(height: 30),

          Text(
            'Remote Buttons',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),

          const SizedBox(height: 8),

          Text(
            'Add the buttons available on your physical remote.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _buttonController,
                  enabled: !_saving,
                  textCapitalization: TextCapitalization.words,
                  decoration: _inputDecoration(
                    label: 'Button Name',
                    hint: 'e.g. Power, Speed, Light',
                  ),
                  onSubmitted: (_) => _addButton(),
                ),
              ),

              const SizedBox(width: 10),

              IconButton.filled(
                onPressed: _saving ? null : _addButton,
                tooltip: 'Add button',
                icon: const Icon(Icons.add),
              ),
            ],
          ),

          const SizedBox(height: 18),

          if (_buttons.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.radio_button_unchecked,
                    size: 34,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No buttons added yet',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            )
          else
            ...List.generate(_buttons.length, (index) {
              final button = _buttons[index];

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: colors.primaryContainer,
                    child: Icon(
                      Icons.radio_button_checked,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  title: Text(
                    button['name'].toString(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text('Not learned'),
                  trailing: IconButton(
                    tooltip: 'Remove button',
                    onPressed: _saving
                        ? null
                        : () => _removeButton(index),
                    icon: Icon(
                      Icons.delete_outline,
                      color: colors.error,
                    ),
                  ),
                ),
              );
            }),

          const SizedBox(height: 28),

          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _saving ? null : _saveRemote,
              icon: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.save),
              label: Text(
                _saving ? 'Saving...' : 'Save RF Remote',
              ),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
