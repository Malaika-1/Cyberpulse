import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../models/rfid_card.dart';
import 'device_user_service.dart';

class RfidService {
  RfidService._();

  static final RfidService instance = RfidService._();

  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const String deviceId = 'esp32_CP_DEVICE';

  DatabaseReference get _root => _database.ref();

  User? get currentUser => _auth.currentUser;

  String? get userId => currentUser?.uid;

  String _requireSignedInUid() {
    final uid = userId;
    if (uid == null || uid.isEmpty) {
      throw Exception('User is not signed in.');
    }
    return uid;
  }

  // ==========================================================
  // USER-SPECIFIC RFID WORKSPACE
  // /users/<uid>/rfid/<deviceId>/...
  // ==========================================================

  DatabaseReference _userRfidRefFor(String uid) =>
      _root.child('users').child(uid).child('rfid').child(deviceId);

  DatabaseReference? get _userRfidRef {
    final uid = userId;
    if (uid == null || uid.isEmpty) return null;
    return _userRfidRefFor(uid);
  }

  // ==========================================================
  // USER-SPECIFIC RFID COMMANDS & RESULTS
  // ==========================================================

  DatabaseReference? get _scanCommandRef =>
      _userRfidRef?.child('scanRequested');

  DatabaseReference? get scanResultRef =>
      _userRfidRef?.child('scanResult');

  // ==========================================================
  // USER-SPECIFIC SAVED CARDS
  // /cards/<uid>
  // ==========================================================

  DatabaseReference? _cardsRefFor(String uid) =>
      _root.child('cards').child(uid);

  DatabaseReference? get _cardsRef {
    final uid = userId;
    if (uid == null || uid.isEmpty) return null;
    return _cardsRefFor(uid);
  }

  // ==========================================================
  // REQUEST RFID SCAN
  // ==========================================================

  Future<void> requestScan() async {
    final uid = _requireSignedInUid();
    await DeviceUserService.setActiveUser();
    await _userRfidRefFor(uid).child('scanRequested').set(true);
  }

  // ==========================================================
  // CANCEL RFID SCAN
  // ==========================================================

  Future<void> cancelScan() async {
    final uid = _requireSignedInUid();
    await DeviceUserService.setActiveUser();
    await _userRfidRefFor(uid).child('scanRequested').set(false);
  }

  // ==========================================================
  // CLEAR PREVIOUS RESULT
  // ==========================================================

  Future<void> clearScanResult() async {
    final ref = scanResultRef;
    if (ref == null) return;
    await ref.remove();
  }

  // ==========================================================
  // GET SAVED CARDS
  // ==========================================================

  Stream<List<RfidCard>> watchSavedCards() {
    final ref = _cardsRef;
    if (ref == null) {
      return Stream.value(<RfidCard>[]);
    }

    return ref.onValue.map((event) {
      final value = event.snapshot.value;

      if (value == null || value is! Map) {
        return <RfidCard>[];
      }

      final cards = <RfidCard>[];

      value.forEach((key, rawData) {
        if (rawData is Map) {
          cards.add(
            RfidCard.fromMap(
              key.toString(),
              rawData,
            ),
          );
        }
      });

      cards.sort((a, b) {
        if (a.favorite != b.favorite) {
          return a.favorite ? -1 : 1;
        }

        return b.lastScannedAt.compareTo(a.lastScannedAt);
      });

      return cards;
    });
  }

  // ==========================================================
  // GET ONE CARD
  // ==========================================================

  Future<RfidCard?> getCard(String cardId) async {
    final ref = _cardsRef;
    if (ref == null) return null;

    final snapshot = await ref.child(cardId).get();

    if (!snapshot.exists || snapshot.value is! Map) {
      return null;
    }

    return RfidCard.fromMap(
      cardId,
      snapshot.value as Map,
    );
  }

  // ==========================================================
  // SAVE NEW CARD
  // ==========================================================

