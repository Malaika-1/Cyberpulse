import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../models/log_entry.dart';
import 'logs_service.dart';

class IrLogsListener {
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final LogsService _logsService = LogsService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const String _deviceId = 'esp32_CP_DEVICE';

  // ============================================================
  // FIREBASE REFERENCES
  // ============================================================

DatabaseReference? get _resultRef {
  final uid = _uid;
  if (uid == null) return null;

  return _database.ref(
    'users/$uid/ir/$_deviceId/result',
  );
}

DatabaseReference? get _identifyResultRef {
  final uid = _uid;
  if (uid == null) return null;

  return _database.ref(
    'users/$uid/ir/$_deviceId/identifyResult',
  );
}

  String? get _uid => _auth.currentUser?.uid;

  // Persistent duplicate protection scoped per user workspace.
  DatabaseReference _processedResultsRef(String uid) =>
      _database.ref('users/$uid/processedIRResults/$_deviceId');

  DatabaseReference _processedIdentifyRef(String uid) =>
      _database.ref('users/$uid/processedIRIdentifications/$_deviceId');

  // ============================================================
  // SUBSCRIPTIONS
  // ============================================================

  StreamSubscription<DatabaseEvent>? _resultSubscription;
  StreamSubscription<DatabaseEvent>? _identifySubscription;

  bool _started = false;

  // Prevent duplicate processing while asynchronous writes
  // are still running.
  final Set<String> _processingResults = {};
  final Set<String> _processingIdentifications = {};

  // ============================================================
  // START LISTENER
  // ============================================================

void start() {
  if (_started) return;

  final resultRef = _resultRef;
  final identifyRef = _identifyResultRef;

  if (resultRef == null || identifyRef == null) return;

  _started = true;

  _resultSubscription = resultRef.onValue.listen(
    (event) {
      _handleResult(event.snapshot.value);
    },
    onError: (error) {
      // Listener remains active if Firebase temporarily fails.
    },
  );

  _identifySubscription = identifyRef.onValue.listen(
    (event) {
      _handleIdentifyResult(event.snapshot.value);
    },
    onError: (error) {
      // Listener remains active if Firebase temporarily fails.
    },
  );
}

  // ============================================================
  // CAPTURE / REPLAY RESULTS
  // ============================================================

  Future<void> _handleResult(dynamic value) async {
    final uid = _uid;
    if (uid == null) return;

    final data = _toMap(value);

    if (data == null) return;

    final requestId = _readString(
      data,
      ['requestId'],
    );

    if (requestId.isEmpty) return;

    final action = _resolveAction(data, requestId);

    if (action != 'capture' && action != 'replay') {
      return;
    }

    final safeRequestId = _safeKey(requestId);

    if (_processingResults.contains(safeRequestId)) {
      return;
    }

    _processingResults.add(safeRequestId);

    try {
      final marker = _processedResultsRef(uid).child(
        safeRequestId,
      );

      final alreadyProcessed = await marker.get();

      if (alreadyProcessed.exists) return;

      final log = _buildOperationLog(
        data: data,
        requestId: requestId,
        action: action,
      );

      await _logsService.addLog(log);

      // Save marker only after the log is successfully written.
      await marker.set({
        'processed': true,
        'logId': log.id,
        'timestamp': ServerValue.timestamp,
      });
    } catch (error) {
      // If saving fails, no marker is written.
      // A later Firebase event can retry the operation.
    } finally {
      _processingResults.remove(safeRequestId);
    }
  }

  // ============================================================
  // TEMPORARY REMOTE IDENTIFICATION
  // ============================================================

