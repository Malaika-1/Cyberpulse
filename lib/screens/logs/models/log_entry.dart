
enum LogModule {
  rfidNfc,
  infrared,
  subGhzRf,
  wifiBluetooth,
  controlAction,
  securityAlert,
}

enum LogStatus {
  success,
  failed,
  queued,
  info,
}

enum LogSyncStatus {
  synced,
  bleFallback,
  queuedOffline,
}

// ============================================================
// MODULE EXTENSION
// ============================================================

extension LogModuleExtension on LogModule {
  String get key {
    switch (this) {
      case LogModule.rfidNfc:
        return 'rfidNfc';
      case LogModule.infrared:
        return 'infrared';
      case LogModule.subGhzRf:
        return 'subGhzRf';
      case LogModule.wifiBluetooth:
        return 'wifiBluetooth';
      case LogModule.controlAction:
        return 'controlAction';
      case LogModule.securityAlert:
        return 'securityAlert';
    }
  }

  String get label {
    switch (this) {
      case LogModule.rfidNfc:
        return 'RFID/NFC';
      case LogModule.infrared:
        return 'Infrared';
      case LogModule.subGhzRf:
        return 'Sub-GHz RF';
      case LogModule.wifiBluetooth:
        return 'Wi-Fi/Bluetooth';
      case LogModule.controlAction:
        return 'Control Action';
      case LogModule.securityAlert:
        return 'Security Alert';
    }
  }
}

// ============================================================
// STATUS EXTENSION
// ============================================================

extension LogStatusExtension on LogStatus {
  String get key => name;

  String get label {
    switch (this) {
      case LogStatus.success:
        return 'Success';
      case LogStatus.failed:
        return 'Failed';
      case LogStatus.queued:
        return 'Queued';
      case LogStatus.info:
        return 'Information';
    }
  }
}

// ============================================================
// SYNC STATUS EXTENSION
// ============================================================

extension LogSyncStatusExtension on LogSyncStatus {
  String get key => name;

  String get label {
    switch (this) {
      case LogSyncStatus.synced:
        return 'Synced';
      case LogSyncStatus.bleFallback:
        return 'BLE Fallback';
      case LogSyncStatus.queuedOffline:
        return 'Queued Offline';
    }
  }
}

// ============================================================
// LOG ENTRY MODEL
// ============================================================

class LogEntry {
  // ==========================================================
  // GENERAL INFORMATION
  // ==========================================================

  final String id;
  final LogModule module;

  final String title;
  final String description;

  final DateTime timestamp;

  final LogStatus status;
  final LogSyncStatus syncStatus;

  // ==========================================================
  // RFID / NFC
  // ==========================================================

  final String? nickname;
  final String? uid;
  final String? cardType;

  // ==========================================================
  // IR / RF TECHNICAL INFORMATION
  // ==========================================================

  final String? frequency;
  final String? modulation;
  final String? protocol;

  // Additional IR signal information
  final String? frequencyHz;
  final String? protocolId;
  final String? address;
  final String? command;
  final String? bits;
  final String? value;
  final String? timingLength;

  // ==========================================================
  // SUB-GHZ RF TECHNICAL INFORMATION
  // ==========================================================

  final String? preset;
  final int? repeat;
  final int? te;

  final int? rawLength;
  final int? rawDataLength;
  final int? rawChunkCount;
  final int? rawChunkSize;

  // ==========================================================
  // IR / RF APPLIANCE / BUTTON INFORMATION
  // ==========================================================

  final String? deviceName;
  final String? applianceId;
  final String? buttonId;
  final String? buttonName;

  // ==========================================================
  // IR / RF ACTION INFORMATION
  // ==========================================================

  final String? action;
  final String? captureType;
  final String? captureId;
  final String? requestId;

  // ==========================================================
  // DATABASE / IMPORT INFORMATION
  // ==========================================================

  final String? brand;
  final String? model;
  final String? category;

  final String? globalProfileId;
  final String? sourceFile;
  final String? source;
  final String? matchType;

  final int? buttonCount;

  // ==========================================================
  // OTHER MODULES
  // ==========================================================

  final String? macAddress;
  final String? rssi;
  final String? triggeredBy;
  final String? referenceId;

  // ==========================================================
  // CONSTRUCTOR
  // ==========================================================

