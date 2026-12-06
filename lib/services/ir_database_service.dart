
import 'package:firebase_database/firebase_database.dart';

import '../models/ir_remote_profile.dart';

class IrDatabaseService {
  final DatabaseReference _rootRef;

  late final DatabaseReference _profilesRef;
  late final DatabaseReference _parsedIndexRef;
  late final DatabaseReference _rawIndexRef;

  IrDatabaseService({FirebaseDatabase? database})
      : _rootRef = (database ?? FirebaseDatabase.instance)
            .ref('global_ir_db_staging') {
    _profilesRef = _rootRef.child('profiles');
    _parsedIndexRef = _rootRef.child('parsed_index');
    _rawIndexRef = _rootRef.child('raw_index');
  }

  // ============================================================
  // 1. SEARCH PROFILES
  // ============================================================

  Future<List<IrRemoteProfile>> searchProfiles({
    String? category,
    String? brand,
    String? model,
  }) async {
    final categoryValue = _clean(category);
    final brandValue = _clean(brand);
    final modelValue = _clean(model);

    if (categoryValue.isEmpty &&
        brandValue.isEmpty &&
        modelValue.isEmpty) {
      throw ArgumentError(
        'Provide at least one search filter: category, brand or model.',
      );
    }

    // Firebase Realtime Database supports one ordered field
    // per query. Use the most useful supplied field to retrieve
    // candidates, then apply the other filters locally.
    late final String queryField;
    late final String queryValue;

    if (categoryValue.isNotEmpty) {
      queryField = 'category';
      queryValue = categoryValue;
    } else if (brandValue.isNotEmpty) {
      queryField = 'brand';
      queryValue = brandValue;
    } else {
      queryField = 'model';
      queryValue = modelValue;
    }

    final candidateProfiles = await _fetchByPrefix(
      field: queryField,
      value: queryValue,
    );

    final results = <IrRemoteProfile>[];

    for (final entry in candidateProfiles.entries) {
      final data = entry.value;

      final profileCategory = _normalizeText(data['category']);
      final profileBrand = _normalizeText(data['brand']);
      final profileModel = _normalizeText(data['model']);

      // Apply all requested filters locally.
      if (categoryValue.isNotEmpty &&
          !profileCategory.contains(
            _normalizeText(categoryValue),
          )) {
        continue;
      }

      if (brandValue.isNotEmpty &&
          !profileBrand.contains(
            _normalizeText(brandValue),
          )) {
        continue;
      }

      if (modelValue.isNotEmpty &&
          !profileModel.contains(
            _normalizeText(modelValue),
          )) {
        continue;
      }

      results.add(
        IrRemoteProfile.fromMap(
          entry.key,
          data,
        ),
      );
    }

    results.sort((a, b) {
      final brandComparison =
          a.brand.toLowerCase().compareTo(
                b.brand.toLowerCase(),
              );

      if (brandComparison != 0) {
        return brandComparison;
      }

      return a.model.toLowerCase().compareTo(
            b.model.toLowerCase(),
          );
    });

    return results;
  }

  // ============================================================
  // 2. FETCH PREFIX MATCHING PROFILES
  // ============================================================

  Future<Map<String, Map<dynamic, dynamic>>> _fetchByPrefix({
    required String field,
    required String value,
  }) async {
    final prefixes = _searchPrefixes(value);

    final snapshots = await Future.wait(
      prefixes.map((prefix) {
        return _profilesRef
            .orderByChild(field)
            .startAt(prefix)
            .endAt('$prefix\uf8ff')
            .get();
      }),
    );

    // Merge results and remove duplicate profiles.
    final merged = <String, Map<dynamic, dynamic>>{};

    for (final snapshot in snapshots) {
      if (!snapshot.exists || snapshot.value is! Map) {
        continue;
      }

      final profiles = Map<dynamic, dynamic>.from(
        snapshot.value as Map,
      );

      profiles.forEach((key, value) {
        if (value is! Map) return;

        merged[key.toString()] =
            Map<dynamic, dynamic>.from(value);
      });
    }

    return merged;
  }

  // ============================================================
  // 3. SEARCH CASE VARIANTS
  // ============================================================

