import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../models/log_entry.dart';
import 'logs_service.dart';

class RfLogsListener {
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final LogsService _logsService = LogsService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const String _deviceId = 'esp32_CP_DEVICE';

 DatabaseReference? get _captureResultsRef {
  final uid = _uid;
  if (uid == null) return null;

  return _database.ref(
    'users/$uid/rf/$_deviceId/captureResults',
  );
}

DatabaseReference? get _transmitResultsRef {
  final uid = _uid;
  if (uid == null) return null;

  return _database.ref(
    'users/$uid/rf/$_deviceId/transmitResults',
  );
}

  String? get _uid => _auth.currentUser?.uid;

  DatabaseReference _processedResultsRef(String uid) =>
      _database.ref('users/$uid/processedRFResults/$_deviceId');

  StreamSubscription<DatabaseEvent>? _captureSubscription;
  StreamSubscription<DatabaseEvent>? _transmitSubscription;

  bool _started = false;

  final Set<String> _processing = {};

  // ============================================================
  // START LISTENERS
  // ============================================================

void start() {
  if (_started) return;

  final captureRef = _captureResultsRef;
  final transmitRef = _transmitResultsRef;

  if (captureRef == null || transmitRef == null) return;

  _started = true;

 _captureSubscription = captureRef.onValue.listen(
  (event) {
    final map = _toMap(event.snapshot.value);
    if (map == null) return;
    for (final entry in map.entries) {
      _handleResult(
        entry.value,
        expectedAction: 'capture',
        fallbackRequestId: entry.key,
      );
    }
  },
  onError: (_) {},
);

  _transmitSubscription = transmitRef.onValue.listen(
    (event) {
      _handleResult(
        event.snapshot.value,
        expectedAction: 'transmit',
      );
    },
    onError: (_) {},
  );
}

  // ============================================================
  // HANDLE RESULT
  // ============================================================

 Future<void> _handleResult(
  dynamic value, {
  required String expectedAction,
  String fallbackRequestId = '',
}) async {
  final uid = _uid;
  if (uid == null) return;

  final data = _toMap(value);
  if (data == null) return;

  final requestId = _readString(
    data,
    ['request_id', 'requestId'],
  ).isNotEmpty
      ? _readString(data, ['request_id', 'requestId'])
      : fallbackRequestId;

  if (requestId.isEmpty) return;

    final safeRequestId = _safeKey(requestId);

    final processingKey = '${expectedAction}_$safeRequestId';

    if (_processing.contains(processingKey)) return;

    _processing.add(processingKey);

    try {
      final marker = _processedResultsRef(uid)
          .child(expectedAction)
          .child(safeRequestId);

      final existing = await marker.get();

      if (existing.exists) return;

      final log = _buildLog(
        data: data,
        requestId: requestId,
        action: expectedAction,
      );

      await _logsService.addLog(log);

      await marker.set({
        'processed': true,
        'logId': log.id,
        'timestamp': ServerValue.timestamp,
      });
    } catch (_) {
      // No marker is written if saving the log fails.
    } finally {
      _processing.remove(processingKey);
    }
  }

  // ============================================================
  // BUILD RF LOG
  // ============================================================

