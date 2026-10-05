import 'dart:async';

import 'package:firebase_database/firebase_database.dart';

import '../models/log_entry.dart';
import 'logs_service.dart';

class RfidLogsListener {
  final FirebaseDatabase _database =
      FirebaseDatabase.instance;

  final LogsService _logsService =
      LogsService();

  StreamSubscription<DatabaseEvent>? _subscription;

  String get _deviceId =>
      'esp32_CP_DEVICE';

  DatabaseReference get _scanResultRef =>
      _database.ref(
        'scanResults/$_deviceId',
      );

  DatabaseReference get _processedScansRef =>
      _database.ref(
        'processedScans/$_deviceId',
      );

  void start() {
    _subscription ??=
        _scanResultRef.onValue.listen(
      _handleScanResult,
    );
  }

  Future<void> _handleScanResult(
    DatabaseEvent event,
  ) async {
    final value =
        event.snapshot.value;

    if (value == null || value is! Map) {
      return;
    }

    final data =
        Map<dynamic, dynamic>.from(value);

    final success =
        data['success'] == true;

    final status =
        data['status']?.toString() ?? '';

    if (!success &&
        status != 'timeout' &&
        status != 'PN532 not detected') {
      return;
    }

    final scanId =
        data['scanId']?.toString();

    if (scanId == null ||
        scanId.isEmpty) {
      return;
    }

    final processedSnapshot =
        await _processedScansRef
            .child(scanId)
            .get();

    if (processedSnapshot.exists) {
      return;
    }

    final scannedAt =
        _parseTimestamp(
      data['scannedAt'],
    );

    final uid =
        data['uid']?.toString();

    final cardType =
        data['type']?.toString();

    String title;
    String description;
    LogStatus logStatus;

    if (success &&
        status == 'card_detected') {
      title =
          'RFID/NFC card detected';

      description =
          cardType == null
              ? 'A card was detected by the PN532 reader.'
              : '$cardType card detected by PN532.';

      logStatus =
          LogStatus.success;
    } else if (status == 'timeout') {
      title =
          'RFID/NFC scan timed out';

      description =
          'No RFID/NFC card was detected within the scan window.';

      logStatus =
          LogStatus.failed;
    } else {
      title =
          'RFID/NFC scan unavailable';

      description =
          'PN532 was not detected by the CyberPulse device.';

      logStatus =
          LogStatus.failed;
    }

    final logId =
        'rfid_$scanId';

    final log = LogEntry(
      id: logId,
      module: LogModule.rfidNfc,
      title: title,
      description: description,
      timestamp: scannedAt,
      status: logStatus,
      syncStatus:
          LogSyncStatus.synced,
      uid: uid,
      cardType: cardType,
      referenceId:
          'scanResults/$_deviceId',
    );

    try {
      await _logsService.addLog(log);

      await _processedScansRef
          .child(scanId)
          .set(true);
    } catch (_) {}
  }

  DateTime _parseTimestamp(
    dynamic value,
  ) {
    if (value is int) {
      return DateTime
          .fromMillisecondsSinceEpoch(
        value * 1000,
      );
    }

    if (value is double) {
      return DateTime
          .fromMillisecondsSinceEpoch(
        value.toInt() * 1000,
      );
    }

    return DateTime.now();
  }

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }
}