  Future<void> _handleIdentifyResult(dynamic value) async {
    final uid = _uid;
    if (uid == null) return;

    final data = _toMap(value);

    if (data == null) return;

    final requestId = _readString(
      data,
      ['requestId'],
    );

    if (requestId.isEmpty) return;

    final safeRequestId = _safeKey(requestId);

    if (_processingIdentifications.contains(safeRequestId)) {
      return;
    }

    _processingIdentifications.add(safeRequestId);

    try {
      final marker = _processedIdentifyRef(uid).child(
        safeRequestId,
      );

      final alreadyProcessed = await marker.get();

      if (alreadyProcessed.exists) return;

      final success = _isSuccessful(data);

      final protocol = _readString(
        data,
        ['protocol', 'protocolName'],
      );

      final protocolId = _readString(
        data,
        ['protocolId'],
      );

      final captureType = _readString(
        data,
        ['captureType', 'type'],
      );

      final address = _readString(
        data,
        ['address'],
      );

      final command = _readString(
        data,
        ['command'],
      );

      final frequency = _readFrequency(data);

      final frequencyHz = _readString(
        data,
        ['frequencyHz'],
      );

      final timingLength = _readString(
        data,
        ['timingLength', 'rawLength'],
      );

      final bits = _readString(
        data,
        ['bits'],
      );

      final signalValue = _readString(
        data,
        ['value'],
      );

      final message = _readString(
        data,
        ['message'],
      );

      final details = <String>[
        'Temporary remote identification',
        if (captureType.isNotEmpty)
          'Capture type: $captureType',
        if (protocol.isNotEmpty)
          'Protocol: $protocol',
        if (address.isNotEmpty)
          'Address: $address',
        if (command.isNotEmpty)
          'Command: $command',
        if (frequency.isNotEmpty)
          'Frequency: $frequency',
        if (timingLength.isNotEmpty)
          'Timing length: $timingLength',
        if (message.isNotEmpty)
          message,
      ];

      final log = LogEntry(
        id: 'ir_identify_$safeRequestId',
        module: LogModule.infrared,
        title: success
            ? 'IR Remote Identified'
            : 'IR Remote Identification Failed',
        description: details.join(' • '),
        timestamp: _readTimestamp(data),
        status: success
            ? LogStatus.success
            : LogStatus.failed,
        syncStatus: LogSyncStatus.synced,

        action: 'identify',
        captureType: _nullable(captureType),

        protocol: _nullable(protocol),
        protocolId: _nullable(protocolId),

        frequency: _nullable(frequency),
        frequencyHz: _nullable(frequencyHz),

        address: _nullable(address),
        command: _nullable(command),
        bits: _nullable(bits),
        value: _nullable(signalValue),
        timingLength: _nullable(timingLength),

        triggeredBy: _readString(
          data,
          ['triggeredBy', 'source'],
        ).isEmpty
            ? 'Flutter'
            : _readString(data, ['triggeredBy', 'source']),

        requestId: requestId,
        referenceId: requestId,
      );

      await _logsService.addLog(log);

      await marker.set({
        'processed': true,
        'logId': log.id,
        'timestamp': ServerValue.timestamp,
      });
    } catch (error) {
      // Marker is not written if saving fails.
    } finally {
      _processingIdentifications.remove(safeRequestId);
    }
  }

  // ============================================================
  // CAPTURE / REPLAY LOG BUILDER
  // ============================================================

  LogEntry _buildOperationLog({
    required Map<String, dynamic> data,
    required String requestId,
    required String action,
  }) {
    final success = _isSuccessful(data);

    final applianceName = _readString(
      data,
      ['applianceName', 'deviceName'],
    );

    final applianceId = _readString(
      data,
      ['applianceId'],
    );

    final buttonName = _readString(
      data,
      ['buttonName', 'name'],
    );

    final buttonId = _readString(
      data,
      ['buttonId'],
    );

    final protocol = _readString(
      data,
      ['protocol', 'protocolName'],
    );

    final protocolId = _readString(
      data,
      ['protocolId'],
    );

    final frequency = _readFrequency(data);

    final frequencyHz = _readString(
      data,
      ['frequencyHz'],
    );

    final captureType = _readString(
      data,
      ['captureType', 'type'],
    );

    final captureId = _readString(
      data,
      ['captureId'],
    );

    final address = _readString(
      data,
      ['address'],
    );

    final command = _readString(
      data,
      ['command'],
    );

    final bits = _readString(
      data,
      ['bits'],
    );

    final signalValue = _readString(
      data,
      ['value'],
    );

    final timingLength = _readString(
      data,
      ['timingLength', 'rawLength'],
    );

    final message = _readString(
      data,
      ['message'],
    );

    final statusText = _readString(
      data,
      ['status', 'result'],
    );

    final operation = action == 'capture'
        ? 'Capture'
        : 'Replay';

    final title = action == 'capture'
        ? success
            ? 'IR Button Captured'
            : 'IR Capture Failed'
        : success
            ? 'IR Button Replayed'
            : 'IR Replay Failed';

    final details = <String>[
      'Action: $operation',
      if (applianceName.isNotEmpty)
        'Appliance: $applianceName',
      if (buttonName.isNotEmpty)
        'Button: $buttonName',
      if (protocol.isNotEmpty)
        'Protocol: $protocol',
      if (frequency.isNotEmpty)
        'Frequency: $frequency',
      if (captureType.isNotEmpty)
        'Capture type: $captureType',
      if (captureId.isNotEmpty)
        'Capture ID: $captureId',
      if (statusText.isNotEmpty)
        'Result: $statusText',
      if (message.isNotEmpty)
        message,
    ];

    final triggeredBy = _readString(
      data,
      ['triggeredBy', 'source'],
    );

    return LogEntry(
      id: 'ir_$requestId',
      module: LogModule.infrared,
      title: title,
      description: details.join(' • '),
      timestamp: _readTimestamp(data),
      status: success
          ? LogStatus.success
          : LogStatus.failed,
      syncStatus: LogSyncStatus.synced,

      // Appliance
      deviceName: _nullable(applianceName),
      applianceId: _nullable(applianceId),

      // Button
      buttonName: _nullable(buttonName),
      buttonId: _nullable(buttonId),

      // Action
      action: action,
      captureType: _nullable(captureType),
      captureId: _nullable(captureId),
      requestId: requestId,

      // Technical information
      protocol: _nullable(protocol),
      protocolId: _nullable(protocolId),
      frequency: _nullable(frequency),
      frequencyHz: _nullable(frequencyHz),
      address: _nullable(address),
      command: _nullable(command),
      bits: _nullable(bits),
      value: _nullable(signalValue),
      timingLength: _nullable(timingLength),

      triggeredBy: triggeredBy.isEmpty
          ? 'CyberPulse'
          : triggeredBy,

      referenceId: captureId.isEmpty
          ? requestId
          : captureId,
    );
  }

