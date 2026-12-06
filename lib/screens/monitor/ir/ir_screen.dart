import 'package:flutter/material.dart';

import '../../../models/ir_appliance.dart';
import '../../../services/ir_service.dart';
import 'ir_appliance_screen.dart';
import 'ir_remote_library_screen.dart';
import 'ir_identify_remote_screen.dart';

class IrScreen extends StatefulWidget {
  final bool isStudentResearcher;

  const IrScreen({
    super.key,
    required this.isStudentResearcher,
  });

  @override
  State<IrScreen> createState() => _IrScreenState();
}

class _IrScreenState extends State<IrScreen> {
  final IrService _service = IrService();

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Infrared'),
      ),

      body: Column(
        children: [
          _deviceStatus(),

          Expanded(
            child: StreamBuilder<List<IrAppliance>>(
              stream: _service.watchAppliances(),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Unable to load IR devices.\n'
                        '${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final appliances =
                    snapshot.data ?? <IrAppliance>[];

                if (appliances.isEmpty) {
                  return _emptyState();
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    24,
                  ),
                  itemCount: appliances.length,
                  itemBuilder: (context, index) {
                    return _applianceCard(
                      appliances[index],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),

      floatingActionButton:
          widget.isStudentResearcher
              ? FloatingActionButton.extended(
                  onPressed: _showAddRemoteOptions,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Remote'),
                )
              : null,
    );
  }

  // ============================================================
  // DEVICE STATUS
  // ============================================================

  Widget _deviceStatus() {
    return StreamBuilder<bool>(
      stream: _service.watchDeviceOnline(),
      builder: (context, snapshot) {
        final online = snapshot.data ?? false;

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context)
                .colorScheme
                .surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Icon(
                online
                    ? Icons.wifi_rounded
                    : Icons.wifi_off_rounded,
                color: online ? Colors.green : Colors.red,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CyberPulse ESP32',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      online
                          ? 'Online — IR ready'
                          : 'Offline — capture and replay unavailable',
                      style: TextStyle(
                        color: online ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                online ? Icons.check_circle : Icons.error_outline,
                color: online ? Colors.green : Colors.red,
              ),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // SAVED APPLIANCE CARD
  // ============================================================

  Widget _applianceCard(IrAppliance appliance) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 8,
        ),
        leading: CircleAvatar(
          backgroundColor: colors.primary.withValues(alpha: 0.12),
          child: Icon(
            _iconForType(appliance.type),
            color: colors.primary,
          ),
        ),
        title: Text(
          appliance.name,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          '${appliance.type} • '
          '${appliance.buttons.length} saved '
          '${appliance.buttons.length == 1 ? 'button' : 'buttons'}',
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => IrApplianceScreen(
                appliance: appliance,
                isStudentResearcher:
                    widget.isStudentResearcher,
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // APPLIANCE ICON
  // ============================================================

  IconData _iconForType(String type) {
    switch (type.toLowerCase()) {
      case 'tv':
        return Icons.tv_rounded;

      case 'ac':
      case 'air conditioner':
        return Icons.ac_unit_rounded;

      case 'projector':
        return Icons.video_camera_back_rounded;

      case 'fan':
        return Icons.toys_rounded;

      case 'dvd':
        return Icons.album_rounded;

      default:
        return Icons.settings_remote_rounded;
    }
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.settings_remote_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            const Text(
              'No remotes added yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Search the global IR database, identify '
              'your remote, or add an appliance manually.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            if (widget.isStudentResearcher)
              FilledButton.icon(
                onPressed: _showAddRemoteOptions,
                icon: const Icon(Icons.add),
                label: const Text('Add Remote'),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ADD REMOTE OPTIONS
  // ============================================================

  Future<void> _showAddRemoteOptions() async {
    if (!widget.isStudentResearcher) return;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Add Remote',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Choose how you want to add an infrared remote.',
                  style: TextStyle(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),

                _addRemoteOption(
                  context: sheetContext,
                  icon: Icons.storage_rounded,
                  title: 'Search Database',
                  description:
                      'Find a remote by category, brand and model.',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _openRemoteLibrary();
                  },
                ),

                const SizedBox(height: 10),

                _addRemoteOption(
                  context: sheetContext,
                  icon: Icons.document_scanner_rounded,
                  title: 'Identify My Remote',
                  description:
                      'Capture a button from your physical remote '
                      'and find matching database profiles.',
                 onTap: () {
                      Navigator.pop(sheetContext);
                      _openIdentifyRemote();
                    },
                ),

                const SizedBox(height: 10),

                _addRemoteOption(
                  context: sheetContext,
                  icon: Icons.add_circle_outline_rounded,
                  title: 'Add Manually',
                  description:
                      'Create an appliance and capture its '
                      'buttons one by one.',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showAddApplianceDialog();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // ADD REMOTE OPTION TILE
  // ============================================================

  Widget _addRemoteOption({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: colors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: colors.primary,
                  size: 25,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SEARCH GLOBAL DATABASE
  // ============================================================

  Future<void> _openRemoteLibrary() async {
    final imported = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => IrRemoteLibraryScreen(
          isStudentResearcher: widget.isStudentResearcher,
        ),
      ),
    );

    if (!mounted) return;

    if (imported == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Remote added to your saved appliances.',
          ),
        ),
      );
    }
  }

 // ============================================================
// IDENTIFY MY REMOTE
// ============================================================

Future<void> _openIdentifyRemote() async {
  final imported = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => IrIdentifyRemoteScreen(
        isStudentResearcher: widget.isStudentResearcher,
      ),
    ),
  );

  if (!mounted) return;

  if (imported == true) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Identified remote added to saved appliances.',
        ),
      ),
    );
  }
}

  // ============================================================
  // ADD MANUALLY
  // ============================================================

  Future<void> _showAddApplianceDialog() async {
    final nameController = TextEditingController();

    String selectedType = 'TV';

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add Appliance'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Appliance Name',
                      hintText: 'e.g. Samsung TV',
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: selectedType,
                    decoration: const InputDecoration(
                      labelText: 'Type',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'TV',
                        child: Text('TV'),
                      ),
                      DropdownMenuItem(
                        value: 'AC',
                        child: Text('Air Conditioner'),
                      ),
                      DropdownMenuItem(
                        value: 'Projector',
                        child: Text('Projector'),
                      ),
                      DropdownMenuItem(
                        value: 'Fan',
                        child: Text('Fan'),
                      ),
                      DropdownMenuItem(
                        value: 'DVD',
                        child: Text('DVD'),
                      ),
                      DropdownMenuItem(
                        value: 'Other',
                        child: Text('Other'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;

                      setDialogState(() {
                        selectedType = value;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final name = nameController.text.trim();

                    if (name.isEmpty) return;

                    Navigator.pop(
                      dialogContext,
                      {
                        'name': name,
                        'type': selectedType,
                      },
                    );
                  },
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();

    if (result == null) return;

    try {
      await _service.addAppliance(
        name: result['name']!,
        type: result['type']!,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Appliance created successfully.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to add appliance: $e'),
        ),
      );
    }
  }
}