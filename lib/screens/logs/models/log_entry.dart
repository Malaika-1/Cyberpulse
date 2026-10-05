import 'package:flutter/foundation.dart';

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

class LogEntry {
  final String id;
  final LogModule module;
  final String title;
  final String description;
  final DateTime timestamp;
  final LogStatus status;
  final LogSyncStatus syncStatus;

  final String? nickname;
  final String? uid;
  final String? cardType;

  final String? frequency;
  final String? modulation;
  final String? protocol;

  final String? deviceName;
  final String? macAddress;
  final int? rssi;

  final String? triggeredBy;
  final String? referenceId;

  const LogEntry({
    required this.id,
    required this.module,
    required this.title,
    required this.description,
    required this.timestamp,
    required this.status,
    required this.syncStatus,
    this.nickname,
    this.uid,
    this.cardType,
    this.frequency,
    this.modulation,
    this.protocol,
    this.deviceName,
    this.macAddress,
    this.rssi,
    this.triggeredBy,
    this.referenceId,
  });

  // ============================================================
  // FROM FIREBASE
  // ============================================================

  factory LogEntry.fromMap(
    String id,
    Map<dynamic, dynamic> map,
  ) {
    return LogEntry(
      id: id,

      module: _moduleFromString(
        map['module']?.toString(),
      ),

      title:
          map['title']?.toString() ??
          'Unknown activity',

      description:
          map['description']?.toString() ??
          '',

      timestamp: _parseTimestamp(
        map['timestamp'],
      ),

      status: _statusFromString(
        map['status']?.toString(),
      ),

      syncStatus: _syncStatusFromString(
        map['syncStatus']?.toString(),
      ),

      nickname:
          map['nickname']?.toString(),

      uid:
          map['uid']?.toString(),

      cardType:
          map['cardType']?.toString(),

      frequency:
          map['frequency']?.toString(),

      modulation:
          map['modulation']?.toString(),

      protocol:
          map['protocol']?.toString(),

      deviceName:
          map['deviceName']?.toString(),

      macAddress:
          map['macAddress']?.toString(),

      rssi: _parseInt(
        map['rssi'],
      ),

      triggeredBy:
          map['triggeredBy']?.toString(),

      referenceId:
          map['referenceId']?.toString(),
    );
  }

  // ============================================================
  // TO FIREBASE
  // ============================================================

  Map<String, dynamic> toMap() {
    return {
      'module': module.key,
      'title': title,
      'description': description,
      'timestamp':
          timestamp.millisecondsSinceEpoch,
      'status': status.key,
      'syncStatus': syncStatus.key,

      if (nickname != null)
        'nickname': nickname,

      if (uid != null)
        'uid': uid,

      if (cardType != null)
        'cardType': cardType,

      if (frequency != null)
        'frequency': frequency,

      if (modulation != null)
        'modulation': modulation,

      if (protocol != null)
        'protocol': protocol,

      if (deviceName != null)
        'deviceName': deviceName,

      if (macAddress != null)
        'macAddress': macAddress,

      if (rssi != null)
        'rssi': rssi,

      if (triggeredBy != null)
        'triggeredBy': triggeredBy,

      if (referenceId != null)
        'referenceId': referenceId,
    };
  }

  // ============================================================
  // TIMESTAMP
  // ============================================================

  static DateTime _parseTimestamp(
    dynamic value,
  ) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(
        value,
      );
    }

    if (value is double) {
      return DateTime.fromMillisecondsSinceEpoch(
        value.toInt(),
      );
    }

    if (value is String) {
      final parsed =
          DateTime.tryParse(value);

      if (parsed != null) {
        return parsed;
      }
    }

    return DateTime.now();
  }

  // ============================================================
  // INT PARSER
  // ============================================================

  static int? _parseInt(
    dynamic value,
  ) {
    if (value is int) {
      return value;
    }

    if (value is double) {
      return value.toInt();
    }

    if (value is String) {
      return int.tryParse(value);
    }

    return null;
  }

  // ============================================================
  // MODULE PARSER
  // ============================================================

  static LogModule _moduleFromString(
    String? value,
  ) {
    switch (value) {
      case 'rfidNfc':
        return LogModule.rfidNfc;

      case 'infrared':
        return LogModule.infrared;

      case 'subGhzRf':
        return LogModule.subGhzRf;

      case 'wifiBluetooth':
        return LogModule.wifiBluetooth;

      case 'controlAction':
        return LogModule.controlAction;

      case 'securityAlert':
        return LogModule.securityAlert;

      default:
        return LogModule.securityAlert;
    }
  }

  // ============================================================
  // STATUS PARSER
  // ============================================================

  static LogStatus _statusFromString(
    String? value,
  ) {
    switch (value) {
      case 'success':
        return LogStatus.success;

      case 'failed':
        return LogStatus.failed;

      case 'queued':
        return LogStatus.queued;

      case 'info':
        return LogStatus.info;

      default:
        return LogStatus.info;
    }
  }

  // ============================================================
  // SYNC STATUS PARSER
  // ============================================================

  static LogSyncStatus _syncStatusFromString(
    String? value,
  ) {
    switch (value) {
      case 'synced':
        return LogSyncStatus.synced;

      case 'bleFallback':
        return LogSyncStatus.bleFallback;

      case 'queuedOffline':
        return LogSyncStatus.queuedOffline;

      default:
        return LogSyncStatus.synced;
    }
  }
}

// ============================================================
// LOG MODULE EXTENSION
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
        return 'Wi-Fi/BT';

      case LogModule.controlAction:
        return 'Control Actions';

      case LogModule.securityAlert:
        return 'Security Alerts';
    }
  }
}

// ============================================================
// LOG STATUS EXTENSION
// ============================================================

extension LogStatusExtension on LogStatus {
  String get key {
    switch (this) {
      case LogStatus.success:
        return 'success';

      case LogStatus.failed:
        return 'failed';

      case LogStatus.queued:
        return 'queued';

      case LogStatus.info:
        return 'info';
    }
  }
}

// ============================================================
// LOG SYNC STATUS EXTENSION
// ============================================================

extension LogSyncStatusExtension on LogSyncStatus {
  String get key {
    switch (this) {
      case LogSyncStatus.synced:
        return 'synced';

      case LogSyncStatus.bleFallback:
        return 'bleFallback';

      case LogSyncStatus.queuedOffline:
        return 'queuedOffline';
    }
  }
}