  LogEntry _buildLog({
    required Map<String, dynamic> data,
    required String requestId,
    required String action,
  }) {
    final success = _isSuccessful(data);

    // ----------------------------------------------------------
    // REMOTE INFORMATION
    // ----------------------------------------------------------

    final remoteName = _readString(
      data,
      ['remote_name', 'remoteName', 'device_name', 'deviceName'],
    );

    final brand = _readString(data, ['brand']);

    final model = _readString(data, ['model']);

    final category = _readString(data, ['category']);

    final remoteId = _readString(
      data,
      ['remote_id', 'remoteId'],
    );

    // ----------------------------------------------------------
    // BUTTON INFORMATION
    // ----------------------------------------------------------

    final buttonName = _readString(
      data,
      ['button_name', 'buttonName', 'name'],
    );

    final buttonId = _readString(
      data,
      ['button_id', 'buttonId'],
    );

    // ----------------------------------------------------------
    // OPERATION INFORMATION
    // ----------------------------------------------------------

    final captureType = _readString(
      data,
      ['capture_type', 'captureType'],
    );

    final captureId = _readString(
      data,
      ['capture_id', 'captureId'],
    );

    final statusText = _readString(data, ['status']);

    final message = _readString(
      data,
      ['message', 'error'],
    );

    final actionLabel =
        action == 'capture' ? 'Capture' : 'Replay';

    final title = action == 'capture'
        ? success
            ? 'RF Signal Captured'
            : 'RF Capture Failed'
        : success
            ? 'RF Signal Transmitted'
            : 'RF Transmission Failed';

    // ----------------------------------------------------------
    // TECHNICAL INFORMATION
    // ----------------------------------------------------------

    final protocol = _readString(
      data,
      ['protocol', 'protocol_name', 'protocolName'],
    );

    final protocolId = _readString(
      data,
      ['protocol_id', 'protocolId'],
    );

    final frequencyHz = _readString(
      data,
      ['frequency_hz', 'frequencyHz', 'frequency'],
    );

    final frequency = _formatFrequency(frequencyHz);

    final bits = _readString(
      data,
      ['bit', 'bits'],
    );

    final preset = _readString(
      data,
      ['preset'],
    );

    final repeat = _readInt(
      data,
      ['repeat', 'repeat_count', 'repeatCount'],
    );

    final te = _readInt(
      data,
      ['te', 'timing_element', 'timingElement'],
    );

    final rawLength = _readInt(
      data,
      ['raw_length', 'rawLength'],
    );

    final rawDataLength = _readInt(
      data,
      ['raw_data_length', 'rawDataLength'],
    );

    final rawChunkCount = _readInt(
      data,
      ['raw_chunk_count', 'rawChunkCount'],
    );

    final rawChunkSize = _readInt(
      data,
      ['raw_chunk_size', 'rawChunkSize'],
    );

    final rawDataRef = _readString(
      data,
      ['raw_data_ref', 'rawDataRef'],
    );

    // ----------------------------------------------------------
    // USER-FRIENDLY DESCRIPTION
    // ----------------------------------------------------------

    final details = <String>[
      'Action: $actionLabel',
      if (remoteName.isNotEmpty) 'Remote: $remoteName',
      if (brand.isNotEmpty) 'Brand: $brand',
      if (buttonName.isNotEmpty) 'Button: $buttonName',
      'Result: ${_friendlyStatus(success)}',
      if (!success && message.isNotEmpty) message,
    ];

    // ----------------------------------------------------------
    // SOURCE AND TIMESTAMP
    // ----------------------------------------------------------

    final triggeredBy = _readString(
      data,
      ['source', 'triggered_by', 'triggeredBy'],
    );

    final timestamp = _readTimestamp(data);

    // ----------------------------------------------------------
    // CREATE LOG
    // ----------------------------------------------------------

    return LogEntry(
      id: 'rf_${action}_$requestId',
      module: LogModule.subGhzRf,
      title: title,
      description: details.join(' • '),
      timestamp: timestamp,
      status: success
          ? LogStatus.success
          : LogStatus.failed,
      syncStatus: LogSyncStatus.synced,

      // Remote information
      deviceName: _nullable(remoteName),
      brand: _nullable(brand),
      model: _nullable(model),
      category: _nullable(category),

      // Button information
      buttonName: _nullable(buttonName),
      buttonId: _nullable(buttonId),
      applianceId: _nullable(remoteId),

      // Operation
      action: action,
      captureType: _nullable(captureType),
      captureId: _nullable(captureId),
      requestId: requestId,

      // RF technical information
      protocol: _nullable(protocol),
      protocolId: _nullable(protocolId),
      frequency: _nullable(frequency),
      frequencyHz: _nullable(frequencyHz),
      bits: _nullable(bits),
      timingLength: rawLength?.toString(),

      // New RF-specific fields
      preset: _nullable(preset),
      repeat: repeat,
      te: te,
      rawLength: rawLength,
      rawDataLength: rawDataLength,
      rawChunkCount: rawChunkCount,
      rawChunkSize: rawChunkSize,

      // Source
      triggeredBy: triggeredBy.isEmpty
          ? 'Flutter'
          : triggeredBy,

      // Raw data reference
      referenceId: _nullable(rawDataRef) ?? requestId,
    );
  }

