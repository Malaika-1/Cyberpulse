import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/rf_saved_remote.dart';
import '../../services/rf_learning_service.dart';
import '../../services/device_user_service.dart';
import '../../services/device_pairing_guard.dart';

class RfControlScreen extends StatefulWidget {
  final bool isStudentResearcher;

  const RfControlScreen({
    super.key,
    required this.isStudentResearcher,
  });

  @override
  State<RfControlScreen> createState() => _RfControlScreenState();
}

class _RfControlScreenState extends State<RfControlScreen> {
  static const String _deviceId = 'esp32_CP_DEVICE';
  static const int _commandTimeoutMs = 15000;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  final RfLearningService _rfService = RfLearningService(deviceId: _deviceId);
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  DatabaseReference? get _transmitCommandRef {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;

    return _database.ref(
      'users/$uid/rf/$_deviceId/commands/transmit',
    );
  }

  DatabaseReference? get _transmitResultsRef {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;

    return _database.ref(
      'users/$uid/rf/$_deviceId/transmitResults',
    );
  }

  DatabaseReference? get _pairedDeviceRef {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;

    return _database.ref(
      'users/$uid/device',
    );
  }

  StreamSubscription<DatabaseEvent>? _pairingSubscription;
  bool _isDevicePaired = false;
  bool _isCheckingPairing = true;

  bool _isTransmitting = false;
  String? _activeRequestId;
  String _commandStatus = '';
  bool? _commandSuccess;

  @override
  void initState() {
    super.initState();
    _listenForPairing();
  }

  @override
  void dispose() {
    _pairingSubscription?.cancel();
    super.dispose();
  }

  void _listenForPairing() {
    final ref = _pairedDeviceRef;
    if (ref == null) {
      _isCheckingPairing = false;
      _isDevicePaired = false;
      return;
    }

    _pairingSubscription = ref.onValue.listen(
      (event) {
        if (!mounted) return;
        final raw = event.snapshot.value;
        String? pairedId;

        if (raw is Map) {
          pairedId = raw['deviceId']?.toString().trim();
        } else if (raw is String) {
          pairedId = raw.trim();
        }

        setState(() {
          _isCheckingPairing = false;
          _isDevicePaired = pairedId != null && pairedId.isNotEmpty;
        });
      },
      onError: (_) {
        if (!mounted) return;
        setState(() {
          _isCheckingPairing = false;
          _isDevicePaired = false;
        });
      },
    );
  }

  // ============================================================
  // TRANSMIT SAVED BUTTON
  // ============================================================

