import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/rf_saved_remote.dart';
import 'device_user_service.dart';

class RfLearningService {
  final FirebaseDatabase _firebase;
  final FirebaseAuth _auth;
  final String deviceId;

  RfLearningService({
    FirebaseDatabase? firebase,
    FirebaseAuth? auth,
    this.deviceId = 'esp32_CP_DEVICE',
  })  : _firebase = firebase ?? FirebaseDatabase.instance,
        _auth = auth ?? FirebaseAuth.instance;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User must be signed in.');
    }
    return user.uid;
  }

Stream<bool> watchDeviceOnline() {
    return _firebase.ref('devices/$deviceId').onValue.map((event) {
      final data = event.snapshot.value;

      if (data is! Map) return false;

      final rawLastSeen = data['lastSeen'] ??
          data['last_seen'] ??
          data['updatedAt'] ??
          data['updated_at'] ??
          data['timestamp'];

      final lastSeen = _toInt(rawLastSeen);

      if (lastSeen <= 0) return false;

      // ESP32 writes Unix time in seconds; convert to milliseconds if needed
      final lastSeenMs =
          lastSeen < 1000000000000 ? lastSeen * 1000 : lastSeen;

      final difference =
          DateTime.now().millisecondsSinceEpoch - lastSeenMs;

      return difference >= -5000 && difference <= 30000;
    });
  }

  Stream<List<RfSavedRemote>> watchRemotes() {
    return _firebase.ref('rf_saved_remotes/$_uid').onValue.map((event) {
      final data = event.snapshot.value;

      if (data is! Map) return <RfSavedRemote>[];

      final remotes = <RfSavedRemote>[];

      data.forEach((key, value) {
        if (value is Map) {
          remotes.add(
            RfSavedRemote.fromMap(
              key.toString(),
              Map<dynamic, dynamic>.from(value),
            ),
          );
        }
      });

      remotes.sort(
        (a, b) => b.createdAt.compareTo(a.createdAt),
      );

      return remotes;
    });
  }

  Future<String> createRemote({
    required String brand,
    required String name,
    String category = 'subghz',
  }) async {
    final uid = _uid;

    final ref = _firebase.ref('rf_saved_remotes/$uid').push();

    final remoteId = ref.key;

    if (remoteId == null) {
      throw Exception('Could not generate remote ID.');
    }

    await ref.set({
      'id': remoteId,
      'brand': brand.trim(),
      'name': name.trim(),
      'category': category,
      'source': 'manual',
      'created_at': ServerValue.timestamp,
      'buttons': {},
    });

    return remoteId;
  }

  /// Sends a capture command to the ESP32, waits for the matching `request_id`
  /// in `captureResults`, and saves the full captured payload to the button node.
  Future<Map<String, dynamic>> learnButton({
    required String remoteId,
    required String buttonId,
    int? frequencyHz,
    String? preset,
    Duration timeout = const Duration(seconds: 25),
  }) async {
    final uid = _uid;
    final buttonRef =
        _firebase.ref('rf_saved_remotes/$uid/$remoteId/buttons/$buttonId');

    // Preserve the user's chosen button name before overwriting capture fields
    final existingSnap = await buttonRef.get();
    String existingButtonName = 'Button';
    if (existingSnap.exists && existingSnap.value is Map) {
      final existingMap = Map<String, dynamic>.from(existingSnap.value as Map);
      existingButtonName =
          (existingMap['button_name'] ?? existingMap['name'] ?? 'Button')
              .toString();
    }

    final requestId = 'rf_learn_${DateTime.now().millisecondsSinceEpoch}';
    final commandRef = _firebase.ref(
      'users/$uid/rf/$deviceId/commands/capture',
    );

    final resultRef = _firebase.ref(
      'users/$uid/rf/$deviceId/captureResults/$requestId',
    );

    final completer = Completer<Map<String, dynamic>>();
    late StreamSubscription<DatabaseEvent> sub;

    sub = resultRef.onValue.listen(
      (event) {
        final val = event.snapshot.value;
        if (val is Map && !completer.isCompleted) {
          completer.complete(Map<String, dynamic>.from(val));
        }
      },
      onError: (Object err) {
        if (!completer.isCompleted) {
          completer.completeError(err);
        }
      },
    );

    try {
      final commandPayload = <String, dynamic>{
        'request_id': requestId,
        'remote_id': remoteId,
        'button_id': buttonId,
        'button_name': existingButtonName,
        'timestamp': ServerValue.timestamp,
      };
      if (frequencyHz != null && frequencyHz > 0) {
        commandPayload['frequency_hz'] = frequencyHz;
      }
      if (preset != null && preset.isNotEmpty) {
        commandPayload['preset'] = preset;
      }

      await DeviceUserService.setActiveUser();
await commandRef.set(commandPayload);

      final result = await completer.future.timeout(
        timeout,
        onTimeout: () => throw TimeoutException(
          'Timed out waiting for RF signal from $deviceId.',
        ),
      );

      final isSuccess =
          result['status']?.toString().toLowerCase() == 'success' ||
              result['success'] == true;

      if (!isSuccess) {
        throw Exception(
          result['message']?.toString() ?? 'RF capture failed.',
        );
      }

      final freqHz = _toInt(result['frequency_hz'] ?? result['frequency']);
      final freqMhz = _toDouble(result['frequency_mhz']);

      final buttonUpdate = <String, dynamic>{
        'button_id': buttonId,
        'button_name': existingButtonName,
        'name': existingButtonName,
        'learned': true,
        'request_id': result['request_id']?.toString() ?? requestId,
        'status': result['status']?.toString() ?? 'success',
        'capture_id': _toInt(result['capture_id']),
        'capture_type': result['capture_type']?.toString() ?? 'decoded',
        'protocol': result['protocol']?.toString() ?? '',
        'frequency_mhz': freqMhz > 0 ? freqMhz : (freqHz / 1000000.0),
        'frequency_hz': freqHz,
        'frequency': freqHz,
        'preset': result['preset']?.toString() ?? '',
        'modulation': result['modulation']?.toString() ?? '',
        'rx_bandwidth_khz': _toDouble(result['rx_bandwidth_khz']),
        'decoded_value_available': result['decoded_value_available'] == true,
        'bit': _toInt(result['bit'] ?? result['bits']),
        'value': result['value']?.toString() ?? '',
        'repeat': _toInt(result['repeat']),
        'te': _toInt(result['te']),
        'raw_length': _toInt(result['raw_length']),
        'raw_data_length': _toInt(result['raw_data_length']),
        'raw_chunk_count': _toInt(result['raw_chunk_count']),
        'raw_chunk_size': _toInt(result['raw_chunk_size']),
        'raw_data_ref': result['raw_data_ref']?.toString() ?? '',
        'frame_count': _toInt(result['frame_count']),
        'consensus_frames': _toInt(result['consensus_frames']),
        'average_rssi_dbm': _toDouble(result['average_rssi_dbm']),
        'strongest_rssi_dbm': _toDouble(result['strongest_rssi_dbm']),
        'dropped_callbacks': _toInt(result['dropped_callbacks']),
        'capture_duration_ms': _toInt(result['capture_duration_ms']),
        'capture_quality': result['capture_quality']?.toString() ?? '',
        'capture_complete': result['capture_complete'] == true,
        'metadata': result['metadata'] is Map
            ? Map<String, dynamic>.from(result['metadata'])
            : {},
      };

      await buttonRef.update(buttonUpdate);
      return buttonUpdate;
    } finally {
      await sub.cancel();
    }
  }

  /// Sends a replay/transmit command for a saved RF button to the ESP32.
  Future<void> transmitButton({
    required String remoteId,
    required String buttonId,
  }) async {
    final uid = _uid;
    final buttonSnap = await _firebase
        .ref('rf_saved_remotes/$uid/$remoteId/buttons/$buttonId')
        .get();

    if (!buttonSnap.exists || buttonSnap.value is! Map) {
      throw Exception('Saved button data not found.');
    }

    final data = Map<String, dynamic>.from(buttonSnap.value as Map);
    final requestId = 'rf_tx_${DateTime.now().millisecondsSinceEpoch}';
    final txRef = _firebase.ref(
  'users/$uid/rf/$deviceId/commands/transmit',
);

    await DeviceUserService.setActiveUser();

await txRef.set({
      'request_id': requestId,
      'remote_id': remoteId,
      'button_id': buttonId,
      'capture_type': data['capture_type'] ?? 'decoded',
      'protocol': data['protocol'] ?? '',
      'frequency_hz': _toInt(data['frequency_hz'] ?? data['frequency']),
      'preset': data['preset'] ?? '',
      'modulation': data['modulation'] ?? '',
      'bit': _toInt(data['bit'] ?? data['bits']),
      'value': data['value'] ?? '',
      'repeat': _toInt(data['repeat']) > 0 ? _toInt(data['repeat']) : 5,
      'te': _toInt(data['te']),
      'raw_data_ref': data['raw_data_ref'] ?? '',
      'raw_length': _toInt(data['raw_length']),
      'timestamp': ServerValue.timestamp,
    });
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }


