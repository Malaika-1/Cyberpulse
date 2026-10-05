
import 'dart:async';

import 'package:firebase_database/firebase_database.dart';

import '../models/ir_appliance.dart';

class IrService {
  final FirebaseDatabase _database =
      FirebaseDatabase.instance;

  static const String deviceId =
      'esp32_CP_DEVICE';

  DatabaseReference get _deviceRef =>
      _database.ref('devices/$deviceId');

  DatabaseReference get _irRef =>
      _database.ref('ir/$deviceId');

  DatabaseReference get _appliancesRef =>
      _irRef.child('appliances');

  DatabaseReference get _commandRef =>
      _irRef.child('command');

  DatabaseReference get _resultRef =>
      _irRef.child('result');

  // ============================================================
  // DEVICE STATUS
  // ============================================================

  Stream<bool> watchDeviceOnline() {
    return _deviceRef.onValue.map((event) {
      final value = event.snapshot.value;

      if (value is! Map) {
        return false;
      }

      final data = Map<dynamic, dynamic>.from(value);

      final rawLastSeen =
          data['lastSeen'] ??
          data['last_seen'] ??
          data['updatedAt'] ??
          data['updated_at'] ??
          data['timestamp'];

      final lastSeen = _toInt(rawLastSeen);

      if (lastSeen <= 0) {
        return false;
      }

      // ESP32 may store Unix time in:
      // seconds OR milliseconds.
      final lastSeenMs =
          lastSeen < 1000000000000
              ? lastSeen * 1000
              : lastSeen;

      final now =
          DateTime.now().millisecondsSinceEpoch;

      final difference = now - lastSeenMs;

      // Device is online when the heartbeat
      // was received within the last 30 seconds.
      return difference >= 0 &&
          difference <= 30000;
    });
  }

  Future<bool> isDeviceOnline() async {
    try {
      final snapshot =
          await _deviceRef.get();

      if (!snapshot.exists ||
          snapshot.value is! Map) {
        return false;
      }

      final data =
          Map<dynamic, dynamic>.from(
        snapshot.value as Map,
      );

      final rawLastSeen =
          data['lastSeen'] ??
          data['last_seen'] ??
          data['updatedAt'] ??
          data['updated_at'] ??
          data['timestamp'];

      final lastSeen =
          _toInt(rawLastSeen);

      if (lastSeen <= 0) {
        return false;
      }

      final lastSeenMs =
          lastSeen < 1000000000000
              ? lastSeen * 1000
              : lastSeen;

      final now =
          DateTime.now().millisecondsSinceEpoch;

      final difference =
          now - lastSeenMs;

      return difference >= 0 &&
          difference <= 30000;
    } catch (error) {
      return false;
    }
  }

