
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/rf_profile.dart';
import '../screens/logs/services/logs_service.dart';
import '../screens/logs/models/log_entry.dart';

class RfDatabaseService {
  final DatabaseReference _rootRef;
  final FirebaseAuth _auth;

  late final DatabaseReference _profilesRef;
  late final DatabaseReference _brandIndexRef;
  late final DatabaseReference _protocolIndexRef;
  late final DatabaseReference _frequencyIndexRef;
  late final DatabaseReference _savedRef;

  RfDatabaseService({
    FirebaseDatabase? database,
    FirebaseAuth? auth,
  })  : _rootRef = (database ?? FirebaseDatabase.instance)
            .ref('global_rf_db_staging'),
        _auth = auth ?? FirebaseAuth.instance {
    _profilesRef = _rootRef.child('profiles');
    _brandIndexRef = _rootRef.child('brand_index');
    _protocolIndexRef = _rootRef.child('protocol_index');
    _frequencyIndexRef = _rootRef.child('frequency_index');
    _savedRef = FirebaseDatabase.instance.ref('rf_saved_remotes');
  }

  // ============================================================
  // 1. GET ONE PROFILE
  // ============================================================

  Future<RfProfile?> getProfile(String deviceId) async {
    if (deviceId.trim().isEmpty) return null;

    final snapshot = await _profilesRef.child(deviceId).get();

    if (!snapshot.exists || snapshot.value is! Map) {
      return null;
    }

    return RfProfile.fromMap(
      deviceId,
      Map<dynamic, dynamic>.from(snapshot.value as Map),
    );
  }

  // ============================================================
  // 2. SEARCH BY BRAND
  // ============================================================

  Future<List<RfProfile>> searchByBrand(
    String brand, {
    int limit = 50,
  }) async {
    return _searchIndex(
      _brandIndexRef,
      _normalizeKey(brand),
      limit: limit,
      filter: (profile) =>
          _normalize(profile.brand) == _normalize(brand),
    );
  }


Future<List<RfProfile>> searchProfiles(
  String query, {
  int limit = 50,
}) async {
  final searchText = query.trim();

  if (searchText.isEmpty) return [];

  const fields = ['brand', 'model', 'category'];

  final Map<String, RfProfile> uniqueProfiles = {};

  for (final field in fields) {
    if (uniqueProfiles.length >= limit) break;

    final snapshot = await _profilesRef
        .orderByChild(field)
        .equalTo(searchText)
        .limitToFirst(limit)
        .get();

    if (!snapshot.exists || snapshot.value is! Map) {
      continue;
    }

    final profiles = Map<dynamic, dynamic>.from(
      snapshot.value as Map,
    );

    for (final entry in profiles.entries) {
      if (uniqueProfiles.length >= limit) break;

      if (entry.value is! Map) continue;

      final deviceId = entry.key.toString();

      uniqueProfiles[deviceId] = RfProfile.fromMap(
        deviceId,
        Map<dynamic, dynamic>.from(entry.value as Map),
      );
    }
  }

  return uniqueProfiles.values.toList();
}


  // ============================================================
  // 3. SEARCH BY PROTOCOL
  // ============================================================

  Future<List<RfProfile>> searchByProtocol(
    String protocol, {
    int limit = 50,
  }) async {
    return _searchIndex(
      _protocolIndexRef,
      _normalizeKey(protocol),
      limit: limit,
      filter: (profile) =>
          profile.signals.any(
            (signal) =>
                signal.protocol.toUpperCase() ==
                protocol.trim().toUpperCase(),
          ),
    );
  }

  // ============================================================
  // 4. SEARCH BY FREQUENCY
  // ============================================================

  Future<List<RfProfile>> searchByFrequency(
    int frequencyHz, {
    int limit = 50,
  }) async {
    return _searchIndex(
      _frequencyIndexRef,
      frequencyHz.toString(),
      limit: limit,
      filter: (profile) =>
          profile.signals.any(
            (signal) => signal.frequency == frequencyHz,
          ),
    );
  }

  // ============================================================
  // 5. INDEX SEARCH
  // ============================================================

  Future<List<RfProfile>> _searchIndex(
    DatabaseReference indexRef,
    String searchKey, {
    required int limit,
    required bool Function(RfProfile) filter,
  }) async {
    final ids = await _readIndexIds(
      indexRef,
      searchKey,
    );

    final results = <RfProfile>[];

    for (final id in ids) {
      if (results.length >= limit) break;

      final profile = await getProfile(id);

      if (profile != null && filter(profile)) {
        results.add(profile);
      }
    }

    return results;
  }