/// Checks whether the ESP32 device is currently online.
/// Checks whether the ESP32 device is currently online.
  Future<bool> isDeviceOnline() async {
    try {
      final snapshot = await _firebase.ref('devices/$deviceId').get();

      final data = snapshot.value;

      if (data is! Map) return false;

      final rawLastSeen = data['lastSeen'] ??
          data['last_seen'] ??
          data['updatedAt'] ??
          data['updated_at'] ??
          data['timestamp'];

      final lastSeen = _toInt(rawLastSeen);

      if (lastSeen <= 0) return false;

      final lastSeenMs =
          lastSeen < 1000000000000 ? lastSeen * 1000 : lastSeen;

      final difference =
          DateTime.now().millisecondsSinceEpoch - lastSeenMs;

      return difference >= -5000 && difference <= 30000;
    } catch (_) {
      return false;
    }
  }

/// Retrieves one saved RF remote.
Future<RfSavedRemote?> getRemote(String remoteId) async {
  final snapshot = await _firebase
      .ref('rf_saved_remotes/$_uid/$remoteId')
      .get();

  if (!snapshot.exists || snapshot.value is! Map) {
    return null;
  }

  return RfSavedRemote.fromMap(
    remoteId,
    Map<dynamic, dynamic>.from(snapshot.value as Map),
  );
}

