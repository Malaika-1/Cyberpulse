import 'package:firebase_database/firebase_database.dart';

import '../models/log_entry.dart';

class LogsService {
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  String get _deviceId => 'esp32_CP_DEVICE';

  DatabaseReference get _logsRef =>
      _database.ref('logs/$_deviceId');

  Stream<List<LogEntry>> logsStream() {
    return _logsRef.onValue.map((event) {
      final value = event.snapshot.value;

      if (value == null) {
        return <LogEntry>[];
      }

      if (value is! Map) {
        return <LogEntry>[];
      }

      final logs = <LogEntry>[];

      value.forEach((key, value) {
        if (key == null || value is! Map) return;

        try {
          logs.add(
            LogEntry.fromMap(
              key.toString(),
              value,
            ),
          );
        } catch (_) {
          // Ignore malformed Firebase entries.
        }
      });

      logs.sort(
        (a, b) => b.timestamp.compareTo(a.timestamp),
      );

      return logs;
    });
  }

  Future<void> addLog(LogEntry log) async {
    await _logsRef.child(log.id).set(log.toMap());
  }

  Future<void> deleteLog(String logId) async {
    await _logsRef.child(logId).remove();
  }

  Future<void> clearLogs() async {
    await _logsRef.remove();
  }
}