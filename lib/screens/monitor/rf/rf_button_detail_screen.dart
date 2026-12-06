
import 'package:flutter/material.dart';

import '../../../models/rf_saved_remote.dart';
import '../../../services/rf_learning_service.dart';

class RfButtonDetailScreen extends StatefulWidget {
  final String remoteId;
  final String remoteName;
  final RfSavedButton button;
  final bool isStudentResearcher;

  const RfButtonDetailScreen({
    super.key,
    required this.remoteId,
    required this.remoteName,
    required this.button,
    required this.isStudentResearcher,
  });

  @override
  State<RfButtonDetailScreen> createState() =>
      _RfButtonDetailScreenState();
}

class _RfButtonDetailScreenState
    extends State<RfButtonDetailScreen> {
  final RfLearningService _service = RfLearningService();

  late RfSavedButton _button;

  bool _processing = false;

  @override
  void initState() {
    super.initState();
    _button = widget.button;
  }

  // ============================================================
  // START LEARNING
  // BOTH ROLES CAN LEARN / RELEARN
  // ============================================================

  Future<void> _startLearning() async {
    if (_processing) return;

    final online = await _service.isDeviceOnline();

    if (!mounted) return;

    if (!online) {
      _showMessage(
        'CyberPulse is offline. Connect ESP32 first.',
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Learn RF Signal'),
          content: Text(
            'Prepare your physical remote.\n\n'
            'When ESP32 starts listening, press the '
            '"${_button.name}" button on your physical remote.\n\n'
            'Keep the remote near the RF receiver.',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              icon: const Icon(Icons.sensors),
              label: const Text('Start Learning'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final stillOnline = await _service.isDeviceOnline();

    if (!mounted) return;

    if (!stillOnline) {
      _showMessage(
        'CyberPulse went offline. Learning was not started.',
      );
      return;
    }

    setState(() => _processing = true);

    try {
      await _service.learnButton(
        remoteId: widget.remoteId,
        buttonId: _button.id,
      );

      final remote = await _service.getRemote(widget.remoteId);

      if (!mounted) return;

      if (remote != null) {
        for (final savedButton in remote.buttons) {
          if (savedButton.id == _button.id) {
            setState(() {
              _button = savedButton;
            });
            break;
          }
        }
      }

      _showMessage(
        'Signal learned and saved successfully!',
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Learning failed: ${_cleanError(e)}',
      );
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final isResearcher = widget.isStudentResearcher;

    return Scaffold(
      appBar: AppBar(
        title: Text(_button.name),
        actions: [
          // BOTH ROLES CAN RENAME OR DELETE BUTTONS
          PopupMenuButton<String>(
            enabled: !_processing,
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
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buttonHeader(),

          const SizedBox(height: 16),

          // BASIC LEARNING STATUS IS AVAILABLE TO BOTH ROLES
          _learningStatus(),

          const SizedBox(height: 20),

          // TECHNICAL SIGNAL DATA IS RESEARCHER ONLY
          if (isResearcher) ...[
            _technicalDetails(),
          ] else ...[
            _basicUserInformation(),
            const SizedBox(height: 18),
            _learningControls(),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buttonHeader() {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: colors.primaryContainer,
            child: Icon(
              Icons.settings_remote_rounded,
              size: 32,
              color: colors.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _button.name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.remoteName,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
          ),
          if (widget.isStudentResearcher) ...[
            const SizedBox(height: 5),
            Text(
              'Sub-GHz RF',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // BASIC USER INFORMATION
  // ============================================================

  Widget _basicUserInformation() {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                color: colors.primary,
              ),
              const SizedBox(width: 10),
              const Text(
                'Button Information',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'This button belongs to ${widget.remoteName}. '
            'You can learn or relearn its signal using CyberPulse.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.5,
                ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // LEARNING STATUS
  // ============================================================

  Widget _learningStatus() {
    final colors = Theme.of(context).colorScheme;
    final learned = _button.learned;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colors.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          if (_processing)
            const SizedBox(
              height: 28,
              width: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
              ),
            )
          else
            Icon(
              learned
                  ? Icons.check_circle_outline
                  : Icons.radio_button_unchecked,
              color: learned
                  ? colors.tertiary
                  : colors.onSurfaceVariant,
              size: 28,
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _processing
                      ? 'Listening for RF signal...'
                      : learned
                          ? 'Signal learned'
                          : 'Not learned yet',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _processing
                      ? 'Press the ${_button.name} button on your physical remote now.'
                      : learned
                          ? 'A signal is saved for this button.'
                          : 'Start learning to capture this button.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // COMMON USER LEARNING CONTROLS
  // NO TECHNICAL SIGNAL DATA SHOWN
  // ============================================================

  Widget _learningControls() {
    final colors = Theme.of(context).colorScheme;

    return StreamBuilder<bool>(
      stream: _service.watchDeviceOnline(),
      initialData: false,
      builder: (context, snapshot) {
        final online =
            snapshot.connectionState == ConnectionState.active &&
            snapshot.hasData &&
            snapshot.data == true &&
            !snapshot.hasError;

        final canLearn = online && !_processing;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle(
              'RF Learning',
              Icons.sensors_rounded,
            ),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: online
                      ? Colors.green.withOpacity(0.35)
                      : colors.error.withOpacity(0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    online
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_off_outlined,
                    color: online ? Colors.green : colors.error,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          online
                              ? 'CyberPulse Online'
                              : 'CyberPulse Offline',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: online ? Colors.green : colors.error,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          online
                              ? 'Your device is ready for RF learning.'
                              : 'Connect ESP32 to enable RF learning.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (snapshot.connectionState ==
                      ConnectionState.waiting)
                    const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    ),
                ],
              ),
            ),

            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: canLearn ? _startLearning : null,
                icon: _processing
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : Icon(
                        _button.learned
                            ? Icons.refresh
                            : Icons.sensors_rounded,
                      ),
                label: Text(
                  _processing
                      ? 'Listening...'
                      : !online
                          ? 'CyberPulse Offline'
                          : _button.learned
                              ? 'Learn Again'
                              : 'Learn Signal',
                ),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),

            if (!online) ...[
              const SizedBox(height: 8),
              Text(
                'Learning is disabled until the ESP32 heartbeat is received.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colors.error,
                  fontSize: 12,
                ),
              ),
            ],

            if (_processing) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              Text(
                'Waiting for ESP32 capture result...',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        );
      },
    );
  }

  // ============================================================
  // TECHNICAL DETAILS + LIVE DEVICE STATUS
  // RESEARCHER ONLY
  // ============================================================

  Widget _technicalDetails() {
    final button = _button;
    final colors = Theme.of(context).colorScheme;

    return StreamBuilder<bool>(
      stream: _service.watchDeviceOnline(),
      initialData: false,
      builder: (context, snapshot) {
        final online =
            snapshot.connectionState == ConnectionState.active &&
            snapshot.hasData &&
            snapshot.data == true &&
            !snapshot.hasError;

        final canLearn = online && !_processing;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle(
              'Signal Details',
              Icons.analytics_outlined,
            ),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: online
                      ? Colors.green.withOpacity(0.35)
                      : colors.error.withOpacity(0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    online
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_off_outlined,
                    color: online ? Colors.green : colors.error,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          online
                              ? 'CyberPulse Online'
                              : 'CyberPulse Offline',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: online ? Colors.green : colors.error,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          online
                              ? 'RF learning is available.'
                              : 'Connect ESP32 to enable RF learning.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (snapshot.connectionState ==
                      ConnectionState.waiting)
                    const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    ),
                ],
              ),
            ),

            _detailCard(
              'Capture Status',
              button.learned ? 'Learned' : 'Not learned',
            ),
            if (button.captureId > 0)
              _detailCard('Capture ID', button.captureId.toString()),
            if (button.captureType.isNotEmpty)
              _detailCard('Capture Type', button.captureType),
            if (button.captureQuality.isNotEmpty)
              _detailCard('Capture Quality', button.captureQuality),
            if (button.protocol.isNotEmpty)
              _detailCard('Protocol', button.protocol),
            if (button.decodedValueAvailable && button.value.isNotEmpty)
              _detailCard(
                'Decoded Value',
                button.value,
                monospace: true,
              ),
            if (button.frequency > 0)
              _detailCard(
                'Frequency',
                button.frequencyMhz > 0
                    ? '${button.frequencyMhz.toStringAsFixed(2)} MHz (${button.frequency} Hz)'
                    : '${button.frequency} Hz',
              ),
            if (button.preset.isNotEmpty)
              _detailCard('Preset', button.preset),
            if (button.modulation.isNotEmpty)
              _detailCard('Modulation', button.modulation),
            if (button.rxBandwidthKhz > 0)
              _detailCard(
                'RX Bandwidth',
                '${button.rxBandwidthKhz} kHz',
              ),
            if (button.bit > 0)
              _detailCard('Bits', button.bit.toString()),
            if (button.repeat > 0)
              _detailCard('Repeat', button.repeat.toString()),
            if (button.te > 0)
              _detailCard('TE', '${button.te} µs'),
            if (button.frameCount > 0)
              _detailCard(
                'Frames (Consensus / Total)',
                '${button.consensusFrames} / ${button.frameCount}',
              ),
            if (button.averageRssiDbm != 0.0 ||
                button.strongestRssiDbm != 0.0)
              _detailCard(
                'RSSI (Avg / Peak)',
                '${button.averageRssiDbm} dBm / ${button.strongestRssiDbm} dBm',
              ),
            if (button.captureDurationMs > 0)
              _detailCard(
                'Capture Duration',
                '${button.captureDurationMs} ms',
              ),
            if (button.learned)
              _detailCard(
                'Dropped Callbacks',
                button.droppedCallbacks.toString(),
              ),
            if (button.rawLength > 0)
              _detailCard(
                'RAW Length',
                button.rawLength.toString(),
              ),
            if (button.rawDataLength > 0)
              _detailCard(
                'RAW Data Length',
                button.rawDataLength.toString(),
              ),
            if (button.rawChunkCount > 0)
              _detailCard(
                'RAW Chunks',
                button.rawChunkCount.toString(),
              ),
            if (button.rawChunkSize > 0)
              _detailCard(
                'RAW Chunk Size',
                button.rawChunkSize.toString(),
              ),
            if (button.rawDataRef.isNotEmpty)
              _detailCard(
                'RAW Data Reference',
                button.rawDataRef,
                monospace: true,
              ),
            if (button.metadata.isNotEmpty)
              _detailCard(
                'Metadata',
                button.metadata.toString(),
                monospace: true,
              ),

            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: canLearn ? _startLearning : null,
                icon: _processing
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : Icon(
                        button.learned
                            ? Icons.refresh
                            : Icons.sensors_rounded,
                      ),
                label: Text(
                  _processing
                      ? 'Listening...'
                      : !online
                          ? 'CyberPulse Offline'
                          : button.learned
                              ? 'Learn Again'
                              : 'Learn Signal',
                ),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),

            if (!online) ...[
              const SizedBox(height: 8),
              Text(
                'Learning is disabled until the ESP32 heartbeat is received.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colors.error,
                  fontSize: 12,
                ),
              ),
            ],

            if (_processing) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              Text(
                'Waiting for ESP32 capture result...',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        );
      },
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _sectionTitle(String title, IconData icon) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(
            icon,
            color: colors.primary,
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // DETAIL CARD
  // ============================================================

  Widget _detailCard(
    String label,
    String value, {
    bool monospace = false,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: colors.onSurfaceVariant,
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
                fontFamily: monospace ? 'monospace' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // RENAME BUTTON
  // BOTH ROLES CAN RENAME
  // ============================================================

  Future<void> _rename() async {
    if (_processing) return;

    final controller = TextEditingController(
      text: _button.name,
    );

    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Rename RF Button'),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Button name',
              hintText: 'e.g. Power, Speed, Light',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (value) {
              if (value.trim().isNotEmpty) {
                Navigator.pop(dialogContext, value.trim());
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final value = controller.text.trim();

                if (value.isNotEmpty) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    Future.delayed(const Duration(milliseconds: 300), controller.dispose);

    if (name == null || name.trim().isEmpty || !mounted) return;

    setState(() => _processing = true);

    try {
      await _service.renameButton(
  remoteId: widget.remoteId,
  buttonId: _button.id,
  newName: name.trim(),
);

      final remote = await _service.getRemote(widget.remoteId);

      if (!mounted) return;

      if (remote != null) {
        for (final savedButton in remote.buttons) {
          if (savedButton.id == _button.id) {
            setState(() {
              _button = savedButton;
            });
            break;
          }
        }
      }

      _showMessage('Button renamed successfully.');
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      _showMessage('Rename failed: $e');
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  // ============================================================
  // DELETE BUTTON
  // BOTH ROLES CAN DELETE
  // ============================================================

  Future<void> _delete() async {
    if (_processing) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete RF Button?'),
          content: Text(
            'Delete "${_button.name}" from this remote?',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    setState(() => _processing = true);

    try {
      await _service.deleteButton(
        remoteId: widget.remoteId,
        buttonId: _button.id,
      );

      if (!mounted) return;

      _showMessage('Button deleted successfully.');
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      _showMessage('Delete failed: $e');
    } finally {
      if (mounted) {
        setState(() => _processing = false);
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
}