  int _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is double) {
      return value.toInt();
    }

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }

  // ============================================================
  // APPLIANCES
  // ============================================================

  Stream<List<IrAppliance>> watchAppliances() {
    return _appliancesRef.onValue.map(
      (event) {
        final value =
            event.snapshot.value;

        if (value == null ||
            value is! Map) {
          return <IrAppliance>[];
        }

        final appliances =
            <IrAppliance>[];

        value.forEach((key, data) {
          if (data is Map) {
            appliances.add(
              IrAppliance.fromMap(
                key.toString(),
                Map<dynamic, dynamic>.from(
                  data,
                ),
              ),
            );
          }
        });

        appliances.sort(
          (a, b) => a.name
              .toLowerCase()
              .compareTo(
                b.name.toLowerCase(),
              ),
        );

        return appliances;
      },
    );
  }

  Future<void> addAppliance({
    required String name,
    required String type,
  }) async {
    final ref =
        _appliancesRef.push();

    await ref.set({
      'name': name.trim(),
      'type': type,
      'createdAt':
          ServerValue.timestamp,
    });
  }

  Future<void> renameAppliance({
    required String applianceId,
    required String name,
  }) async {
    await _appliancesRef
        .child(applianceId)
        .update({
      'name': name.trim(),
    });
  }

  Future<void> deleteAppliance(
    String applianceId,
  ) async {
    await _appliancesRef
        .child(applianceId)
        .remove();
  }

  // ============================================================
  // BUTTONS
  // ============================================================

  Stream<List<IrButton>> watchButtons(
    String applianceId,
  ) {
    return _appliancesRef
        .child(applianceId)
        .child('buttons')
        .onValue
        .map(
      (event) {
        final value =
            event.snapshot.value;

        if (value == null ||
            value is! Map) {
          return <IrButton>[];
        }

        final buttons =
            <IrButton>[];

        value.forEach((key, data) {
          if (data is Map) {
            buttons.add(
              IrButton.fromMap(
                key.toString(),
                Map<dynamic, dynamic>.from(
                  data,
                ),
              ),
            );
          }
        });

        buttons.sort(
          (a, b) => a.name
              .toLowerCase()
              .compareTo(
                b.name.toLowerCase(),
              ),
        );

        return buttons;
      },
    );
  }

  Future<void> renameButton({
    required String applianceId,
    required String buttonId,
    required String name,
  }) async {
    await _appliancesRef
        .child(applianceId)
        .child('buttons')
        .child(buttonId)
        .update({
      'buttonName': name.trim(),
      'name': name.trim(),
    });
  }

  Future<void> deleteButton({
    required String applianceId,
    required String buttonId,
  }) async {
    await _appliancesRef
        .child(applianceId)
        .child('buttons')
        .child(buttonId)
        .remove();
  }

  // ============================================================
  // CAPTURE
  // ============================================================

  Future<Map<String, dynamic>> captureButton({
    required String applianceId,
    required String applianceName,
    required String buttonId,
    required String buttonName,
  }) async {
    final online =
        await isDeviceOnline();

    if (!online) {
      return {
        'success': false,
        'message':
            'CyberPulse is offline.',
      };
    }

    final requestId =
        'capture_${DateTime.now().millisecondsSinceEpoch}';

    await _commandRef.set({
      'action': 'capture',
      'requestId': requestId,
      'applianceId': applianceId,
      'applianceName':
          applianceName,
      'buttonId': buttonId,
      'buttonName': buttonName,
      'timestamp':
          ServerValue.timestamp,
    });

    try {
      final event =
          await _resultRef.onValue
              .firstWhere((event) {
        final value =
            event.snapshot.value;

        if (value is! Map) {
          return false;
        }

        return value['requestId']
                ?.toString() ==
            requestId;
      }).timeout(
        const Duration(
          seconds: 20,
        ),
      );

      final value =
          event.snapshot.value;

      if (value is Map) {
        return Map<String, dynamic>.from(
          value.map(
            (key, value) =>
                MapEntry(
              key.toString(),
              value,
            ),
          ),
        );
      }

      return {
        'success': false,
        'message':
            'Invalid capture result.',
      };
    } on TimeoutException {
      return {
        'success': false,
        'message':
            'IR capture timed out.',
      };
    }
  }

  // ============================================================
  // REPLAY
  // ============================================================

  Future<Map<String, dynamic>> replayButton({
    required String applianceId,
    required String applianceName,
    required String buttonId,
    required String buttonName,
    required String captureId,
  }) async {
    final online =
        await isDeviceOnline();

    if (!online) {
      return {
        'success': false,
        'message':
            'CyberPulse is offline.',
      };
    }

    final requestId =
        'replay_${DateTime.now().millisecondsSinceEpoch}';

    await _commandRef.set({
      'action': 'replay',
      'requestId': requestId,
      'applianceId': applianceId,
      'applianceName':
          applianceName,
      'buttonId': buttonId,
      'buttonName': buttonName,
      'captureId': captureId,
      'timestamp':
          ServerValue.timestamp,
    });

    try {
      final event =
          await _resultRef.onValue
              .firstWhere((event) {
        final value =
            event.snapshot.value;

        if (value is! Map) {
          return false;
        }

        return value['requestId']
                ?.toString() ==
            requestId;
      }).timeout(
        const Duration(
          seconds: 15,
        ),
      );

      final value =
          event.snapshot.value;

      if (value is Map) {
        return Map<String, dynamic>.from(
          value.map(
            (key, value) =>
                MapEntry(
              key.toString(),
              value,
            ),
          ),
        );
      }

      return {
        'success': false,
        'message':
            'Invalid replay result.',
      };
    } on TimeoutException {
      return {
        'success': false,
        'message':
            'IR replay timed out.',
      };
    }
  }
}


