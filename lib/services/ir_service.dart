
import 'dart:async';

import 'package:firebase_database/firebase_database.dart';

import '../models/ir_appliance.dart';
import '../models/ir_remote_profile.dart';
import '../screens/logs/models/log_entry.dart';
import '../screens/logs/services/logs_service.dart';


class IrService {
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  static const String deviceId =
      'esp32_CP_DEVICE';

  final LogsService _logsService = LogsService();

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

  DatabaseReference get _identifyResultRef =>
    _irRef.child('identifyResult');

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
// ============================================================
// IDENTIFY MY REMOTE
// ============================================================

Future<Map<String, dynamic>> identifyRemote() async {
  final online = await isDeviceOnline();

  if (!online) {
    return {
      'success': false,
      'message': 'CyberPulse is offline.',
    };
  }

  final requestId =
      'identify_${DateTime.now().millisecondsSinceEpoch}';

  // Subscribe before sending the command so we don't
  // miss a fast ESP32 response.
  final resultFuture = _identifyResultRef.onValue
      .firstWhere((event) {
        final value = event.snapshot.value;

        if (value is! Map) {
          return false;
        }

        return value['requestId']?.toString() ==
            requestId;
      })
      .timeout(
        const Duration(seconds: 20),
      );

  await _commandRef.set({
    'action': 'identify',
    'requestId': requestId,
    'timestamp': ServerValue.timestamp,
  });

  try {
    final event = await resultFuture;
    final value = event.snapshot.value;

    if (value is Map) {
      return Map<String, dynamic>.from(
        value.map(
          (key, value) => MapEntry(
            key.toString(),
            value,
          ),
        ),
      );
    }

    return {
      'success': false,
      'message': 'Invalid identification result.',
    };
  } on TimeoutException {
    return {
      'success': false,
      'message':
          'Identification timed out. No remote signal was received.',
    };
  }
}
  
  // ============================================================
  // IMPORT A GLOBAL DATABASE REMOTE
  // ============================================================

