import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class DeviceUserService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseDatabase _database = FirebaseDatabase.instance;

  static const String deviceId = 'esp32_CP_DEVICE';

  static String? extractPairedDeviceId(dynamic raw) {
    if (raw is String) {
      final trimmed = raw.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    if (raw is Map) {
      final trimmed = raw['deviceId']?.toString().trim();
      return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    }
    return null;
  }

  static Future<String?> getPairedDeviceId({String? uid}) async {
    final targetUid = uid ?? _auth.currentUser?.uid;
    if (targetUid == null || targetUid.isEmpty) return null;

    final pairingSnapshot =
        await _database.ref('users/$targetUid/device').get();
    if (!pairingSnapshot.exists) return null;

    return extractPairedDeviceId(pairingSnapshot.value);
  }

  static Future<bool> isDevicePaired({String? uid}) async {
    final paired = await getPairedDeviceId(uid: uid);
    return paired == deviceId;
  }

  static Future<void> setActiveUser() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not authenticated.');
    }

    final pairingSnapshot =
        await _database.ref('users/${user.uid}/device').get();

    if (!pairingSnapshot.exists) {
      throw Exception('No device is paired with this account.');
    }

    final pairedDeviceId = extractPairedDeviceId(pairingSnapshot.value);

    if (pairedDeviceId != deviceId) {
      throw Exception(
        'This device is not paired with this account (found: ${pairingSnapshot.value}).',
      );
    }

    await _database.ref('devices/$deviceId/activeUid').set(user.uid);
  }

  static Future<void> clearActiveUser() async {
    await _database.ref('devices/$deviceId/activeUid').set('');
  }
}