  Future<void> _transmitButton(
    RfSavedRemote remote,
    RfSavedButton button,
  ) async {
    final pairedDeviceId = await DevicePairingGuard.ensurePaired(
      context,
      actionLabel: 'transmit RF signals',
    );
    if (pairedDeviceId == null) return;

    if (_isTransmitting) return;

    if (!button.learned) {
      _showMessage('Learn this button before transmitting.');
      return;
    }

    // First online check.
    final online = await _rfService.watchDeviceOnline().first;

    if (!online) {
      _showMessage(
        'CyberPulse is offline. Connect ESP32 before replaying.',
      );
      return;
    }

    if (!mounted) return;

    final requestId = _database.ref().push().key;

    if (requestId == null) {
      _showMessage('Could not generate request ID.');
      return;
    }

    final commandRef = _transmitCommandRef;
    final resultsRef = _transmitResultsRef;

    if (commandRef == null || resultsRef == null) {
      _showMessage('User is not authenticated.');
      return;
    }

    setState(() {
      _isTransmitting = true;
      _activeRequestId = requestId;
      _commandStatus = 'Sending RF command...';
      _commandSuccess = null;
    });

    final completer = Completer<Map<String, dynamic>>();

    // Listen before writing the command.
    final subscription = resultsRef.onValue.listen(
      (event) {
        if (completer.isCompleted) return;

        final value = event.snapshot.value;

        if (value is! Map) return;

        final result = Map<String, dynamic>.from(value);

        final receivedRequestId =
            (result['request_id'] ?? '').toString();

        if (receivedRequestId != requestId) return;

        final status =
            (result['status'] ?? '').toString().toLowerCase();

        if (status == 'success') {
          completer.complete(result);
        } else if (status == 'failed' || status == 'error') {
          completer.completeError(
            Exception(
              result['message'] ??
                  result['error'] ??
                  'RF transmission failed.',
            ),
          );
        }
      },
      onError: (error) {
        if (!completer.isCompleted) {
          completer.completeError(
            Exception('Result listener error: $error'),
          );
        }
      },
    );

    try {
      // Second online check immediately before writing.
      final stillOnline = await _rfService.watchDeviceOnline().first;

      if (!stillOnline) {
        throw Exception(
          'CyberPulse went offline. Transmission was not started.',
        );
      }

      // Build command from the saved button data (aligned with new ESP32 JSON).
      final command = <String, dynamic>{
        'requested': true,
        'request_id': requestId,
        'action': 'transmit',

        'remote_id': remote.id,
        'remote_name': remote.name,
        'brand': remote.brand,
        'category': remote.category,

        'button_id': button.id,
        'button_name': button.name,

        'capture_id': button.captureId,
        'capture_type': button.captureType,
        'capture_quality': button.captureQuality,
        'protocol': button.protocol,
        'frequency': button.frequency,
        'frequency_hz': button.frequency,
        'frequency_mhz': button.frequencyMhz > 0
            ? button.frequencyMhz
            : (button.frequency / 1000000.0),
        'preset': button.preset,
        'modulation': button.modulation,
        'rx_bandwidth_khz': button.rxBandwidthKhz,

        'decoded_value_available': button.decodedValueAvailable,
        'bit': button.bit,
        'value': button.value,
        'repeat': button.repeat > 0 ? button.repeat : 5,
        'te': button.te,

        'raw_length': button.rawLength,
        'raw_data_length': button.rawDataLength,
        'raw_chunk_count': button.rawChunkCount,
        'raw_chunk_size': button.rawChunkSize,
        'raw_data_ref': button.rawDataRef,

        'metadata': button.metadata,

        'created_at': ServerValue.timestamp,
        'source': 'Flutter',
        'module': 'RF',
      };

      await DeviceUserService.setActiveUser();

      await commandRef.set(command);

      if (mounted) {
        setState(() {
          _commandStatus = 'Waiting for ESP32 response...';
        });
      }

      final result = await completer.future.timeout(
        const Duration(milliseconds: _commandTimeoutMs),
        onTimeout: () {
          throw TimeoutException(
            'No response received from ESP32.',
          );
        },
      );

      if (!mounted) return;

      final message =
          (result['message'] ?? 'RF signal transmitted successfully.')
              .toString();

      setState(() {
        _commandStatus = message;
        _commandSuccess = true;
      });

      _showMessage(message);
    } on TimeoutException {
      if (!mounted) return;

      setState(() {
        _commandStatus =
            'No response from ESP32. Transmission status unknown.';
        _commandSuccess = false;
      });

      _showMessage(
        'Request timed out. Check ESP32 before trying again.',
      );
    } catch (e) {
      if (!mounted) return;

      final message = e.toString().replaceFirst('Exception: ', '');

      setState(() {
        _commandStatus = message;
        _commandSuccess = false;
      });

      _showMessage(message);
    } finally {
      await subscription.cancel();

      await _clearTransmitCommand(requestId);

      if (mounted) {
        setState(() {
          _isTransmitting = false;
          _activeRequestId = null;
        });
      }
    }
  }

  // ============================================================
  // CLEAR COMMAND SAFELY
  // ============================================================