/// Deletes one saved RF remote belonging to the signed-in user.
Future<void> deleteRemote(String remoteId) async {
  if (remoteId.trim().isEmpty) {
    throw ArgumentError('Remote ID cannot be empty.');
  }

  await _firebase
      .ref('rf_saved_remotes/$_uid/$remoteId')
      .remove();
}


/// Adds a new button to a saved remote.
Future<String> addButton({
  required String remoteId,
  required String buttonName,
}) async {
  final name = buttonName.trim();

  if (remoteId.trim().isEmpty) {
    throw ArgumentError('Remote ID cannot be empty.');
  }

  if (name.isEmpty) {
    throw ArgumentError('Button name cannot be empty.');
  }

  final buttonsRef = _firebase.ref(
    'rf_saved_remotes/$_uid/$remoteId/buttons',
  );

  final buttonRef = buttonsRef.push();
  final buttonId = buttonRef.key;

  if (buttonId == null) {
    throw Exception('Could not generate button ID.');
  }

  await buttonRef.set({
    'button_id': buttonId,
    'button_name': name,
    'name': name,
    'learned': false,
    'status': 'not_learned',
    'created_at': ServerValue.timestamp,
  });

  return buttonId;
}

/// Renames an existing button while preserving its capture metadata.
Future<void> renameButton({
  required String remoteId,
  required String buttonId,
  required String newName,
}) async {
  final name = newName.trim();

  if (name.isEmpty) {
    throw ArgumentError('Button name cannot be empty.');
  }

  final buttonRef = _firebase.ref(
    'rf_saved_remotes/$_uid/$remoteId/buttons/$buttonId',
  );

  final snapshot = await buttonRef.get();

  if (!snapshot.exists) {
    throw Exception('Button not found.');
  }

  await buttonRef.update({
    'button_name': name,
    'name': name,
  });
}

/// Deletes a button from a saved remote.
Future<void> deleteButton({
  required String remoteId,
  required String buttonId,
}) async {
  if (remoteId.trim().isEmpty || buttonId.trim().isEmpty) {
    throw ArgumentError('Remote ID and button ID are required.');
  }

  final buttonRef = _firebase.ref(
    'rf_saved_remotes/$_uid/$remoteId/buttons/$buttonId',
  );

  final snapshot = await buttonRef.get();

  if (!snapshot.exists) {
    throw Exception('Button not found.');
  }

  await buttonRef.remove();
}


}