  Future<String> importRemoteProfile(
    IrRemoteProfile profile,
  ) async {
    if (profile.buttons.isEmpty) {
      throw Exception('This remote has no buttons.');
    }

    final applianceRef = _appliancesRef.push();
    final applianceId = applianceRef.key;

    if (applianceId == null) {
      throw Exception('Could not create appliance ID.');
    }

    final buttonsRef = applianceRef.child('buttons');
    final importedButtons = <String, dynamic>{};

    int skippedButtons = 0;

    for (int i = 0; i < profile.buttons.length; i++) {
      final button = profile.buttons[i];

      final buttonName = button.name.trim().isEmpty
          ? 'Button ${i + 1}'
          : button.name.trim();

      final isRaw = button.isRaw;
      final isParsed = button.isParsed;

      // Ignore unsupported signal types.
      if (!isRaw && !isParsed) {
        skippedButtons++;
        continue;
      }

      // Raw signals must contain timings.
      if (isRaw && button.data.isEmpty) {
        skippedButtons++;
        continue;
      }

      final buttonRef = buttonsRef.push();
      final buttonId = buttonRef.key;

      if (buttonId == null) {
        skippedButtons++;
        continue;
      }

      final timestamp =
          DateTime.now().millisecondsSinceEpoch;

      if (isRaw) {
        // Preserve exact frequency information.
        final frequencyHz = button.frequencyHz > 0
            ? button.frequencyHz
            : button.frequency.toDouble();

        final frequencyKHz = button.frequencyKHz > 0
            ? button.frequencyKHz
            : frequencyHz / 1000.0;

        importedButtons[buttonId] = {
          'id': buttonId,
          'name': buttonName,
          'buttonName': buttonName,

          'captureId': 'global_${profile.id}_$i',

          'captureType': 'raw',
          'protocol': 'RAW',
          'protocolName': 'UNKNOWN',
          'protocolId': 0,

          'bits': 0,
          'value': '',

          // Legacy firmware field: integer kHz.
          'frequency': frequencyKHz.round(),

          // Preserve exact frequency values as metadata.
          'frequencyHz': frequencyHz,
          'frequencyKHz': frequencyKHz,

          'dutyCycle': button.dutyCycle,

          // Preserve every original timing.
          'rawLength': button.data.length,
          'raw': button.data.join(','),
          'rawData': button.data,

          'stateLength': 0,
          'stateData': [],

          'capturedAt': timestamp,

          // Source metadata, not a physical ESP32 identity.
          'deviceId': 'global_ir_db_staging',
          'sourceDatabase': 'global_ir_db_staging',

          'source': 'Flipper-IRDB',
          'globalProfileId': profile.id,
          'sourceFile': profile.sourceFile,

          'comments': button.comments,
          'extraFields': button.extraFields,
        };
      } else if (isParsed) {
        // Preserve parsed protocol data exactly.
        // Protocol-specific firmware transmission is
        // implemented separately.

        importedButtons[buttonId] = {
          'id': buttonId,
          'name': buttonName,
          'buttonName': buttonName,

          'captureId': 'global_${profile.id}_$i',

          'captureType': 'database_parsed',

          'protocol': button.protocol,
          'protocolName': button.protocol,

          'address': button.address,
          'command': button.command,

          'protocolId': 0,
          'bits': 0,
          'value': '',

          'frequency': 0,
          'frequencyHz': 0,
          'frequencyKHz': 0,

          'rawLength': 0,
          'raw': '',
          'rawData': [],

          'stateLength': 0,
          'stateData': [],

          'capturedAt': timestamp,

          'deviceId': 'global_ir_db_staging',
          'sourceDatabase': 'global_ir_db_staging',

          'source': 'Flipper-IRDB',
          'globalProfileId': profile.id,
          'sourceFile': profile.sourceFile,

          'comments': button.comments,
          'extraFields': button.extraFields,
        };
      }
    }

    if (importedButtons.isEmpty) {
      throw Exception(
        'No importable buttons found in this remote. '
        'Skipped: $skippedButtons',
      );
    }

    // ============================================================
    // APPLIANCE CATEGORY
    // ============================================================

    final applianceType =
        _resolveApplianceType(profile.category);

    final brand = profile.brand.trim();
    final model = profile.model.trim();

    final applianceName = brand.isEmpty ||
            brand.toLowerCase() == 'unknown'
        ? model
        : '$brand $model';

    // ============================================================
    // SAVE APPLIANCE AND BUTTONS
    // ============================================================

    await applianceRef.set({
      'name': applianceName,
      'type': applianceType,

      'category': profile.category,
      'brand': profile.brand,
      'model': profile.model,

      'source': 'Flipper-IRDB',
      'sourceDatabase': 'global_ir_db_staging',

      'globalProfileId': profile.id,
      'sourceFile': profile.sourceFile,

      'totalSourceButtons': profile.buttons.length,
      'importedButtons': importedButtons.length,
      'skippedButtons': skippedButtons,

      'createdAt': ServerValue.timestamp,

      'buttons': importedButtons,
    });

    // ============================================================
    // IMPORT STATISTICS
    // ============================================================

    final rawButtonCount = importedButtons.values
        .where(
          (button) =>
              button['captureType'] == 'raw',
        )
        .length;

    final parsedButtonCount = importedButtons.values
        .where(
          (button) =>
              button['captureType'] == 'database_parsed',
        )
        .length;

    // ============================================================
    // LOG SUCCESSFUL GLOBAL REMOTE IMPORT
    // ============================================================

    final importTimestamp =
        DateTime.now().millisecondsSinceEpoch;

    final importLog = LogEntry(
      id: 'ir_import_${applianceId}_$importTimestamp',
      module: LogModule.infrared,

      title: 'IR Remote Imported',

      description:
          'Imported $applianceName from Flipper-IRDB'
          ' • Category: ${profile.category}'
          ' • Total buttons: ${importedButtons.length}'
          ' • Raw buttons: $rawButtonCount'
          ' • Parsed buttons: $parsedButtonCount'
          ' • Skipped: $skippedButtons',

      timestamp: DateTime.fromMillisecondsSinceEpoch(
        importTimestamp,
      ),

      status: LogStatus.success,
      syncStatus: LogSyncStatus.synced,

      deviceName: applianceName,
      applianceId: applianceId,

      action: 'import',
      captureType: 'global_database',
      protocol: 'Flipper-IRDB',

      brand: profile.brand,
      model: profile.model,
      category: profile.category,

      globalProfileId: profile.id,
      sourceFile: profile.sourceFile,
      source: 'Flipper-IRDB',

      buttonCount: importedButtons.length,

      triggeredBy: 'Flutter',
      requestId: 'import_$importTimestamp',
      referenceId: profile.id,
    );

    // Logging failure must not undo a successful import.
    try {
      await _logsService.addLog(importLog);
    } catch (error) {
      // Appliance and buttons have already been saved.
    }

    return applianceId;
  }

  // ============================================================
  // CATEGORY NORMALIZATION
  // ============================================================

  String _resolveApplianceType(String category) {
    final value = category
        .trim()
        .toLowerCase();

    if (value == 'tv' ||
        value.startsWith('tv ') ||
        value.contains('television')) {
      return 'TV';
    }

    if (value == 'ac' ||
        value == 'acs' ||
        value.contains('air conditioner') ||
        RegExp(r'\bac\b').hasMatch(value)) {
      return 'AC';
    }

    if (value.contains('projector')) {
      return 'Projector';
    }

    if (value.contains('fan')) {
      return 'Fan';
    }

    if (value.contains('dvd') ||
        value.contains('blu-ray') ||
        value.contains('bluray')) {
      return 'DVD';
    }

    if (value.contains('audio') ||
        value.contains('speaker') ||
        value.contains('soundbar') ||
        value.contains('amplifier')) {
      return 'Audio';
    }

    if (value.contains('led') ||
        value.contains('lighting')) {
      return 'Lighting';
    }

    if (value.contains('receiver')) {
      return 'Receiver';
    }

    return category.trim().isEmpty
        ? 'Other'
        : category.trim();
  }


}
