import 'dart:async';

import 'package:firebase_database/firebase_database.dart';

import '../models/log_entry.dart';
import 'logs_service.dart';

class IrLogsListener {
  final FirebaseDatabase _database =
      FirebaseDatabase.instance;

  final LogsService _logsService =
      LogsService();

  final Set<String> _processedRequestIds = {};

  StreamSubscription<DatabaseEvent>? _subscription;

  String get _deviceId =>
      'esp32_CP_DEVICE';

  // ============================================================
  // CURRENT CYBERPULSE IR RESULT PATH
  // ============================================================

  DatabaseReference get _irResultRef =>
      _database.ref(
        'ir/$_deviceId/result',
      );

  // ============================================================
  // START
  // ============================================================

  void start() {
    if (_subscription != null) {
      return;
    }

    _subscription =
        _irResultRef.onValue.listen(
      _handleIRResult,
    );
  }

  // ============================================================
  // HANDLE IR RESULT
  // ============================================================

  Future<void> _handleIRResult(
    DatabaseEvent event,
  ) async {
    final value =
        event.snapshot.value;

    if (value == null ||
        value is! Map) {
      return;
    }

    try {
      final map =
          Map<dynamic, dynamic>.from(
        value,
      );

      final requestId =
          _string(
            map['requestId'],
          );

      /*
       * Every result should have a requestId.
       *
       * This prevents the same Firebase result from
       * being added repeatedly to Logs whenever the
       * listener reconnects.
       */
      if (requestId != null &&
          requestId.isNotEmpty) {
        if (_processedRequestIds
            .contains(requestId)) {
          return;
        }

        _processedRequestIds
            .add(requestId);
      }

      final log =
          _buildLogEntry(
        requestId ??
            DateTime.now()
                .millisecondsSinceEpoch
                .toString(),
        map,
      );

      await _logsService.addLog(log);
    } catch (_) {
      // Ignore malformed IR result data.
    }
  }

  // ============================================================
  // BUILD LOG ENTRY
  // ============================================================

  LogEntry _buildLogEntry(
    String id,
    Map<dynamic, dynamic> map,
  ) {
    final action =
        _string(
              map['action'],
            ) ??
            _string(
              map['type'],
            ) ??
            _string(
              map['operation'],
            ) ??
            'IR action';

    final buttonName =
        _string(
              map['buttonName'],
            ) ??
            _string(
              map['name'],
            ) ??
            'IR Button';

    final applianceName =
        _string(
              map['applianceName'],
            ) ??
            _string(
              map['deviceName'],
            ) ??
            'Unknown Device';

    final protocol =
        _string(
          map['protocol'],
        );

    final frequency =
        _string(
          map['frequency'],
        );

    final status =
        _parseStatus(
      map['status'] ??
          map['result'],
    );

    final timestamp =
        _parseTimestamp(
      map['timestamp'] ??
          map['completedAt'] ??
          map['capturedAt'],
    );

    final referenceId =
        _string(
              map['referenceId'],
            ) ??
            _string(
              map['captureId'],
            ) ??
            _string(
              map['requestId'],
            );

    final description =
        _buildDescription(
      action: action,
      applianceName: applianceName,
      buttonName: buttonName,
      status: status,
    );

    return LogEntry(
      /*
       * Prefix keeps IR logs separate from RFID logs.
       */
      id: 'ir_$id',

      module:
          LogModule.infrared,

      title:
          _buildTitle(
        action,
        buttonName,
      ),

      description:
          description,

      timestamp:
          timestamp,

      status:
          status,

      syncStatus:
          LogSyncStatus.synced,

      frequency:
          frequency,

      protocol:
          protocol,

      deviceName:
          applianceName,

      triggeredBy:
          _string(
            map['triggeredBy'],
          ) ??
          _string(
            map['source'],
          ) ??
          'CyberPulse',

      referenceId:
          referenceId,
    );
  }

  // ============================================================
  // TITLE
  // ============================================================

  String _buildTitle(
    String action,
    String buttonName,
  ) {
    final normalized =
        action.toLowerCase();

    if (normalized == 'capture') {
      return 'IR Capture: $buttonName';
    }

    if (normalized == 'replay') {
      return 'IR Replay: $buttonName';
    }

    if (normalized == 'clear') {
      return 'IR Capture Cleared';
    }

    return 'IR ${_capitalize(action)}: $buttonName';
  }

  // ============================================================
  // DESCRIPTION
  // ============================================================

  String _buildDescription({
    required String action,
    required String applianceName,
    required String buttonName,
    required LogStatus status,
  }) {
    if (status == LogStatus.success) {
      return '$applianceName • $buttonName • ${_capitalize(action)} successful.';
    }

    if (status == LogStatus.failed) {
      return '$applianceName • $buttonName • ${_capitalize(action)} failed.';
    }

    return '$applianceName • $buttonName • ${_capitalize(action)}.';
  }

  // ============================================================
  // STRING
  // ============================================================

  String? _string(
    dynamic value,
  ) {
    if (value == null) {
      return null;
    }

    final result =
        value.toString().trim();

    if (result.isEmpty) {
      return null;
    }

    return result;
  }

  // ============================================================
  // TIMESTAMP
  // ============================================================

  DateTime _parseTimestamp(
    dynamic value,
  ) {
    if (value is int) {
      return _fromFirebaseTimestamp(
        value,
      );
    }

    if (value is double) {
      return _fromFirebaseTimestamp(
        value.toInt(),
      );
    }

    if (value is String) {
      final parsed =
          DateTime.tryParse(value);

      if (parsed != null) {
        return parsed;
      }

      final numeric =
          int.tryParse(value);

      if (numeric != null) {
        return _fromFirebaseTimestamp(
          numeric,
        );
      }
    }

    return DateTime.now();
  }

  // ============================================================
  // FIREBASE TIMESTAMP
  // ============================================================

  DateTime _fromFirebaseTimestamp(
    int value,
  ) {
    /*
     * Firebase timestamps can occasionally be
     * represented in seconds instead of milliseconds.
     */
    if (value < 100000000000) {
      return DateTime
          .fromMillisecondsSinceEpoch(
        value * 1000,
      );
    }

    return DateTime
        .fromMillisecondsSinceEpoch(
      value,
    );
  }

  // ============================================================
  // STATUS
  // ============================================================

  LogStatus _parseStatus(
    dynamic value,
  ) {
    final status =
        value
            ?.toString()
            .toLowerCase()
            .trim();

    switch (status) {
      case 'success':
      case 'completed':
      case 'replayed':
      case 'captured':
      case 'ok':
        return LogStatus.success;

      case 'failed':
      case 'failure':
      case 'error':
      case 'not_found':
      case 'capture_not_found':
      case 'device_busy':
        return LogStatus.failed;

      case 'queued':
      case 'pending':
        return LogStatus.queued;

      default:
        return LogStatus.info;
    }
  }

  // ============================================================
  // CAPITALIZE
  // ============================================================

  String _capitalize(
    String value,
  ) {
    if (value.isEmpty) {
      return value;
    }

    return value[0].toUpperCase() +
        value.substring(1);
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  void dispose() {
    _subscription?.cancel();
    _subscription = null;

    _processedRequestIds.clear();
  }
}