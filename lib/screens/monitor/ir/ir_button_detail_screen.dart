import 'package:flutter/material.dart';

import '../../../models/ir_appliance.dart';
import '../../../services/ir_service.dart';

class IrButtonDetailScreen extends StatefulWidget {
  final IrAppliance appliance;
  final IrButton button;
  final bool isStudentResearcher;

  const IrButtonDetailScreen({
    super.key,
    required this.appliance,
    required this.button,
    required this.isStudentResearcher,
  });

  @override
  State<IrButtonDetailScreen> createState() =>
      _IrButtonDetailScreenState();
}

class _IrButtonDetailScreenState
    extends State<IrButtonDetailScreen> {
  final IrService _service = IrService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.button.name),
        actions: [
          if (widget.isStudentResearcher)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'rename') {
                  _rename();
                } else if (value == 'delete') {
                  _delete();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'rename',
                  child: Row(
                    children: [
                      Icon(Icons.edit),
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

      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buttonHeader(),

          const SizedBox(height: 16),

          // Technical information is only visible
          // to Student/Researcher users.
          if (widget.isStudentResearcher)
            _technicalDetails(),

          if (widget.isStudentResearcher)
            const SizedBox(height: 20),

          // Common User information.
          if (!widget.isStudentResearcher)
            _restrictedMessage(),
        ],
      ),
    );
  }

  // ===========================================================================
  // HEADER
  // ===========================================================================

  Widget _buttonHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 30,
            child: const Icon(
              Icons.settings_remote_rounded,
              size: 30,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            widget.button.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            widget.appliance.name,
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 3),

          Text(
            widget.appliance.type,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // TECHNICAL DETAILS
  // ===========================================================================

  Widget _technicalDetails() {
    final button = widget.button;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Signal Details',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 10),

        _detailCard(
          'Capture Type',
          button.captureType.isEmpty
              ? 'Unknown'
              : button.captureType,
        ),

        if (button.protocol.isNotEmpty)
          _detailCard(
            'Protocol',
            button.protocol,
          ),

        if (button.protocolId.isNotEmpty)
          _detailCard(
            'Protocol ID',
            button.protocolId,
          ),

        if (button.bits > 0)
          _detailCard(
            'Bits',
            button.bits.toString(),
          ),

        if (button.value.isNotEmpty)
          _detailCard(
            'Value',
            button.value,
            monospace: true,
          ),

        if (button.frequency > 0)
          _detailCard(
            'Frequency',
            '${button.frequency} Hz',
          ),

        if (button.stateLength > 0)
          _detailCard(
            'State Length',
            button.stateLength.toString(),
          ),

        if (button.rawLength > 0)
          _detailCard(
            'Raw Length',
            button.rawLength.toString(),
          ),
          if (button.raw.isNotEmpty)
            _detailCard(
              'Raw Timings',
              button.raw,
              monospace: true,
            ),

        _detailCard(
          'Capture ID',
          button.captureId,
          monospace: true,
        ),

        if (button.deviceId.isNotEmpty)
          _detailCard(
            'Device',
            button.deviceId,
          ),

        if (button.capturedAt > 0)
          _detailCard(
            'Captured At',
            _formatTimestamp(
              button.capturedAt,
            ),
          ),
      ],
    );
  }

  // ===========================================================================
  // DETAIL CARD
  // ===========================================================================

  Widget _detailCard(
    String label,
    String value, {
    bool monospace = false,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context)
                    .colorScheme
                    .onSurfaceVariant,
              ),
            ),
          ),

          const SizedBox(width: 12),

          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontFamily:
                    monospace ? 'monospace' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // COMMON USER MESSAGE
  // ===========================================================================

  Widget _restrictedMessage() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_outline),

          SizedBox(width: 12),

          Expanded(
            child: Text(
              'Technical signal information and '
              'hardware control are available to '
              'Student/Researcher users.',
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // RENAME
  // ===========================================================================

  Future<void> _rename() async {
    final controller = TextEditingController(
      text: widget.button.name,
    );

    final name = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Rename Button'),

          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization:
                TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Button name',
              hintText:
                  'e.g. Power, Volume Up, HDMI',
              border: OutlineInputBorder(),
            ),
          ),

          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(context),
              child: const Text('Cancel'),
            ),

            FilledButton(
              onPressed: () {
                final value =
                    controller.text.trim();

                if (value.isNotEmpty) {
                  Navigator.pop(
                    context,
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
      await _service.renameButton(
        applianceId:
            widget.appliance.id,
        buttonId:
            widget.button.id,
        name: name.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content:
              Text('Button renamed successfully.'),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content:
              Text('Rename failed: $e'),
        ),
      );
    }
  }

  // ===========================================================================
  // DELETE
  // ===========================================================================

  Future<void> _delete() async {
    final confirm =
        await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title:
              const Text('Delete IR Button?'),

          content: Text(
            'Delete "${widget.button.name}"?\n\n'
            'This will remove the saved IR capture '
            'from this appliance.',
          ),

          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(
                context,
                false,
              ),
              child:
                  const Text('Cancel'),
            ),

            FilledButton(
              onPressed: () =>
                  Navigator.pop(
                context,
                true,
              ),
              child:
                  const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true) {
      return;
    }

    try {
      await _service.deleteButton(
        applianceId:
            widget.appliance.id,
        buttonId:
            widget.button.id,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content:
              Text('Button deleted successfully.'),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content:
              Text('Delete failed: $e'),
        ),
      );
    }
  }

  // ===========================================================================
  // TIMESTAMP
  // ===========================================================================
String _formatTimestamp(int timestamp) {
  if (timestamp <= 0) return 'Unknown';
  if (timestamp < 100000) {
    return 'Uptime ${timestamp}s (no NTP clock)';
  }
  final ms = timestamp < 1000000000000 ? timestamp * 1000 : timestamp;
  final date = DateTime.fromMillisecondsSinceEpoch(ms).toLocal();

  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year} '
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';
}
}