  Future<void> _clearTransmitCommand(String requestId) async {
    try {
      final commandRef = _transmitCommandRef;
      if (commandRef == null) return;

      final snapshot = await commandRef.get();

      if (!snapshot.exists || snapshot.value is! Map) return;

      final command = Map<dynamic, dynamic>.from(
        snapshot.value as Map,
      );

      final currentRequestId =
          (command['request_id'] ?? '').toString();

      if (currentRequestId == requestId) {
        await commandRef.remove();
      }
    } catch (_) {
      // Ignore cleanup errors.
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
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // ============================================================
  // FREQUENCY FORMAT
  // ============================================================

  String _formatFrequency(RfSavedButton button) {
    if (button.frequencyMhz > 0) {
      return '${button.frequencyMhz.toStringAsFixed(2)} MHz';
    }

    if (button.frequency <= 0) return 'Unknown frequency';

    if (button.frequency >= 1000000) {
      return '${(button.frequency / 1000000).toStringAsFixed(2)} MHz';
    }

    return '${(button.frequency / 1000).toStringAsFixed(2)} kHz';
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        title: Text(
          'RF Control',
          style: TextStyle(
            color: colors.onSurface,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: StreamBuilder<bool>(
        stream: _rfService.watchDeviceOnline(),
        initialData: false,
        builder: (context, deviceSnapshot) {
          final isOnline = deviceSnapshot.data ?? false;

          return StreamBuilder<List<RfSavedRemote>>(
            stream: _rfService.watchRemotes(),
            builder: (context, remoteSnapshot) {
              if (remoteSnapshot.hasError) {
                return _errorState(
                  'Unable to load saved RF remotes.',
                );
              }

              if (remoteSnapshot.connectionState ==
                      ConnectionState.waiting &&
                  !remoteSnapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final remotes = remoteSnapshot.data ?? [];

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  18,
                  10,
                  18,
                  30,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isStudentResearcher
                          ? 'Control and replay saved Sub-GHz signals'
                          : 'Manage your saved RF remotes',
                      style: TextStyle(
                        color: colors.onSurface.withValues(alpha: .62),
                        fontSize: 11,
                      ),
                    ),

                    const SizedBox(height: 20),

                    _deviceStatusCard(isOnline),

                    const SizedBox(height: 24),

                    _sectionTitle(
                      'SAVED RF REMOTES',
                      '${remotes.length} devices',
                    ),

                    const SizedBox(height: 12),

                    if (remotes.isEmpty)
                      _emptyState()
                    else
                      ...remotes.map(
                        (remote) => _remoteCard(
                          remote,
                          isOnline,
                        ),
                      ),

                    const SizedBox(height: 20),

                    _commandStatusCard(),

                    const SizedBox(height: 15),

                    _safetyNotice(),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  // ============================================================
  // DEVICE STATUS CARD
  // ============================================================

  Widget _deviceStatusCard(bool isOnline) {
    final colors = Theme.of(context).colorScheme;

    final statusColor = (!_isDevicePaired && !_isCheckingPairing)
        ? colors.error
        : isOnline
            ? Colors.green
            : colors.error;

    final statusLabel = _isCheckingPairing
        ? 'CHECKING'
        : !_isDevicePaired
            ? 'UNPAIRED'
            : isOnline
                ? 'ONLINE'
                : 'OFFLINE';

    final subtitleText = _isCheckingPairing
        ? 'Checking pairing and device connection...'
        : !_isDevicePaired
            ? 'Device not paired · Pair CyberPulse to transmit'
            : isOnline
                ? 'Device connected and ready'
                : 'Device offline · Replay unavailable';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: statusColor.withValues(alpha: .25),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              Icons.cell_tower_rounded,
              color: statusColor,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CyberPulse ESP32',
                  style: TextStyle(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitleText,
                  style: TextStyle(
                    color: colors.onSurface.withValues(alpha: .60),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _sectionTitle(String title, String trailing) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        Text(
          title,
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: .7,
          ),
        ),
        const Spacer(),
        Text(
          trailing,
          style: TextStyle(
            color: colors.onSurface.withValues(alpha: .50),
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // REMOTE CARD
  // ============================================================

  Widget _remoteCard(
    RfSavedRemote remote,
    bool isOnline,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final learnedCount =
        remote.buttons.where((button) => button.learned).length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: colors.onSurface.withValues(
            alpha: theme.brightness == Brightness.dark ? .06 : .10,
          ),
        ),
      ),
      child: Theme(
        data: theme.copyWith(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 5,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            14,
            0,
            14,
            14,
          ),
          leading: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.settings_remote_rounded,
              color: colors.primary,
            ),
          ),
          title: Text(
            remote.name.isEmpty ? 'Unnamed Remote' : remote.name,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              '${remote.brand.isEmpty ? 'Unknown brand' : remote.brand} · '
              '$learnedCount/${remote.buttons.length} learned buttons',
              style: TextStyle(
                color: colors.onSurface.withValues(alpha: .55),
                fontSize: 10,
              ),
            ),
          ),
          children: [
            if (remote.buttons.isEmpty)
              _noButtons()
            else
              ...remote.buttons.map(
                (button) => _buttonTile(
                  remote,
                  button,
                  isOnline,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BUTTON TILE
  // ============================================================

  Widget _buttonTile(
    RfSavedRemote remote,
    RfSavedButton button,
    bool isOnline,
  ) {
    final colors = Theme.of(context).colorScheme;

    final canTransmit =
        _isDevicePaired && !_isCheckingPairing && isOnline && button.learned && !_isTransmitting;

    return Container(
      margin: const EdgeInsets.only(top: 9),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.onSurface.withValues(alpha: .025),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colors.onSurface.withValues(alpha: .06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.radio_button_checked_rounded,
                size: 17,
                color: button.learned
                    ? colors.primary
                    : colors.onSurface.withValues(alpha: .35),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  button.name,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                button.learned ? 'LEARNED' : 'NOT LEARNED',
                style: TextStyle(
                  color: button.learned
                      ? Colors.green
                      : colors.onSurface.withValues(alpha: .45),
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),

          if (widget.isStudentResearcher && button.learned) ...[
            const SizedBox(height: 9),
            _technicalDetails(button),
          ],

          const SizedBox(height: 11),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: canTransmit
                  ? () => _transmitButton(remote, button)
                  : null,
              icon: Icon(
                _isTransmitting &&
                        _activeRequestId != null
                    ? Icons.hourglass_top_rounded
                    : Icons.play_arrow_rounded,
                size: 18,
              ),
              label: Text(
                !button.learned
                    ? 'Learn Signal First'
                    : _isCheckingPairing
                        ? 'Checking Pairing...'
                        : !_isDevicePaired
                            ? 'Device Unpaired'
                            : !isOnline
                                ? 'Device Offline'
                                : _isTransmitting
                                    ? 'Transmission in Progress'
                                    : 'Replay Signal',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                disabledBackgroundColor:
                    colors.onSurface.withValues(alpha: .07),
                disabledForegroundColor:
                    colors.onSurface.withValues(alpha: .35),
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TECHNICAL DETAILS
  // ============================================================

 Widget _technicalDetails(RfSavedButton button) {
    final colors = Theme.of(context).colorScheme;

    final details = <String, String>{
      'Protocol': button.protocol.isEmpty ? 'Unknown' : button.protocol,
      'Frequency': _formatFrequency(button),
      if (button.modulation.isNotEmpty) 'Modulation': button.modulation,
      if (button.decodedValueAvailable && button.value.isNotEmpty)
        'Decoded value': button.value,
      if (button.bit > 0) 'Bits': button.bit.toString(),
      if (button.te > 0) 'TE': '${button.te} µs',
      if (button.repeat > 0) 'Repeat': button.repeat.toString(),
      if (button.captureQuality.isNotEmpty)
        'Capture quality': button.captureQuality,
      if (button.frameCount > 0)
        'Frames (consensus/total)':
            '${button.consensusFrames}/${button.frameCount}',
      if (button.averageRssiDbm != 0.0 || button.strongestRssiDbm != 0.0)
        'RSSI (avg/peak)':
            '${button.averageRssiDbm.toStringAsFixed(1)} / ${button.strongestRssiDbm.toStringAsFixed(1)} dBm',
    };

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: .045),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        children: details.entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    entry.key,
                    style: TextStyle(
                      color: colors.onSurface.withValues(alpha: .55),
                      fontSize: 9,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    entry.value,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ============================================================
  // EMPTY STATES
  // ============================================================

  Widget _emptyState() {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 35,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(
            Icons.settings_remote_outlined,
            size: 35,
            color: colors.onSurface.withValues(alpha: .35),
          ),
          const SizedBox(height: 12),
          Text(
            'No saved RF remotes',
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Learn or import an RF remote first.',
            style: TextStyle(
              color: colors.onSurface.withValues(alpha: .55),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _noButtons() {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Text(
        'No buttons have been added to this remote.',
        style: TextStyle(
          color: colors.onSurface.withValues(alpha: .55),
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _errorState(String message) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: colors.error,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // COMMAND STATUS
  // ============================================================

  Widget _commandStatusCard() {
    final colors = Theme.of(context).colorScheme;

    final statusColor = _commandSuccess == null
        ? colors.onSurface.withValues(alpha: .55)
        : _commandSuccess!
            ? Colors.green
            : colors.error;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: statusColor.withValues(alpha: .20),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _commandSuccess == null
                ? Icons.info_outline_rounded
                : _commandSuccess!
                    ? Icons.check_circle_outline_rounded
                    : Icons.error_outline_rounded,
            color: statusColor,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'COMMAND STATUS',
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .5,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _commandStatus.isEmpty
                      ? 'No RF command has been sent.'
                      : _commandStatus,
                  style: TextStyle(
                    color: colors.onSurface.withValues(alpha: .62),
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (_isTransmitting)
            const SizedBox(
              width: 17,
              height: 17,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // SAFETY NOTICE
  // ============================================================

  Widget _safetyNotice() {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: .045),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colors.primary.withValues(alpha: .12),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.shield_outlined,
            color: colors.primary,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Use RF replay only with devices you own or are authorized to test. '
              'Transmission is available only when CyberPulse is online.',
              style: TextStyle(
                color: colors.onSurface.withValues(alpha: .62),
                fontSize: 10,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}