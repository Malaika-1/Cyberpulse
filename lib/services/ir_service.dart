import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../models/ir_appliance.dart';
import '../models/ir_remote_profile.dart';
import '../screens/logs/models/log_entry.dart';
import '../screens/logs/services/logs_service.dart';
import 'device_user_service.dart';

class IrService {
  static const String deviceId = 'esp32_CP_DEVICE';

  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final LogsService _logsService = LogsService();

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw Exception('User must be signed in.');
    }
    return uid;
  }

  // ============================================================
  // DEVICE STATUS (SHARED PHYSICAL DEVICE)
  // ============================================================

  DatabaseReference get _deviceRef => _database.ref('devices/$deviceId');

  // ============================================================
  // USER-SPECIFIC IR WORKSPACE
  // ============================================================

  DatabaseReference get _irRef => _database.ref('users/$_uid/ir/$deviceId');

  DatabaseReference get _appliancesRef =>
      _database.ref('users/$_uid/ir/appliances');

  // ============================================================
  // USER-SPECIFIC COMMANDS AND RESULTS
  // ============================================================

 // ============================================================
  // USER-SPECIFIC COMMANDS AND RESULTS
  // ============================================================

  DatabaseReference get _commandRef => _irRef.child('command');
  DatabaseReference get _captureCommandRef =>
      _irRef.child('commands').child('capture');

  DatabaseReference get _resultRef => _irRef.child('result');
  DatabaseReference _captureResultForRequest(String requestId) =>
      _irRef.child('captureResults').child(requestId);

  DatabaseReference get _identifyResultRef => _irRef.child('identifyResult');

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

      return _isTimestampRecent(rawLastSeen);
    });
  }

  Future<bool> isDeviceOnline() async {
    try {
      final snapshot = await _deviceRef.get();
      if (!snapshot.exists || snapshot.value is! Map) {
        return false;
      }

      final data = Map<dynamic, dynamic>.from(snapshot.value as Map);
      final rawLastSeen =
          data['lastSeen'] ??
          data['last_seen'] ??
          data['updatedAt'] ??
          data['updated_at'] ??
          data['timestamp'];

      return _isTimestampRecent(rawLastSeen);
    } catch (_) {
      return false;
    }
  }

  bool _isTimestampRecent(dynamic rawTimestamp) {
    final lastSeen = _toInt(rawTimestamp);
    if (lastSeen <= 0) {
      return false;
    }

    final lastSeenMs =
        lastSeen < 1000000000000 ? lastSeen * 1000 : lastSeen;
    final now = DateTime.now().millisecondsSinceEpoch;
    final difference = now - lastSeenMs;

    return difference >= 0 && difference <= 30000;
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _formatError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  // ============================================================
  // APPLIANCES
  // ============================================================

  Stream<List<IrAppliance>> watchAppliances() {
    return _appliancesRef.onValue.map((event) {
      final value = event.snapshot.value;
      if (value == null || value is! Map) {
        return <IrAppliance>[];
      }

      final appliances = <IrAppliance>[];
      value.forEach((key, data) {
        if (data is Map) {
          appliances.add(
            IrAppliance.fromMap(
              key.toString(),
              Map<dynamic, dynamic>.from(data),
            ),
          );
        }
      });

      appliances.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );

      return appliances;
    });
  }

  Future<void> addAppliance({
    required String name,
    required String type,
  }) async {
    final ref = _appliancesRef.push();
    await ref.set({
      'name': name.trim(),
      'type': type,
      'createdAt': ServerValue.timestamp,
    });
  }

  Future<void> renameAppliance({
    required String applianceId,
    required String name,
  }) async {
    await _appliancesRef.child(applianceId).update({
      'name': name.trim(),
    });
  }

  Future<void> deleteAppliance(String applianceId) async {
    await _appliancesRef.child(applianceId).remove();
  }

  // ============================================================
  // BUTTONS
  // ============================================================

  Stream<List<IrButton>> watchButtons(String applianceId) {
    return _appliancesRef
        .child(applianceId)
        .child('buttons')
        .onValue
        .map((event) {
          final value = event.snapshot.value;
          if (value == null || value is! Map) {
            return <IrButton>[];
          }

          final buttons = <IrButton>[];
          value.forEach((key, data) {
            if (data is Map) {
              buttons.add(
                IrButton.fromMap(
                  key.toString(),
                  Map<dynamic, dynamic>.from(data),
                ),
              );
            }
          });

          buttons.sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );

          return buttons;
        });
  }

  Future<void> renameButton({
    required String applianceId,
    required String buttonId,
    required String name,
  }) async {
    final trimmed = name.trim();
    await _appliancesRef
        .child(applianceId)
        .child('buttons')
        .child(buttonId)
        .update({
          'buttonName': trimmed,
          'name': trimmed,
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
    try {
      if (!await isDeviceOnline()) {
        return {
          'success': false,
          'message': 'CyberPulse is offline.',
        };
      }

      await DeviceUserService.setActiveUser();

      final requestId =
          'capture_${DateTime.now().millisecondsSinceEpoch}';

      final resultFuture = _captureResultForRequest(requestId).onValue
          .firstWhere((event) {
            final value = event.snapshot.value;
            if (value is! Map) return false;
            return value['requestId']?.toString() == requestId;
          })
          .timeout(const Duration(seconds: 25));

      await _captureCommandRef.set({
        'action': 'capture',
        'requestId': requestId,
        'applianceId': applianceId,
        'applianceName': applianceName,
        'buttonId': buttonId,
        'buttonName': buttonName,
        'timestamp': ServerValue.timestamp,
      });

      final event = await resultFuture;
      final value = event.snapshot.value;
      if (value is! Map) {
        return {
          'success': false,
          'message': 'Invalid IR capture result.',
        };
      }

      final result = Map<String, dynamic>.from(
        value.map((key, val) => MapEntry(key.toString(), val)),
      );

      if (result['success'] != true) {
        return {
          ...result,
          'success': false,
          'message':
              (result['message'] ?? result['status'] ?? 'IR capture failed.')
                  .toString(),
        };
      }

      final savedSnapshot = await _appliancesRef
          .child(applianceId)
          .child('buttons')
          .child(buttonId)
          .get();

      if (!savedSnapshot.exists || savedSnapshot.value is! Map) {
        return {
          'success': false,
          'message':
              'Capture response received, but button data was not saved.',
        };
      }

      final savedButton = Map<String, dynamic>.from(
        (savedSnapshot.value as Map).map(
          (key, val) => MapEntry(key.toString(), val),
        ),
      );

      final captureType = (savedButton['captureType'] ?? '').toString().trim();
      if (captureType == 'simple') {
        final signalValue = (savedButton['value'] ?? '').toString().trim();
        if (signalValue.isEmpty) {
          return {
            'success': false,
            'message': 'IR capture contains an empty signal value.',
          };
        }
      } else if (captureType == 'state') {
        final stateValue = (savedButton['state'] ?? '').toString().trim();
        if (stateValue.isEmpty) {
          return {
            'success': false,
            'message': 'IR capture contains empty AC/state data.',
          };
        }
      } else if (captureType == 'raw') {
        final rawValue = savedButton['raw'];
        final rawLength = _toInt(savedButton['rawLength']);

        final hasRawData = rawValue is List
            ? rawValue.isNotEmpty
            : rawValue is String && rawValue.trim().isNotEmpty;

        if (!hasRawData || rawLength <= 0) {
          return {
            'success': false,
            'message': 'IR capture contains no RAW signal timings.',
          };
        }
      }

      return {
        ...result,
        'success': true,
        'savedButton': savedButton,
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'IR capture timed out. No ESP32 response received.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': _formatError(e),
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
    try {
      if (!await isDeviceOnline()) {
        return {
          'success': false,
          'message': 'CyberPulse is offline.',
        };
      }

      await DeviceUserService.setActiveUser();

      final requestId =
          'replay_${DateTime.now().millisecondsSinceEpoch}';

      final resultFuture = _resultRef.onValue
          .firstWhere((event) {
            final value = event.snapshot.value;
            if (value is! Map) return false;
            return value['requestId']?.toString() == requestId;
          })
          .timeout(const Duration(seconds: 15));

      await _commandRef.set({
        'action': 'replay',
        'requestId': requestId,
        'uid': _uid,
        'applianceId': applianceId,
        'applianceName': applianceName,
        'buttonId': buttonId,
        'buttonName': buttonName,
        'captureId': captureId,
        'timestamp': ServerValue.timestamp,
      });

      final event = await resultFuture;
      final value = event.snapshot.value;
      if (value is! Map) {
        return {
          'success': false,
          'message': 'Invalid replay result.',
        };
      }

      final result = Map<String, dynamic>.from(
        value.map((key, val) => MapEntry(key.toString(), val)),
      );

      if (result['success'] != true && result['message'] == null) {
        result['message'] =
            (result['status'] ?? 'IR replay failed.').toString();
      }

      return result;
    } on TimeoutException {
      return {
        'success': false,
        'message': 'IR replay timed out.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': _formatError(e),
      };
    }
  }

  // ============================================================
  // IDENTIFY MY REMOTE
  // ============================================================

  Future<Map<String, dynamic>> identifyRemote() async {
    try {
      if (!await isDeviceOnline()) {
        return {
          'success': false,
          'message': 'CyberPulse is offline.',
        };
      }

      await DeviceUserService.setActiveUser();

      final requestId =
          'identify_${DateTime.now().millisecondsSinceEpoch}';

      final resultFuture = _identifyResultRef.onValue
          .firstWhere((event) {
            final value = event.snapshot.value;
            if (value is! Map) return false;
            return value['requestId']?.toString() == requestId;
          })
          .timeout(const Duration(seconds: 20));

      await _commandRef.set({
        'action': 'identify',
        'requestId': requestId,
        'timestamp': ServerValue.timestamp,
      });

      final event = await resultFuture;
      final value = event.snapshot.value;
      if (value is! Map) {
        return {
          'success': false,
          'message': 'Invalid identification result.',
        };
      }

      final result = Map<String, dynamic>.from(
        value.map((key, val) => MapEntry(key.toString(), val)),
      );

      if (result['success'] != true && result['message'] == null) {
        result['message'] =
            (result['status'] ?? 'Remote identification failed.').toString();
      }

      return result;
    } on TimeoutException {
      return {
        'success': false,
        'message':
            'Identification timed out. No remote signal was received.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': _formatError(e),
      };
    }
  }

  // ============================================================
  // IMPORT A GLOBAL DATABASE REMOTE
  // ============================================================

  Future<String> importRemoteProfile(IrRemoteProfile profile) async {
    if (profile.buttons.isEmpty) {
      throw Exception('This remote has no buttons.');
    }

    final applianceRef = _appliancesRef.push();
    final applianceId = applianceRef.key;
    if (applianceId == null) {
      throw Exception('Could not create appliance ID.');
    }

    final importedButtons = <String, dynamic>{};
    int skippedButtons = 0;

    for (int i = 0; i < profile.buttons.length; i++) {
      final button = profile.buttons[i];
      final buttonName = button.name.trim().isEmpty
          ? 'Button ${i + 1}'
          : button.name.trim();

      final isRaw = button.isRaw;
      final isParsed = button.isParsed;

      if (!isRaw && !isParsed) {
        skippedButtons++;
        continue;
      }

      if (isRaw && button.data.isEmpty) {
        skippedButtons++;
        continue;
      }

      final buttonRef = applianceRef.child('buttons').push();
      final buttonId = buttonRef.key;
      if (buttonId == null) {
        skippedButtons++;
        continue;
      }

      final timestamp = DateTime.now().millisecondsSinceEpoch;

      if (isRaw) {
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
          'frequency': frequencyKHz.round(),
          'frequencyHz': frequencyHz,
          'frequencyKHz': frequencyKHz,
          'dutyCycle': button.dutyCycle,
          'rawLength': button.data.length,
          'raw': button.data,
          'rawData': button.data,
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
      } else if (isParsed) {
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

    final applianceType = _resolveApplianceType(profile.category);
    final brand = profile.brand.trim();
    final model = profile.model.trim();
    final hasBrand = brand.isNotEmpty && brand.toLowerCase() != 'unknown';
    final hasModel = model.isNotEmpty && model.toLowerCase() != 'unknown';

    final applianceName = hasBrand && hasModel
        ? '$brand $model'
        : hasModel
            ? model
            : hasBrand
                ? brand
                : profile.category.trim().isNotEmpty
                    ? '${profile.category.trim()} Remote'
                    : 'Imported IR Remote';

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

    final rawButtonCount = importedButtons.values
        .where((button) => button['captureType'] == 'raw')
        .length;
    final parsedButtonCount = importedButtons.values
        .where((button) => button['captureType'] == 'database_parsed')
        .length;

    final importTimestamp = DateTime.now().millisecondsSinceEpoch;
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
      timestamp: DateTime.fromMillisecondsSinceEpoch(importTimestamp),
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

    try {
      await _logsService.addLog(importLog);
    } catch (_) {
      // Appliance and buttons have already been saved.
    }

    return applianceId;
  }

  // ============================================================
  // CATEGORY NORMALIZATION
  // ============================================================

  String _resolveApplianceType(String category) {
    final value = category.trim().toLowerCase();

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

    if (value.contains('projector')) return 'Projector';
    if (value.contains('fan')) return 'Fan';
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
    if (value.contains('led') || value.contains('lighting')) {
      return 'Lighting';
    }
    if (value.contains('receiver')) return 'Receiver';

    return category.trim().isEmpty ? 'Other' : category.trim();
  }
}