  // ============================================================
  // FRIENDLY STATUS
  // ============================================================

  String _friendlyStatus(bool success) {
    return success ? 'Successful' : 'Failed';
  }

  // ============================================================
  // SUCCESS STATUS
  // ============================================================

  bool _isSuccessful(Map<String, dynamic> data) {
    final success = data['success'];

    if (success is bool) return success;
    if (success is num) return success != 0;

    if (success != null) {
      final parsed = success.toString().toLowerCase();

      if (parsed == 'true' ||
          parsed == '1' ||
          parsed == 'success') {
        return true;
      }

      if (parsed == 'false' ||
          parsed == '0' ||
          parsed == 'failed' ||
          parsed == 'failure') {
        return false;
      }
    }

    final status = _readString(
      data,
      ['status'],
    ).toLowerCase();

    return {
      'success',
      'successful',
      'captured',
      'complete',
      'completed',
    }.contains(status);
  }

  // ============================================================
  // FREQUENCY FORMAT
  // ============================================================

  String _formatFrequency(String value) {
    final number = num.tryParse(value);

    if (number == null || number <= 0) {
      return value.isEmpty ? '' : value;
    }

    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(2)} MHz';
    }

    if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(2)} kHz';
    }

    return '${number.toString()} Hz';
  }

  // ============================================================
  // MAP HELPERS
  // ============================================================

  Map<String, dynamic>? _toMap(dynamic value) {
    if (value is! Map) return null;

    return Map<String, dynamic>.from(
      value.map(
        (key, value) => MapEntry(
          key.toString(),
          value,
        ),
      ),
    );
  }

  String _readString(
    Map<String, dynamic> data,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = data[key];

      if (value == null) continue;

      final result = value.toString().trim();

      if (result.isNotEmpty) return result;
    }

    return '';
  }

  int? _readInt(
    Map<String, dynamic> data,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = data[key];

      if (value == null) continue;

      if (value is int) return value;

      if (value is double) return value.toInt();

      final parsed = int.tryParse(value.toString());

      if (parsed != null) return parsed;
    }

    return null;
  }

  String? _nullable(String value) {
    if (value.trim().isEmpty) return null;
    return value.trim();
  }

  // ============================================================
  // TIMESTAMP
  // ============================================================

  DateTime _readTimestamp(Map<String, dynamic> data) {
    final value = data['timestamp'] ??
        data['completed_at'] ??
        data['completedAt'] ??
        data['captured_at'] ??
        data['capturedAt'];

    if (value is num) {
      final number = value.toInt();

      return DateTime.fromMillisecondsSinceEpoch(
        number < 1000000000000
            ? number * 1000
            : number,
      );
    }

    if (value != null) {
      final parsed = DateTime.tryParse(value.toString());

      if (parsed != null) return parsed;
    }

    return DateTime.now();
  }

  // ============================================================
  // SAFE FIREBASE KEY
  // ============================================================

  String _safeKey(String value) {
    return value.replaceAll(
      RegExp(r'[.#$\[\]/]'),
      '_',
    );
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  Future<void> dispose() async {
    await _captureSubscription?.cancel();
    await _transmitSubscription?.cancel();

    _captureSubscription = null;
    _transmitSubscription = null;

    _processing.clear();
    _started = false;
  }
}