  // ============================================================
  // CONVERT FIREBASE MAP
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

  // ============================================================
  // READ STRING
  // ============================================================

  String _readString(
    Map<String, dynamic> data,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = data[key];

      if (value == null) continue;

      final result = value.toString().trim();

      if (result.isNotEmpty) {
        return result;
      }
    }

    return '';
  }

  // ============================================================
  // NULLABLE STRING
  // ============================================================

  String? _nullable(String value) {
    if (value.trim().isEmpty) return null;

    return value.trim();
  }

  // ============================================================
  // RESOLVE ACTION
  // ============================================================

  String _resolveAction(
    Map<String, dynamic> data,
    String requestId,
  ) {
    final action = _readString(
      data,
      ['action', 'command', 'operation'],
    ).toLowerCase();

    if (action.contains('capture')) {
      return 'capture';
    }

    if (action.contains('replay')) {
      return 'replay';
    }

    final id = requestId.toLowerCase();

    if (id.startsWith('capture_')) {
      return 'capture';
    }

    if (id.startsWith('replay_')) {
      return 'replay';
    }

    if (id.startsWith('ir_')) {
      return 'replay';
    }

    return '';
  }

  // ============================================================
  // CHECK OPERATION SUCCESS
  // ============================================================

  bool _isSuccessful(Map<String, dynamic> data) {
    final success = data['success'];

    if (success is bool) {
      return success;
    }

    if (success is num) {
      return success != 0;
    }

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
      ['status', 'result'],
    ).toLowerCase();

    return {
      'success',
      'successful',
      'completed',
      'captured',
      'replayed',
      'identified',
      'ok',
    }.contains(status);
  }

  // ============================================================
  // READ FREQUENCY
  // ============================================================

  String _readFrequency(Map<String, dynamic> data) {
    final value = data['frequencyHz'] ?? data['frequency'];

    if (value == null) return '';

    final number = num.tryParse(value.toString());

    if (number == null || number <= 0) {
      return value.toString();
    }

    // Values below 1000 are treated as kHz.
    final hz = number < 1000
        ? number * 1000
        : number;

    if (hz >= 1000) {
      final khz = hz / 1000;

      return '${khz.toStringAsFixed(
        khz % 1 == 0 ? 0 : 2,
      )} kHz';
    }

    return '${hz.toString()} Hz';
  }

  // ============================================================
  // READ TIMESTAMP
  // ============================================================

  DateTime _readTimestamp(Map<String, dynamic> data) {
    final value = data['timestamp'] ??
        data['completedAt'] ??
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
      final parsed = DateTime.tryParse(
        value.toString(),
      );

      if (parsed != null) {
        return parsed;
      }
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
    await _resultSubscription?.cancel();
    await _identifySubscription?.cancel();

    _resultSubscription = null;
    _identifySubscription = null;

    _processingResults.clear();
    _processingIdentifications.clear();

    _started = false;
  }
}