  List<String> _searchPrefixes(String value) {
    final cleaned = value.trim();

    if (cleaned.isEmpty) return [];

    final lower = cleaned.toLowerCase();
    final upper = cleaned.toUpperCase();

    final capitalized = lower.isEmpty
        ? lower
        : '${lower[0].toUpperCase()}${lower.substring(1)}';

    return {
      cleaned,
      lower,
      upper,
      capitalized,
    }.where((item) => item.isNotEmpty).toList();
  }

  // ============================================================
  // 4. GET ONE COMPLETE PROFILE
  // ============================================================

  Future<IrRemoteProfile?> getProfile(String profileId) async {
    if (profileId.trim().isEmpty) return null;

    final snapshot = await _profilesRef.child(profileId).get();

    if (!snapshot.exists || snapshot.value is! Map) {
      return null;
    }

    final data = Map<dynamic, dynamic>.from(
      snapshot.value as Map,
    );

    return IrRemoteProfile.fromMap(profileId, data);
  }

  // ============================================================
  // 5. GET MULTIPLE PROFILES BY IDS
  // ============================================================

  Future<List<IrRemoteProfile>> getProfilesByIds(
    List<String> profileIds,
  ) async {
    final uniqueIds = profileIds.toSet().toList();

    final results = await Future.wait(
      uniqueIds.map(getProfile),
    );

    return results.whereType<IrRemoteProfile>().toList();
  }

  // ============================================================
  // 6. PARSED IR AUTO-DETECTION
  // ============================================================

  Future<List<IrRemoteProfile>> findParsedCandidates({
    required String protocol,
    required String address,
    required String command,
  }) async {
    final normalizedProtocol =
        _normalizeProtocol(protocol);

    final normalizedAddress =
        _normalizeSignal(address);

    final normalizedCommand =
        _normalizeSignal(command);

    if (normalizedProtocol.isEmpty ||
        normalizedAddress.isEmpty ||
        normalizedCommand.isEmpty) {
      return [];
    }

    // Must match the index-builder key format:
    // PROTOCOL|ADDRESS|COMMAND
    final key =
        '$normalizedProtocol|'
        '$normalizedAddress|'
        '$normalizedCommand';

    final ids = await _readCandidateIds(
      _parsedIndexRef.child(key),
    );

    return getProfilesByIds(ids);
  }

  // ============================================================
  // 7. RAW IR AUTO-DETECTION
  // ============================================================

  Future<List<IrRemoteProfile>> findRawCandidates({
    required int frequency,
    required int timingLength,
  }) async {
    if (frequency <= 0 || timingLength <= 0) {
      return [];
    }

    // IMPORTANT:
    // The global database raw index uses frequency in Hz.
    // Example: 38 kHz must be passed as 38000.
    //
    // The ESP32 raw replay function still uses kHz.
    // Do not change its replay frequency because of this method.

    final key = '$frequency|$timingLength';

    final ids = await _readCandidateIds(
      _rawIndexRef.child(key),
    );

    return getProfilesByIds(ids);
  }

  // ============================================================
  // 8. READ PROFILE IDS FROM AN INDEX ENTRY
  // ============================================================

  Future<List<String>> _readCandidateIds(
    DatabaseReference reference,
  ) async {
    final snapshot = await reference.get();

    if (!snapshot.exists || snapshot.value is! Map) {
      return [];
    }

    final data = Map<dynamic, dynamic>.from(
      snapshot.value as Map,
    );

    final ids = <String>[];

    data.forEach((key, value) {
      if (value == true ||
          value == 1 ||
          value == 'true') {
        ids.add(key.toString());
      }
    });

    return ids;
  }

  // ============================================================
  // 9. NORMALIZATION
  // ============================================================

  String _clean(dynamic value) {
    return value?.toString().trim() ?? '';
  }

  String _normalizeText(dynamic value) {
    return _clean(value)
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .join(' ');
  }

  String _normalizeSignal(String value) {
    return value
        .trim()
        .toUpperCase()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .join(' ');
  }

  String _normalizeProtocol(String value) {
    return value.trim().toUpperCase();
  }
}