  Future<List<String>> _readIndexIds(
  DatabaseReference indexRef,
  String searchKey,
) async {
  final snapshot = await indexRef.child(searchKey).get();

  if (!snapshot.exists || snapshot.value == null) {
    return [];
  }

  final value = snapshot.value;

  if (value is List) {
    return value.map((e) => e.toString()).toList();
  }

  if (value is! Map) return [];

  final bucket = Map<dynamic, dynamic>.from(value);

  if (bucket['_chunked'] == true) {
    final chunksSnapshot = await indexRef
        .child(searchKey)
        .child('chunks')
        .get();

    if (!chunksSnapshot.exists || chunksSnapshot.value is! Map) {
      return [];
    }

    final chunks = Map<dynamic, dynamic>.from(
      chunksSnapshot.value as Map,
    );

    final keys = chunks.keys.toList()
      ..sort((a, b) => a.toString().compareTo(b.toString()));

    final ids = <String>[];

    for (final key in keys) {
      final chunk = chunks[key];

      if (chunk is List) {
        ids.addAll(chunk.map((e) => e.toString()));
      } else if (chunk is Map) {
        final values = Map<dynamic, dynamic>.from(chunk);
        final sortedValues = values.entries.toList()
          ..sort((a, b) => a.key.toString().compareTo(b.key.toString()));

        ids.addAll(
          sortedValues.map((e) => e.value.toString()),
        );
      }
    }

    return ids;
  }

  return bucket.entries
      .where((e) =>
          e.value == true ||
          e.value == 1 ||
          e.value == 'true')
      .map((e) => e.key.toString())
      .toList();
}

  // ============================================================
  // 6. IMPORT REMOTE TO USER LIBRARY
  // ============================================================

 

  Future<void> importRemote(RfProfile profile) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please log in before importing a remote.');
    }

    try {
      final reference = _savedRef
          .child(user.uid)
          .child(profile.deviceId);

      // Convert database signals into saved remote buttons.
      final Map<String, dynamic> buttons = {};

      for (int i = 0; i < profile.signals.length; i++) {
        final signal = profile.signals[i];

        final buttonId = 'button_$i';

        buttons[buttonId] = {
          'id': buttonId,
          'name': signal.key.trim().isNotEmpty
              ? signal.key
              : 'Button ${i + 1}',
          'learned': true,
          'capture_type': signal.isRaw ? 'raw' : 'decoded',
          'protocol': signal.protocol,
          'frequency': signal.frequency,
          'preset': signal.preset,
          'bit': signal.bit,
          'repeat': signal.repeat,
          'te': signal.te,
          'raw_length': signal.rawLength,
          'raw_data_length': signal.rawDataLength,
          'raw_chunk_count': signal.rawChunkCount,
          'raw_chunk_size': signal.rawChunkSize,
          'raw_data_ref': signal.rawDataRef,
          'metadata': signal.metadata,
          'source': 'database',
        };
      }

      await reference.set({
        'device_id': profile.deviceId,
        'profile_id': profile.deviceId,
        'brand': profile.brand,
        'device_name': profile.model,
        'model': profile.model,
        'category': profile.category,
        'source': 'database',
        'source_database': 'global_rf_db_staging',
        'created_at': ServerValue.timestamp,
        'imported_at': ServerValue.timestamp,
        'signal_count': profile.signals.length,
        'buttons': buttons,
      });

      // SUCCESS LOG
      await _addImportLog(
        title: 'RF Remote Imported',
        description:
            'An RF remote was successfully imported from the global database.',
        action: 'import_remote',
        status: LogStatus.success,
        profileId: profile.deviceId,
        brand: profile.brand,
        model: profile.model,
        category: profile.category,
        source: 'Global RF Database',
        buttonCount: profile.signals.length,
      );
    } catch (e) {
      // FAILURE LOG
      await _addImportLog(
        title: 'RF Import Failed',
        description:
            'Unable to import the selected RF remote. Please try again.',
        action: 'import_remote',
        status: LogStatus.failed,
        profileId: profile.deviceId,
        brand: profile.brand,
        model: profile.model,
        category: profile.category,
        source: 'Global RF Database',
        buttonCount: profile.signals.length,
      );

      rethrow;
    }
  }


  // ============================================================
  // 7. GET SAVED REMOTES
  // ============================================================

  Future<List<RfProfile>> getSavedRemotes() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please log in to view saved remotes.');
    }

    final snapshot = await _savedRef.child(user.uid).get();

    if (!snapshot.exists || snapshot.value is! Map) {
      return [];
    }

    final saved = Map<dynamic, dynamic>.from(
      snapshot.value as Map,
    );

    final results = <RfProfile>[];

    for (final entry in saved.entries) {
      if (entry.value is! Map) continue;

      results.add(
        RfProfile.fromMap(
          entry.key.toString(),
          Map<dynamic, dynamic>.from(entry.value as Map),
        ),
      );
    }

    return results;
  }

  // ============================================================
  // 8. GET ONE SAVED REMOTE
  // ============================================================

  Future<RfProfile?> getSavedRemote(String deviceId) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please log in.');
    }

    final snapshot = await _savedRef 
        .child(user.uid)
        .child(deviceId)
        .get();

    if (!snapshot.exists || snapshot.value is! Map) {
      return null;
    }

    return RfProfile.fromMap(
      deviceId,
      Map<dynamic, dynamic>.from(snapshot.value as Map),
    );
  }

    // ============================================================
  // 9. REMOVE SAVED REMOTE
  // ============================================================

  Future<void> removeSavedRemote(String deviceId) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please log in.');
    }

    final remote = await getSavedRemote(deviceId);

    await _savedRef
        .child(user.uid)
        .child(deviceId)
        .remove();

    await _addImportLog(
      title: 'RF Remote Removed',
      description:
          'An imported RF remote was removed from the user library.',
      action: 'remove_imported_remote',
      status: LogStatus.success,
      profileId: deviceId,
      brand: remote?.brand,
      model: remote?.model,
      category: remote?.category,
      source: 'User Library',
      buttonCount: remote?.signals.length,
    );
  }

  // ============================================================
  // 10. LOAD RAW SIGNAL CHUNKS
  // ============================================================