  const LogEntry({
    required this.id,
    required this.module,
    required this.title,
    required this.description,
    required this.timestamp,
    required this.status,
    required this.syncStatus,

    // RFID / NFC
    this.nickname,
    this.uid,
    this.cardType,

    // General technical information
    this.frequency,
    this.modulation,
    this.protocol,
    this.frequencyHz,
    this.protocolId,
    this.address,
    this.command,
    this.bits,
    this.value,
    this.timingLength,

    // Sub-GHz RF technical information
    this.preset,
    this.repeat,
    this.te,
    this.rawLength,
    this.rawDataLength,
    this.rawChunkCount,
    this.rawChunkSize,

    // Appliance / button
    this.deviceName,
    this.applianceId,
    this.buttonId,
    this.buttonName,

    // Actions
    this.action,
    this.captureType,
    this.captureId,
    this.requestId,

    // Database / import
    this.brand,
    this.model,
    this.category,
    this.globalProfileId,
    this.sourceFile,
    this.source,
    this.matchType,
    this.buttonCount,

    // Other modules
    this.macAddress,
    this.rssi,
    this.triggeredBy,
    this.referenceId,
  });

  // ============================================================
  // FIREBASE MAP -> LOG ENTRY
  // ============================================================

  factory LogEntry.fromMap(
    String id,
    Map<dynamic, dynamic> data,
  ) {
    return LogEntry(
      id: id,

      // General
      module: _parseModule(data['module']),
      title: _nullableString(data['title']) ?? 'Activity',
      description: _nullableString(data['description']) ?? '',
      timestamp: _parseTimestamp(data['timestamp']),
      status: _parseStatus(data['status']),
      syncStatus: _parseSyncStatus(data['syncStatus']),

      // RFID / NFC
      nickname: _nullableString(data['nickname']),
      uid: _nullableString(data['uid']),
      cardType: _nullableString(data['cardType']),

      // General technical information
      frequency: _nullableString(data['frequency']),
      modulation: _nullableString(data['modulation']),
      protocol: _nullableString(data['protocol']),
      frequencyHz: _nullableString(data['frequencyHz']),
      protocolId: _nullableString(data['protocolId']),
      address: _nullableString(data['address']),
      command: _nullableString(data['command']),
      bits: _nullableString(data['bits']),
      value: _nullableString(data['value']),
      timingLength: _nullableString(data['timingLength']),

      // Sub-GHz RF technical information
      preset: _nullableString(data['preset']),
      repeat: _parseInt(data['repeat']),
      te: _parseInt(data['te']),
      rawLength: _parseInt(data['rawLength']),
      rawDataLength: _parseInt(data['rawDataLength']),
      rawChunkCount: _parseInt(data['rawChunkCount']),
      rawChunkSize: _parseInt(data['rawChunkSize']),

      // Appliance / button
      deviceName: _nullableString(data['deviceName']),
      applianceId: _nullableString(data['applianceId']),
      buttonId: _nullableString(data['buttonId']),
      buttonName: _nullableString(data['buttonName']),

      // Actions
      action: _nullableString(data['action']),
      captureType: _nullableString(data['captureType']),
      captureId: _nullableString(data['captureId']),
      requestId: _nullableString(data['requestId']),

      // Database / import
      brand: _nullableString(data['brand']),
      model: _nullableString(data['model']),
      category: _nullableString(data['category']),
      globalProfileId: _nullableString(data['globalProfileId']),
      sourceFile: _nullableString(data['sourceFile']),
      source: _nullableString(data['source']),
      matchType: _nullableString(data['matchType']),
      buttonCount: _parseInt(data['buttonCount']),

      // Other modules
      macAddress: _nullableString(data['macAddress']),
      rssi: _nullableString(data['rssi']),
      triggeredBy: _nullableString(data['triggeredBy']),
      referenceId: _nullableString(data['referenceId']),
    );
  }

  // ============================================================
  // LOG ENTRY -> FIREBASE MAP
  // ============================================================

