import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../models/log_entry.dart';
import 'logs_service.dart';

class RfidLogsListener {
  final FirebaseDatabase _database =
      FirebaseDatabase.instance;

  final LogsService _logsService =
      LogsService();

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  StreamSubscription<DatabaseEvent>? _subscription;

  String get _deviceId =>
      'esp32_CP_DEVICE';

  String? get _uid =>
      _auth.currentUser?.uid;

 DatabaseReference? get _scanResultRef {
  final uid = _uid;
  if (uid == null) return null;

  return _database.ref(
    'users/$uid/rfid/$_deviceId/scanResult',
  );
}

  DatabaseReference _processedScansRef(String uid) =>
      _database.ref(
        'users/$uid/processedScans/$_deviceId',
      );

void start() {
  final resultRef = _scanResultRef;
  if (resultRef == null) return;

  _subscription ??=
      resultRef.onValue.listen(
    _handleScanResult,
  );
}
  Future<void> _handleScanResult(
    DatabaseEvent event,
  ) async {
    final uid = _uid;
    if (uid == null) {
      return;
    }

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

    final processedScansRef =
        _processedScansRef(uid);

    final processedSnapshot =
        await processedScansRef
            .child(scanId)
            .get();

    if (processedSnapshot.exists) {
      return;
    }

    final scannedAt =
        _parseTimestamp(
      data['scannedAt'],
    );

    final cardUid =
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
      uid: cardUid,
      cardType: cardType,
      referenceId: 'users/$uid/rfid/$_deviceId/scanResult',
    );

    try {
      await _logsService.addLog(log);

      await processedScansRef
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