
import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../../../models/rf_profile.dart';
import '../../../services/rf_database_service.dart';
import '../../../services/rf_learning_service.dart';
import 'rf_remote_detail_screen.dart';

import '../../logs/services/logs_service.dart';
import '../../logs/models/log_entry.dart';
import '../../../services/device_pairing_guard.dart'; 

class RfProtocolMatchScreen extends StatefulWidget {
  final bool isStudentResearcher;

  const RfProtocolMatchScreen({
    super.key,
    required this.isStudentResearcher,
  });

  @override
  State<RfProtocolMatchScreen> createState() =>
      _RfProtocolMatchScreenState();
}

class _RfProtocolMatchScreenState
    extends State<RfProtocolMatchScreen> {
  final RfDatabaseService _database = RfDatabaseService();
  final RfLearningService _learning = RfLearningService();
  final FirebaseDatabase _firebase = FirebaseDatabase.instance;
  final LogsService _logsService = LogsService();

  static const String _deviceId = 'esp32_CP_DEVICE';

  DatabaseReference get _captureRequestRef =>
      _firebase.ref(
        'cyberpulse/rf/$_deviceId/commands/capture',
      );

  DatabaseReference get _captureResultRef =>
      _firebase.ref(
        'cyberpulse/rf/$_deviceId/captureResults',
      );

  bool _capturing = false;
  bool _searching = false;

  String? _status;
  String? _error;

  Map<String, dynamic>? _capturedSignal;
  List<RfProfile> _matches = [];

  String? _matchedProtocol;

// ============================================================
// PROTOCOL MATCH ACTIVITY LOGGING
// ============================================================

Future<void> _logProtocolMatch({
  required String title,
  required String description,
  required LogStatus status,
  String? protocol,
  int? frequency,
  int? bits,
  int? matchCount,
  String? requestId,
}) async {
  try {
    final logId = _firebase
        .ref('logs/$_deviceId')
        .push()
        .key;

    if (logId == null) return;

    final log = LogEntry(
      id: logId,
      module: LogModule.subGhzRf,
      title: title,
      description: description,
      timestamp: DateTime.now(),
      status: status,
      syncStatus: LogSyncStatus.synced,
      action: 'protocol_match',
      captureType: 'decoded',
      protocol: protocol,
      frequency: frequency != null && frequency > 0
          ? _formatFrequency(frequency)
          : null,
      frequencyHz: frequency?.toString(),
      bits: bits != null && bits > 0
          ? bits.toString()
          : null,
      buttonCount: matchCount,
      requestId: requestId,
      source: 'Global RF Database',
      triggeredBy: 'Flutter',
    );

    await _logsService.addLog(log);
  } catch (_) {
    // Logging must not interrupt protocol matching.
  }
}
  // ============================================================
  // START CAPTURE
  // BOTH ROLES CAN CAPTURE
  // DEVICE MUST BE ONLINE
  // ============================================================

  Future<void> _startCapture() async {
    final pairedDeviceId = await DevicePairingGuard.ensurePaired(
    context,
    actionLabel: 'capture RF signals',
  );
  if (pairedDeviceId == null) return;

  if (_capturing || _searching) return;

    setState(() {
      _error = null;
      _status = 'Checking CyberPulse connection...';
    });

    bool online = false;

    try {
      online = await _learning.isDeviceOnline();
    } catch (_) {
      online = false;
    }

    if (!mounted) return;

    if (!online) {
      setState(() {
        _capturing = false;
        _searching = false;
        _status = 'Device Offline';
        _error =
            'CyberPulse is offline. Connect and power on your ESP32 '
            'before starting RF capture.';
      });
      return;
    }

    final requestId =
        'rf_capture_${DateTime.now().millisecondsSinceEpoch}';

    setState(() {
      _capturing = true;
      _searching = false;
      _status = 'Waiting for RF signal...';
      _error = null;
      _capturedSignal = null;
      _matches = [];
      _matchedProtocol = null;
    });

    StreamSubscription<DatabaseEvent>? subscription;
    final completer = Completer<Map<String, dynamic>>();

    try {
      // Listen before sending the request.
      subscription = _captureResultRef.onValue.listen((event) {
        final value = event.snapshot.value;

        if (value is! Map) return;

        final result = Map<String, dynamic>.from(value);

        if (result['request_id']?.toString() != requestId) {
          return;
        }

        if (!completer.isCompleted) {
          completer.complete(result);
        }
      });

      // Send capture request to ESP32.
      await _captureRequestRef.set({
        'request_id': requestId,
        'action': 'capture',
        'mode': 'protocol_match',
        'timeout_ms': 15000,
        'created_at': ServerValue.timestamp,
      });

      if (!mounted) return;

      setState(() {
        _status = 'Press one button on your RF remote now...';
      });

      final result = await completer.future.timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw TimeoutException(
            'No RF capture response received from CyberPulse.',
          );
        },
      );

      if (!mounted) return;

     // Replace `if (result['success'] != true)` in _startCapture() with:
      final isSuccess =
          result['status']?.toString().toLowerCase() == 'success' ||
          result['success'] == true;
      if (!isSuccess) {
        throw Exception(
          result['message']?.toString() ??
              'RF capture failed.',
        );
      }

      final protocol =
          (result['protocol'] ?? 'UNKNOWN')
              .toString()
              .trim();

      final frequency = _toInt(
        result['frequency_hz'] ??
            result['frequency'] ??
            0,
      );

      final bits = _toInt(
        result['bits'] ?? result['bit'] ?? 0,
      );

      final captured = <String, dynamic>{
        ...result,
        'protocol': protocol,
        'frequency_hz': frequency,
        'bits': bits,
      };

      setState(() {
        _capturedSignal = captured;
        _status = 'Signal captured successfully.';
        _capturing = false;
      });

      if (protocol.isEmpty ||
    protocol.toUpperCase() == 'UNKNOWN' ||
    protocol.toUpperCase() == 'RAW') {
  setState(() {
    _error =
        'The signal was captured, but no RF protocol was decoded. '
        'A RAW capture cannot be matched by protocol.';
  });

  await _logProtocolMatch(
    title: 'RF Protocol Match Unavailable',
    description:
        'The captured signal could not be matched because no recognized protocol was decoded.',
    status: LogStatus.info,
    protocol: protocol,
    frequency: frequency,
    bits: bits,
    requestId: requestId,
  );

  return;
}

      await _searchDatabase(captured);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _status = 'Capture unsuccessful.';
      });
    } finally {
      await subscription?.cancel();

      if (mounted) {
        setState(() {
          _capturing = false;
        });
      }
    }
  }

  // ============================================================
  // SEARCH GLOBAL RF DATABASE
  // BOTH ROLES CAN SEARCH
  // ============================================================

  Future<void> _searchDatabase(
    Map<String, dynamic> captured,
  ) async {
    final protocol =
        captured['protocol'].toString().trim();

    final frequency = _toInt(
      captured['frequency_hz'],
    );

    final bits = _toInt(captured['bits']);

    setState(() {
      _searching = true;
      _status = 'Searching global RF database...';
      _error = null;
      _matches = [];
      _matchedProtocol = protocol;
    });

    try {
      final Map<String, RfProfile> candidates = {};

      // Search using captured protocol.
      if (protocol.isNotEmpty &&
          protocol.toUpperCase() != 'UNKNOWN' &&
          protocol.toUpperCase() != 'RAW') {
        final protocolResults =
            await _database.searchByProtocol(
          protocol,
          limit: 100,
        );

        for (final profile in protocolResults) {
          candidates[profile.deviceId] = profile;
        }
      }

      // Also search using captured frequency.
      if (frequency > 0) {
        final frequencyResults =
            await _database.searchByFrequency(
          frequency,
          limit: 100,
        );

        for (final profile in frequencyResults) {
          candidates[profile.deviceId] = profile;
        }
      }

      final matchedProfiles = <RfProfile>[];

      for (final profile in candidates.values) {
        final hasMatchingSignal = profile.signals.any(
          (signal) {
            final sameProtocol =
                protocol.isNotEmpty &&
                protocol.toUpperCase() != 'UNKNOWN' &&
                protocol.toUpperCase() != 'RAW' &&
                signal.protocol.trim().toUpperCase() ==
                    protocol.toUpperCase();

            final sameFrequency = frequency > 0 &&
                signal.frequency > 0 &&
                (signal.frequency - frequency).abs() <=
                    1000000;

            final sameBits = bits <= 0 ||
                signal.bit <= 0 ||
                signal.bit == bits;

            if (sameProtocol) {
              return (frequency <= 0 || sameFrequency) &&
                  sameBits;
            }

            return false;
          },
        );

        if (hasMatchingSignal) {
          matchedProfiles.add(profile);
        }
      }

      if (!mounted) return;

      setState(() {
        _matches = matchedProfiles;
        _status = matchedProfiles.isEmpty
            ? 'No matching profiles found.'
            : '${matchedProfiles.length} matching profiles found.';
      });
      await _logProtocolMatch(
  title: matchedProfiles.isEmpty
      ? 'RF Protocol Match Not Found'
      : 'RF Protocol Match Successful',
  description: matchedProfiles.isEmpty
      ? 'No compatible remote profiles were found in the global RF database.'
      : '${matchedProfiles.length} compatible RF remote profiles were found.',
  status: matchedProfiles.isEmpty
      ? LogStatus.info
      : LogStatus.success,
  protocol: protocol,
  frequency: frequency,
  bits: bits,
  matchCount: matchedProfiles.length,
);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Database search failed: $e';
      });
      await _logProtocolMatch(
  title: 'RF Protocol Matching Failed',
  description:
      'An error occurred while searching the global RF database.',
  status: LogStatus.failed,
  protocol: protocol,
  frequency: frequency,
  bits: bits,
);
    } finally {
      if (mounted) {
        setState(() {
          _searching = false;
        });
      }
    }
  }

  // ============================================================
  // HELPERS
  // ============================================================

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _formatFrequency(int frequency) {
    if (frequency <= 0) return 'Unknown';

    if (frequency >= 1000000) {
      return '${(frequency / 1000000).toStringAsFixed(2)} MHz';
    }

    return '${(frequency / 1000).toStringAsFixed(1)} kHz';
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return StreamBuilder<bool>(
      stream: _learning.watchDeviceOnline(),
      builder: (context, deviceSnapshot) {
        final isOnline =
            deviceSnapshot.data == true &&
            !deviceSnapshot.hasError;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Match by Protocol'),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildDeviceStatusCard(
                theme,
                isOnline,
                deviceSnapshot.connectionState ==
                    ConnectionState.waiting,
              ),

              const SizedBox(height: 16),

              _buildCaptureCard(theme, isOnline),

              const SizedBox(height: 16),

              // Technical capture details are researcher-only.
              if (_capturedSignal != null &&
                  widget.isStudentResearcher)
                _buildCapturedSignalCard(theme),

              // Common users see a simple capture confirmation.
              if (_capturedSignal != null &&
                  !widget.isStudentResearcher)
                _buildBasicCaptureCard(theme),

              if (_capturing || _searching) ...[
                const SizedBox(height: 16),
                _buildProgressCard(),
              ],

              if (_error != null) ...[
                const SizedBox(height: 16),
                _buildErrorCard(theme),
              ],

              if (_status != null &&
                  !_capturing &&
                  !_searching) ...[
                const SizedBox(height: 12),
                Text(
                  _status!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],

              if (_matches.isNotEmpty) ...[
                const SizedBox(height: 22),
                _buildResultsHeader(theme),
                const SizedBox(height: 12),
                ..._matches.map(
                  (profile) => _buildProfileCard(
                    profile,
                    theme,
                  ),
                ),
              ],

              if (_capturedSignal != null &&
                  _matches.isEmpty &&
                  !_capturing &&
                  !_searching &&
                  _error == null)
                _buildNoMatchesCard(theme),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // DEVICE ONLINE / OFFLINE STATUS
  // ============================================================

  Widget _buildDeviceStatusCard(
    ThemeData theme,
    bool isOnline,
    bool checking,
  ) {
    final colors = theme.colorScheme;

    final statusColor = checking
        ? colors.onSurfaceVariant
        : isOnline
            ? Colors.green
            : colors.error;

    final statusText = checking
        ? 'Checking device connection...'
        : isOnline
            ? 'CyberPulse Online'
            : 'CyberPulse Offline';

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        child: Row(
          children: [
            if (checking)
              const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              )
            else
              Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                statusText,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: statusColor,
                ),
              ),
            ),
            Icon(
              isOnline
                  ? Icons.wifi_rounded
                  : Icons.wifi_off_rounded,
              color: statusColor,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // CAPTURE CARD
  // ============================================================

  Widget _buildCaptureCard(
    ThemeData theme,
    bool isOnline,
  ) {
    final colors = theme.colorScheme;
    final busy = _capturing || _searching;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.radar_rounded,
                  size: 30,
                  color: colors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Identify RF Remote',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Capture a signal from your physical RF remote. '
              'CyberPulse will identify the signal and search '
              'the global RF database for compatible profiles.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    isOnline
                        ? Icons.info_outline
                        : Icons.wifi_off_rounded,
                    color: isOnline
                        ? colors.primary
                        : colors.error,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isOnline
                          ? 'Use a remote you own. Press one button '
                              'only after capture starts.'
                          : 'Connect and power on your CyberPulse ESP32 '
                              'to enable RF capture.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: !isOnline || busy
                    ? null
                    : _startCapture,
                icon: Icon(
                  _capturing
                      ? Icons.sensors
                      : Icons.play_arrow_rounded,
                ),
                label: Text(
                  _capturing
                      ? 'Listening...'
                      : _searching
                          ? 'Matching...'
                          : !isOnline
                              ? 'Device Offline'
                              : 'Start RF Capture',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BASIC CAPTURE CARD - COMMON USER
  // ============================================================

  Widget _buildBasicCaptureCard(ThemeData theme) {
    final colors = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(
              Icons.check_circle_outline,
              color: colors.primary,
              size: 28,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Signal Captured',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Your signal was captured. Searching for '
                    'compatible remotes in the RF database.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

 
// ============================================================
  // CAPTURED SIGNAL CARD - STUDENT / RESEARCHER ONLY
  // ============================================================
  Widget _buildCapturedSignalCard(ThemeData theme) {
    final signal = _capturedSignal!;
    final protocol =
        signal['protocol']?.toString() ?? 'UNKNOWN';
    final captureType =
        signal['capture_type']?.toString() ?? '';
    final frequency = _toInt(
      signal['frequency_hz'],
    );
    final frequencyMhz = signal['frequency_mhz'];
    final bits = _toInt(signal['bit'] ?? signal['bits']);
    final value = signal['value']?.toString() ?? '';
    final preset = signal['preset']?.toString() ?? '';
    final te = _toInt(signal['te']);
    final repeat = _toInt(signal['repeat']);
    final rxBw = signal['rx_bandwidth_khz'];
    final avgRssi = signal['average_rssi_dbm'];
    final maxRssi = signal['strongest_rssi_dbm'];
    final quality = signal['capture_quality']?.toString() ?? '';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.check_circle_outline,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Text(
                  'Captured Signal',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (captureType.isNotEmpty)
              _detailRow('Capture Type', captureType),
            _detailRow('Protocol', protocol),
            _detailRow(
              'Frequency',
              frequencyMhz != null
                  ? '$frequencyMhz MHz ($frequency Hz)'
                  : _formatFrequency(frequency),
            ),
            _detailRow(
              'Bit Length',
              bits > 0 ? '$bits bits' : 'Unknown',
            ),
            if (value.isNotEmpty)
              _detailRow('Decoded Value', value),
            if (preset.isNotEmpty)
              _detailRow('Preset', preset),
            if (signal['modulation'] != null)
              _detailRow(
                'Modulation',
                signal['modulation'].toString(),
              ),
            if (rxBw != null)
              _detailRow('RX Bandwidth', '$rxBw kHz'),
            if (te > 0)
              _detailRow('TE', '$te µs'),
            if (repeat > 0)
              _detailRow('Repeat', '$repeat'),
            if (avgRssi != null && maxRssi != null)
              _detailRow(
                'RSSI (Avg / Peak)',
                '$avgRssi dBm / $maxRssi dBm',
              ),
            if (quality.isNotEmpty)
              _detailRow('Capture Quality', quality),
            if (_toInt(signal['raw_length']) > 0)
              _detailRow(
                'RAW Length',
                signal['raw_length'].toString(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PROGRESS
  // ============================================================

  Widget _buildProgressCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                _capturing
                    ? 'Listening for RF signal...'
                    : 'Comparing captured signal with database...',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ERROR
  // ============================================================

  Widget _buildErrorCard(ThemeData theme) {
    final colors = theme.colorScheme;

    return Card(
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.error_outline,
              color: colors.onErrorContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _error!,
                style: TextStyle(
                  color: colors.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // RESULTS HEADER
  // ============================================================

  Widget _buildResultsHeader(ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Matching RF Profiles',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Text(
          '${_matches.length} found',
          style: theme.textTheme.labelLarge,
        ),
      ],
    );
  }

  // ============================================================
  // PROFILE RESULT CARD
  // ============================================================

  Widget _buildProfileCard(
    RfProfile profile,
    ThemeData theme,
  ) {
    final colors = theme.colorScheme;

    final matchingSignals = profile.signals.where(
      (signal) {
        final protocolMatch =
            signal.protocol.trim().toUpperCase() ==
                (_matchedProtocol ?? '').toUpperCase();

        if (!protocolMatch) return false;

        final capturedFrequency = _toInt(
          _capturedSignal?['frequency_hz'],
        );

        final capturedBits = _toInt(
          _capturedSignal?['bits'],
        );

        final frequencyMatch =
            capturedFrequency <= 0 ||
            signal.frequency <= 0 ||
            (signal.frequency - capturedFrequency).abs() <=
                1000000;

        final bitsMatch =
            capturedBits <= 0 ||
            signal.bit <= 0 ||
            signal.bit == capturedBits;

        return frequencyMatch && bitsMatch;
      },
    ).toList();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  child: Icon(
                    Icons.settings_remote_rounded,
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.brand,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        profile.model,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.verified_outlined,
                  color: colors.primary,
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Category is general information, visible to everyone.
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _infoChip(profile.category, theme),

                // Protocol and matching signal count are technical.
                if (widget.isStudentResearcher) ...[
                  _infoChip(
                    _matchedProtocol ?? 'Unknown',
                    theme,
                  ),
                  _infoChip(
                    '${matchingSignals.length} matching signals',
                    theme,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RfRemoteDetailScreen(
                        profile: profile,
                        isStudentResearcher:
                            widget.isStudentResearcher,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.download_outlined),
                label: const Text('View & Import Remote'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoChip(
    String label,
    ThemeData theme,
  ) {
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall,
      ),
    );
  }

  // ============================================================
  // NO MATCHES
  // ============================================================

  Widget _buildNoMatchesCard(ThemeData theme) {
    final colors = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 48,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'No Matching Remote Found',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'The captured signal was not matched with '
              'a compatible profile in the global RF database. '
              'You can try another button or use the RF Explorer.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _capturedSignal = null;
                  _matches = [];
                  _error = null;
                  _status = null;
                  _matchedProtocol = null;
                });
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
