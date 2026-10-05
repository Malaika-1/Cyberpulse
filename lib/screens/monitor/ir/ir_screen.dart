import 'package:flutter/material.dart';

import '../../../models/ir_appliance.dart';
import '../../../services/ir_service.dart';
import 'ir_appliance_screen.dart';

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
                    final appliance =
                        appliances[index];

                    return _applianceCard(
                      appliance,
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
                  onPressed:
                      _showAddApplianceDialog,
                  icon: const Icon(Icons.add),
                  label:
                      const Text('Add Appliance'),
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
        final online =
            snapshot.data ?? false;

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),

          decoration: BoxDecoration(
            color: Theme.of(context)
                .colorScheme
                .surfaceContainerHighest,

            borderRadius:
                BorderRadius.circular(16),
          ),

          child: Row(
            children: [
              Icon(
                online
                    ? Icons.wifi_rounded
                    : Icons.wifi_off_rounded,

                color: online
                    ? Colors.green
                    : Colors.red,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    const Text(
                      'CyberPulse ESP32',
                      style: TextStyle(
                        fontWeight:
                            FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      online
                          ? 'Online — IR ready'
                          : 'Offline — capture and replay unavailable',

                      style: TextStyle(
                        color: online
                            ? Colors.green
                            : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // APPLIANCE CARD
  // ============================================================

  Widget _applianceCard(
    IrAppliance appliance,
  ) {
    final colors =
        Theme.of(context).colorScheme;

    return Card(
      margin:
          const EdgeInsets.only(bottom: 12),

      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 8,
        ),

        leading: CircleAvatar(
          backgroundColor:
              colors.primary.withValues(
            alpha: 0.12,
          ),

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

        trailing: const Icon(
          Icons.chevron_right_rounded,
        ),

        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  IrApplianceScreen(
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
  // ICON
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
          mainAxisAlignment:
              MainAxisAlignment.center,

          children: [
            Icon(
              Icons.settings_remote_outlined,
              size: 64,
              color: Theme.of(context)
                  .colorScheme
                  .primary,
            ),

            const SizedBox(height: 16),

            const Text(
              'No appliances yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Add an appliance to organize '
              'its infrared buttons.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ADD APPLIANCE
  // ============================================================

  Future<void> _showAddApplianceDialog() async {
    final nameController =
        TextEditingController();

    String selectedType = 'TV';

    final result =
        await showDialog<Map<String, String>>(
      context: context,

      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (
            context,
            setDialogState,
          ) {
            return AlertDialog(
              title:
                  const Text('Add Appliance'),

              content: Column(
                mainAxisSize:
                    MainAxisSize.min,

                children: [
                  TextField(
                    controller:
                        nameController,

                    decoration:
                        const InputDecoration(
                      labelText:
                          'Appliance Name',
                      hintText:
                          'e.g. Samsung TV',
                    ),
                  ),

                  const SizedBox(height: 16),

                  DropdownButtonFormField<String>(
                    initialValue:
                        selectedType,

                    decoration:
                        const InputDecoration(
                      labelText: 'Type',
                    ),

                    items: const [
                      DropdownMenuItem(
                        value: 'TV',
                        child: Text('TV'),
                      ),
                      DropdownMenuItem(
                        value: 'AC',
                        child: Text(
                          'Air Conditioner',
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'Projector',
                        child: Text(
                          'Projector',
                        ),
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
                      if (value == null) {
                        return;
                      }

                      setDialogState(() {
                        selectedType =
                            value;
                      });
                    },
                  ),
                ],
              ),

              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(
                    dialogContext,
                  ),
                  child:
                      const Text('Cancel'),
                ),

                FilledButton(
                  onPressed: () {
                    final name =
                        nameController.text
                            .trim();

                    if (name.isEmpty) {
                      return;
                    }

                    Navigator.pop(
                      dialogContext,
                      {
                        'name': name,
                        'type': selectedType,
                      },
                    );
                  },

                  child:
                      const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();

    if (result == null) {
      return;
    }

    await _service.addAppliance(
      name: result['name']!,
      type: result['type']!,
    );
  }
}