Future<List<int>> loadRawSignal(
  RfSignal signal,
) async {
  if (!signal.hasRawData) {
    throw Exception('RAW signal data is not available.');
  }

  // User-captured RAW data is stored at the database root.
  // Global catalogue RAW data remains under global_rf_db_staging.
  final DatabaseReference reference =
      signal.rawDataRef.startsWith('users/')
          ? FirebaseDatabase.instance.ref(signal.rawDataRef)
          : _rootRef.child(signal.rawDataRef);

  final snapshot = await reference.child('chunks').get();

  if (!snapshot.exists || snapshot.value == null) {
    throw Exception('RAW signal chunks not found.');
  }

  final values = <int>[];

  dynamic data = snapshot.value;

  if (data is List) {
    for (final item in data) {
      if (item is List) {
        values.addAll(item.map(_toInt));
      } else if (item is Map) {
        final map = Map<dynamic, dynamic>.from(item);
        final nested = map['data'] ?? map['values'];

        if (nested is List) {
          values.addAll(nested.map(_toInt));
        } else {
          values.add(_toInt(item));
        }
      } else {
        values.add(_toInt(item));
      }
    }
  } else if (data is Map) {
    final chunks = Map<dynamic, dynamic>.from(data);

    final keys = chunks.keys.toList()
      ..sort((a, b) =>
          a.toString().compareTo(b.toString()));

    for (final key in keys) {
      final chunk = chunks[key];

      if (chunk is List) {
        values.addAll(chunk.map(_toInt));
      } else if (chunk is Map) {
        final map = Map<dynamic, dynamic>.from(chunk);
        final nested = map['data'] ?? map['values'];

        if (nested is List) {
          values.addAll(nested.map(_toInt));
        }
      }
    }
  }

  if (signal.rawDataLength > 0 &&
      values.length != signal.rawDataLength) {
    throw Exception(
      'RAW data length mismatch. '
      'Expected ${signal.rawDataLength}, '
      'received ${values.length}.',
    );
  }

  return values;
}



  // ============================================================
  // RF DATABASE ACTIVITY LOGGING
  // ============================================================

  final LogsService _logsService = LogsService();

  Future<void> _addImportLog({
    required String title,
    required String description,
    required String action,
    required LogStatus status,
    String? profileId,
    String? brand,
    String? model,
    String? category,
    String? source,
    int? buttonCount,
  }) async {
    try {
      final uid = _auth.currentUser?.uid;
if (uid == null) return;

final logId = FirebaseDatabase.instance
    .ref('logs/$uid')
    .push()
    .key;

      if (logId == null) return;

      final log = LogEntry(
        id: logId,
        module: LogModule.subGhzRf,
        title: title,
        description: description,
        timestamp: DateTime.now(),
        status: status,
        syncStatus: LogSyncStatus.synced,
        deviceName: model,
        applianceId: profileId,
        globalProfileId: profileId,
        brand: brand,
        model: model,
        category: category,
        source: source ?? 'Global RF Database',
        action: action,
        matchType: 'Database Import',
        buttonCount: buttonCount,
        triggeredBy: 'Flutter',
      );

      await _logsService.addLog(log);
    } catch (e) {
      // Logging errors must not interrupt database operations.
    }
  }

  // ============================================================
  // 11. NORMALIZATION
  // ============================================================

  String _normalize(String value) {
    return value.trim().toLowerCase();
  }

 String _normalizeKey(String value) {
  return value
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9_-]'), '_');
}

  int _toInt(dynamic value) {
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}