  Map<String, dynamic> toMap() {
    return {
      // General
      'module': module.key,
      'title': title,
      'description': description,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'status': status.key,
      'syncStatus': syncStatus.key,

      // RFID / NFC
      'nickname': nickname,
      'uid': uid,
      'cardType': cardType,

      // General technical information
      'frequency': frequency,
      'modulation': modulation,
      'protocol': protocol,
      'frequencyHz': frequencyHz,
      'protocolId': protocolId,
      'address': address,
      'command': command,
      'bits': bits,
      'value': value,
      'timingLength': timingLength,

      // Sub-GHz RF technical information
      'preset': preset,
      'repeat': repeat,
      'te': te,
      'rawLength': rawLength,
      'rawDataLength': rawDataLength,
      'rawChunkCount': rawChunkCount,
      'rawChunkSize': rawChunkSize,

      // Appliance / button
      'deviceName': deviceName,
      'applianceId': applianceId,
      'buttonId': buttonId,
      'buttonName': buttonName,

      // Actions
      'action': action,
      'captureType': captureType,
      'captureId': captureId,
      'requestId': requestId,

      // Database / import
      'brand': brand,
      'model': model,
      'category': category,
      'globalProfileId': globalProfileId,
      'sourceFile': sourceFile,
      'source': source,
      'matchType': matchType,
      'buttonCount': buttonCount,

      // Other modules
      'macAddress': macAddress,
      'rssi': rssi,
      'triggeredBy': triggeredBy,
      'referenceId': referenceId,
    };
  }

  // ============================================================
  // HELPER: NULLABLE STRING
  // ============================================================

  static String? _nullableString(dynamic value) {
    if (value == null) return null;

    final result = value.toString().trim();

    if (result.isEmpty) return null;

    return result;
  }

  // ============================================================
  // HELPER: INTEGER
  // ============================================================

  static int? _parseInt(dynamic value) {
    if (value == null) return null;

    if (value is int) return value;

    if (value is double) return value.toInt();

    return int.tryParse(value.toString());
  }

  // ============================================================
  // PARSE MODULE
  // ============================================================

  static LogModule _parseModule(dynamic value) {
    final key = value?.toString().toLowerCase() ?? '';

    switch (key) {
      case 'rfidnfc':
      case 'rfid':
      case 'nfc':
        return LogModule.rfidNfc;

      case 'infrared':
      case 'ir':
        return LogModule.infrared;

      case 'subghzrf':
      case 'subghz':
      case 'rf':
        return LogModule.subGhzRf;

      case 'wifibluetooth':
      case 'wifi':
      case 'bluetooth':
        return LogModule.wifiBluetooth;

      case 'controlaction':
        return LogModule.controlAction;

      case 'securityalert':
        return LogModule.securityAlert;

      default:
        return LogModule.controlAction;
    }
  }

  // ============================================================
  // PARSE STATUS
  // ============================================================

  static LogStatus _parseStatus(dynamic value) {
    final key = value?.toString().toLowerCase() ?? '';

    switch (key) {
      case 'success':
      case 'successful':
      case 'completed':
      case 'captured':
      case 'replayed':
      case 'ok':
        return LogStatus.success;

      case 'failed':
      case 'failure':
      case 'error':
      case 'timeout':
      case 'not_found':
      case 'capture_not_found':
      case 'device_busy':
        return LogStatus.failed;

      case 'queued':
      case 'pending':
        return LogStatus.queued;

      default:
        return LogStatus.info;
    }
  }

  // ============================================================
  // PARSE SYNC STATUS
  // ============================================================

  static LogSyncStatus _parseSyncStatus(dynamic value) {
    final key = value?.toString().toLowerCase() ?? '';

    switch (key) {
      case 'blefallback':
        return LogSyncStatus.bleFallback;

      case 'queuedoffline':
        return LogSyncStatus.queuedOffline;

      default:
        return LogSyncStatus.synced;
    }
  }

  // ============================================================
  // PARSE TIMESTAMP
  // ============================================================

  static DateTime _parseTimestamp(dynamic value) {
    if (value is int) {
      return _dateFromNumber(value);
    }

    if (value is double) {
      return _dateFromNumber(value.toInt());
    }

    if (value is String) {
      final numeric = int.tryParse(value);

      if (numeric != null) {
        return _dateFromNumber(numeric);
      }

      final parsed = DateTime.tryParse(value);

      if (parsed != null) {
        return parsed;
      }
    }

    return DateTime.now();
  }

  // ============================================================
  // SUPPORT UNIX SECONDS AND MILLISECONDS
  // ============================================================

  static DateTime _dateFromNumber(int value) {
    final milliseconds =
        value < 1000000000000 ? value * 1000 : value;

    return DateTime.fromMillisecondsSinceEpoch(milliseconds);
  }
}
