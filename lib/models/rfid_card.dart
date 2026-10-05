class RfidCard {
  final String cardId;
  final String cardName;
  final String uid;
  final int uidLength;
  final String type;
  final String source;
  final String module;
  final String category;
  final String notes;
  final bool favorite;
  final int savedAt;
  final int lastScannedAt;
  final int scanCount;

  const RfidCard({
    required this.cardId,
    required this.cardName,
    required this.uid,
    required this.uidLength,
    required this.type,
    required this.source,
    required this.module,
    required this.category,
    required this.notes,
    required this.favorite,
    required this.savedAt,
    required this.lastScannedAt,
    required this.scanCount,
  });

  factory RfidCard.fromMap(
    String cardId,
    Map<dynamic, dynamic> data,
  ) {
    return RfidCard(
      cardId: cardId,
      cardName: data['cardName']?.toString() ?? 'Unnamed Card',
      uid: data['uid']?.toString() ?? '',
      uidLength: _toInt(data['uidLength']),
      type: data['type']?.toString() ?? 'Unknown',
      source: data['source']?.toString() ?? 'Unknown',
      module: data['module']?.toString() ?? 'RFID/NFC',
      category: data['category']?.toString() ?? 'Other',
      notes: data['notes']?.toString() ?? '',
      favorite: data['favorite'] == true,
      savedAt: _toInt(data['savedAt']),
      lastScannedAt: _toInt(data['lastScannedAt']),
      scanCount: _toInt(data['scanCount']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'cardName': cardName,
      'uid': uid,
      'uidLength': uidLength,
      'type': type,
      'source': source,
      'module': module,
      'category': category,
      'notes': notes,
      'favorite': favorite,
      'savedAt': savedAt,
      'lastScannedAt': lastScannedAt,
      'scanCount': scanCount,
    };
  }

  RfidCard copyWith({
    String? cardName,
    String? category,
    String? notes,
    bool? favorite,
    int? lastScannedAt,
    int? scanCount,
  }) {
    return RfidCard(
      cardId: cardId,
      cardName: cardName ?? this.cardName,
      uid: uid,
      uidLength: uidLength,
      type: type,
      source: source,
      module: module,
      category: category ?? this.category,
      notes: notes ?? this.notes,
      favorite: favorite ?? this.favorite,
      savedAt: savedAt,
      lastScannedAt: lastScannedAt ?? this.lastScannedAt,
      scanCount: scanCount ?? this.scanCount,
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}