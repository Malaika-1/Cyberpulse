import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../models/rfid_card.dart';

class RfidService {
  RfidService._();

  static final RfidService instance = RfidService._();

  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const String deviceId = 'esp32_CP_DEVICE';

  DatabaseReference get _root => _database.ref();

  DatabaseReference get _commandRef =>
      _root.child('commands').child(deviceId);

  DatabaseReference get _scanCommandRef =>
      _commandRef.child('scanRequested');

  DatabaseReference get scanResultRef =>
      _root.child('scanResults').child(deviceId);

  User? get currentUser => _auth.currentUser;

  String? get userId => currentUser?.uid;

  DatabaseReference get _cardsRef {
    final uid = userId;

    if (uid == null) {
      throw Exception('User is not signed in.');
    }

    return _root.child('cards').child(uid);
  }

  // ==========================================================
  // REQUEST RFID SCAN
  // ==========================================================

  Future<void> requestScan() async {
    await _scanCommandRef.set(true);
  }

  // ==========================================================
  // CANCEL RFID SCAN
  // ==========================================================

  Future<void> cancelScan() async {
    await _scanCommandRef.set(false);
  }

  // ==========================================================
  // CLEAR PREVIOUS RESULT
  // ==========================================================

  Future<void> clearScanResult() async {
    await scanResultRef.remove();
  }

  // ==========================================================
  // GET SAVED CARDS
  // ==========================================================

  Stream<List<RfidCard>> watchSavedCards() {
    return _cardsRef.onValue.map((event) {
      final value = event.snapshot.value;

      if (value == null) {
        return <RfidCard>[];
      }

      if (value is! Map) {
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

        return b.lastScannedAt.compareTo(
          a.lastScannedAt,
        );
      });

      return cards;
    });
  }

  // ==========================================================
  // GET ONE CARD
  // ==========================================================

  Future<RfidCard?> getCard(String cardId) async {
    final snapshot = await _cardsRef.child(cardId).get();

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
    final now = DateTime.now().millisecondsSinceEpoch;

    final cardRef = _cardsRef.push();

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
    final snapshot = await _cardsRef.get();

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
    final card = await getCard(cardId);

    if (card == null) {
      return;
    }

    final now = DateTime.now().millisecondsSinceEpoch;

    await _cardsRef.child(cardId).update({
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
    await _cardsRef.child(cardId).update({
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
    await _cardsRef.child(cardId).update({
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
    await _cardsRef.child(cardId).update({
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
    await _cardsRef.child(cardId).update({
      'favorite': favorite,
    });
  }

  // ==========================================================
  // DELETE CARD
  // ==========================================================

  Future<void> deleteCard(String cardId) async {
    await _cardsRef.child(cardId).remove();
  }

  // ==========================================================
  // SEARCH CARDS
  // ==========================================================

  Future<List<RfidCard>> getCards() async {
    final snapshot = await _cardsRef.get();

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

      return b.lastScannedAt.compareTo(
        a.lastScannedAt,
      );
    });

    return cards;
  }
}