  Future<String> saveCard({
    required String cardName,
    required String uid,
    required int uidLength,
    required String type,
    required String source,
    required String module,
    required String category,
    required String notes,
  }) async {
    final authUid = _requireSignedInUid();
    final cardsRef = _cardsRefFor(authUid)!;
    final now = DateTime.now().millisecondsSinceEpoch;

    final cardRef = cardsRef.push();

    final card = RfidCard(
      cardId: cardRef.key!,
      cardName: cardName.trim(),
      uid: uid,
      uidLength: uidLength,
      type: type,
      source: source,
      module: module,
      category: category,
      notes: notes.trim(),
      favorite: false,
      savedAt: now,
      lastScannedAt: now,
      scanCount: 1,
    );

    await cardRef.set(card.toMap());

    return card.cardId;
  }

  // ==========================================================
  // CHECK IF UID ALREADY EXISTS
  // ==========================================================

  Future<RfidCard?> findCardByUid(String uid) async {
    final ref = _cardsRef;
    if (ref == null) return null;

    final snapshot = await ref.get();

    if (!snapshot.exists || snapshot.value is! Map) {
      return null;
    }

    final data = snapshot.value as Map;

    for (final entry in data.entries) {
      final cardId = entry.key.toString();
      final rawData = entry.value;

      if (rawData is Map) {
        final card = RfidCard.fromMap(
          cardId,
          rawData,
        );

        if (card.uid.toUpperCase() == uid.toUpperCase()) {
          return card;
        }
      }
    }

    return null;
  }

  // ==========================================================
  // RECORD ANOTHER SCAN
  // ==========================================================

  Future<void> recordScan(String cardId) async {
    final authUid = _requireSignedInUid();
    final card = await getCard(cardId);

    if (card == null) {
      return;
    }

    final now = DateTime.now().millisecondsSinceEpoch;

    await _cardsRefFor(authUid)!.child(cardId).update({
      'lastScannedAt': now,
      'scanCount': card.scanCount + 1,
    });
  }

  // ==========================================================
  // RENAME CARD
  // ==========================================================

  Future<void> renameCard(
    String cardId,
    String newName,
  ) async {
    final authUid = _requireSignedInUid();
    await _cardsRefFor(authUid)!.child(cardId).update({
      'cardName': newName.trim(),
    });
  }

  // ==========================================================
  // UPDATE CATEGORY
  // ==========================================================

  Future<void> updateCategory(
    String cardId,
    String category,
  ) async {
    final authUid = _requireSignedInUid();
    await _cardsRefFor(authUid)!.child(cardId).update({
      'category': category,
    });
  }

  // ==========================================================
  // UPDATE NOTES
  // ==========================================================

  Future<void> updateNotes(
    String cardId,
    String notes,
  ) async {
    final authUid = _requireSignedInUid();
    await _cardsRefFor(authUid)!.child(cardId).update({
      'notes': notes.trim(),
    });
  }

  // ==========================================================
  // FAVORITE / UNFAVORITE
  // ==========================================================

  Future<void> setFavorite(
    String cardId,
    bool favorite,
  ) async {
    final authUid = _requireSignedInUid();
    await _cardsRefFor(authUid)!.child(cardId).update({
      'favorite': favorite,
    });
  }

  // ==========================================================
  // DELETE CARD
  // ==========================================================

  Future<void> deleteCard(String cardId) async {
    final authUid = _requireSignedInUid();
    await _cardsRefFor(authUid)!.child(cardId).remove();
  }

  // ==========================================================
  // SEARCH CARDS
  // ==========================================================

  Future<List<RfidCard>> getCards() async {
    final ref = _cardsRef;
    if (ref == null) return [];

    final snapshot = await ref.get();

    if (!snapshot.exists || snapshot.value is! Map) {
      return [];
    }

    final data = snapshot.value as Map;

    final cards = <RfidCard>[];

    data.forEach((key, value) {
      if (value is Map) {
        cards.add(
          RfidCard.fromMap(
            key.toString(),
            value,
          ),
        );
      }
    });

    cards.sort((a, b) {
      if (a.favorite != b.favorite) {
        return a.favorite ? -1 : 1;
      }

      return b.lastScannedAt.compareTo(a.lastScannedAt);
    });

    return cards;
  }
}