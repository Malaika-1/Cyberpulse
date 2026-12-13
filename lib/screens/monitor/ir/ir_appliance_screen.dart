import 'package:flutter/material.dart';

import '../../../models/ir_appliance.dart';
import '../../../services/ir_service.dart';
import 'ir_button_detail_screen.dart';
// Add import at top of ir_appliance_screen.dart:
import '../../../services/device_pairing_guard.dart'; // adjust path if placed elsewhere

class IrApplianceScreen extends StatefulWidget {
  final IrAppliance appliance;
  final bool isStudentResearcher;

  const IrApplianceScreen({
    super.key,
    required this.appliance,
    required this.isStudentResearcher,
  });

  @override
  State<IrApplianceScreen> createState() => _IrApplianceScreenState();
}

class _IrApplianceScreenState extends State<IrApplianceScreen> {
  final IrService _service = IrService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.appliance.name),
        actions: [
          if (widget.isStudentResearcher)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'rename') {
                  _renameAppliance();
                } else if (value == 'delete') {
                  _deleteAppliance();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'rename',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined),
                      SizedBox(width: 10),
                      Text('Rename'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline),
                      SizedBox(width: 10),
                      Text('Delete'),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          _header(),
          Expanded(
            child: StreamBuilder<List<IrButton>>(
              stream: _service.watchButtons(
                widget.appliance.id,
              ),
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
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 48,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Unable to load IR buttons.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            snapshot.error.toString(),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final buttons = snapshot.data ?? [];

                if (buttons.isEmpty) {
                  return _emptyButtons();
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    100,
                  ),
                  itemCount: buttons.length,
                  itemBuilder: (context, index) {
                    return _buttonCard(
                      buttons[index],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: widget.isStudentResearcher
          ? StreamBuilder<bool>(
              stream: _service.watchDeviceOnline(),
              builder: (context, snapshot) {
                final online = snapshot.data ?? false;

                return FloatingActionButton.extended(
                  onPressed: online ? _captureButton : null,
                  icon: const Icon(
                    Icons.add_rounded,
                  ),
                  label: const Text(
                    'Capture Button',
                  ),
                );
              },
            )
          : null,
    );
  }

  // ===========================================================================
  // APPLIANCE HEADER
  // ===========================================================================

  Widget _header() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
        16,
        8,
        16,
        12,
      ),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            Icons.settings_remote_rounded,
            size: 32,
            color: Theme.of(context)
                .colorScheme
                .primary,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  widget.appliance.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  widget.appliance.type,
                  style: TextStyle(
                    color: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.color
                        ?.withOpacity(0.65),
                  ),
                ),
              ],
            ),
          ),
          StreamBuilder<bool>(
            stream: _service.watchDeviceOnline(),
            builder: (context, snapshot) {
              final online = snapshot.data ?? false;

              return Tooltip(
                message: online
                    ? 'CyberPulse online'
                    : 'CyberPulse offline',
                child: Icon(
                  online
                      ? Icons.circle
                      : Icons.circle_outlined,
                  size: 12,
                  color: online
                      ? Colors.green
                      : Colors.red,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // BUTTON CARD
  // ===========================================================================

  Widget _buttonCard(IrButton button) {
    return StreamBuilder<bool>(
      stream: _service.watchDeviceOnline(),
      builder: (context, snapshot) {
        final online = snapshot.data ?? false;

        return Card(
          margin: const EdgeInsets.only(
            bottom: 10,
          ),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 5,
            ),
            leading: CircleAvatar(
              child: const Icon(
                Icons.touch_app_rounded,
              ),
            ),
            title: Text(
              button.name,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              widget.isStudentResearcher
                  ? (button.captureType.isNotEmpty
                      ? button.captureType
                      : 'IR button')
                  : 'IR button',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.isStudentResearcher)
                  IconButton(
                    tooltip: button.captureType == 'database_parsed'
                      ? 'Parsed signal — firmware adapter required'
                      : online
                          ? 'Replay'
                          : 'CyberPulse offline',

                  onPressed: online ? () => _replayButton(button) : null,
                    icon: const Icon(
                      Icons.play_arrow_rounded,
                    ),
                  ),
                const Icon(
                  Icons.chevron_right_rounded,
                ),
              ],
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      IrButtonDetailScreen(
                    appliance: widget.appliance,
                    button: button,
                    isStudentResearcher:
                        widget.isStudentResearcher,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  // ===========================================================================
  // EMPTY BUTTONS
  // ===========================================================================

  Widget _emptyButtons() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Icon(
              Icons.touch_app_outlined,
              size: 60,
              color: Theme.of(context)
                  .colorScheme
                  .primary,
            ),
            const SizedBox(height: 16),
            const Text(
              'No buttons saved',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (widget.isStudentResearcher) ...[
              const SizedBox(height: 8),
              const Text(
                'Capture your first remote button.',
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // CAPTURE BUTTON
  // ===========================================================================

 
    Future<void> _captureButton() async {
  final pairedDeviceId = await DevicePairingGuard.ensurePaired(
    context,
    actionLabel: 'capture IR buttons',
  );
  if (pairedDeviceId == null) return;

  final online = await _service.isDeviceOnline();
  if (!online) {
    if (mounted) {
      _showMessage('CyberPulse is offline.');
    }
    return;
  }
    final controller = TextEditingController();

    final buttonName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Capture IR Button',
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization:
                TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Button Name',
              hintText: 'e.g. Power',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (value) {
              final name = value.trim();

              if (name.isEmpty) return;

              Navigator.pop(
                dialogContext,
                name,
              );
            },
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
                final name = controller.text.trim();

                if (name.isEmpty) return;

                Navigator.pop(
                  dialogContext,
                  name,
                );
              },
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );

   if (buttonName == null ||
        buttonName.trim().isEmpty) {
      Future.delayed(const Duration(milliseconds: 300), controller.dispose);
      return;
    }
    Future.delayed(const Duration(milliseconds: 300), controller.dispose);

    final cleanButtonName = buttonName.trim();

    // Firebase child key.
    //
    // This ID is later returned by IrService.watchButtons()
    // as IrButton.id. The ESP32 uses this same ID when saving
    // the capture:
   
    final buttonId =
        '${cleanButtonName.toLowerCase().replaceAll(RegExp(r'\s+'), '_')}_${DateTime.now().millisecondsSinceEpoch}';

    if (!mounted) return;

    BuildContext? captureDialogContext;

    final captureFuture = _service.captureButton(
      applianceId: widget.appliance.id,
      applianceName: widget.appliance.name,
      buttonId: buttonId,
      buttonName: cleanButtonName,
    );

    // Show capture dialog immediately.
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        captureDialogContext = dialogContext;

        return PopScope(
          canPop: false,
          child: const AlertDialog(
            title: Text(
              'Listening for IR',
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: 8),
                CircularProgressIndicator(),
                SizedBox(height: 20),
                Text(
                  'Point the remote toward CyberPulse '
                  'and press the button.',
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 8),
                Text(
                  'Waiting for signal...',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    );

    Map<String, dynamic> result;

    try {
      result = await captureFuture;
    } catch (e) {
      result = {
        'success': false,
        'message': 'IR capture failed: $e',
      };
    }

    if (!mounted) return;

    // Close the capture dialog.
    if (captureDialogContext != null &&
        captureDialogContext!.mounted) {
      Navigator.of(
        captureDialogContext!,
      ).pop();
    }

    final success = result['success'] == true;

    _showMessage(
      success
          ? '$cleanButtonName captured successfully.'
          : result['message']?.toString() ??
              'IR capture failed.',
    );
  }

  // ===========================================================================
  // REPLAY BUTTON
  // ===========================================================================

  Future<void> _replayButton(
  IrButton button,
) async {
  final pairedDeviceId = await DevicePairingGuard.ensurePaired(
    context,
    actionLabel: 'replay IR buttons',
  );
  if (pairedDeviceId == null) return;

  final online = await _service.isDeviceOnline();
  if (!online) {
    if (mounted) {
      _showMessage('CyberPulse is offline.');
    }
    return;
  }

    try {
      final result =
          await _service.replayButton(
        applianceId: widget.appliance.id,
        applianceName: widget.appliance.name,

        // IMPORTANT:
        // button.id must be the Firebase child key.
        buttonId: button.id,

        // Human-readable name.
        buttonName: button.name,

        // Stored capture identifier.
        captureId: button.captureId,
      );

      if (!mounted) return;

      _showMessage(
        result['success'] == true
            ? '${button.name} replay command sent successfully.'
            : result['message']?.toString() ??
                'IR replay failed.',
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'IR replay failed: $e',
      );
    }
  }

  // ===========================================================================
  // RENAME APPLIANCE
  // ===========================================================================

  Future<void> _renameAppliance() async {
    final controller = TextEditingController(
      text: widget.appliance.name,
    );

    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Rename Appliance',
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization:
                TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Appliance name',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (value) {
              final clean = value.trim();

              if (clean.isNotEmpty) {
                Navigator.pop(
                  dialogContext,
                  clean,
                );
              }
            },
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
                final value =
                    controller.text.trim();

                if (value.isNotEmpty) {
                  Navigator.pop(
                    dialogContext,
                    value,
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    Future.delayed(const Duration(milliseconds: 300), controller.dispose);

    if (name == null ||
        name.trim().isEmpty) {
      return;
    }

    try {
      await _service.renameAppliance(
        applianceId: widget.appliance.id,
        name: name.trim(),
      );

      if (!mounted) return;

      _showMessage(
        'Appliance renamed successfully.',
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Rename failed: $e',
      );
    }
  }

  // ===========================================================================
  // DELETE APPLIANCE
  // ===========================================================================

  Future<void> _deleteAppliance() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Delete Appliance?',
          ),
          content: Text(
            'Delete "${widget.appliance.name}" '
            'and all its saved IR buttons?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await _service.deleteAppliance(
        widget.appliance.id,
      );

      if (!mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(context)
        .showSnackBar(
          const SnackBar(
            content: Text(
              'Appliance deleted successfully.',
            ),
          ),
        );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Delete failed: $e',
      );
    }
  }

  // ===========================================================================
  // MESSAGE
  // ===========================================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
        ),
      );
  }
}