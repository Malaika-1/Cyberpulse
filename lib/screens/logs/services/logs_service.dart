import 'package:firebase_database/firebase_database.dart';

import '../models/log_entry.dart';
import 'package:firebase_auth/firebase_auth.dart';



class LogsService {
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

String get _uid {
  final user = _auth.currentUser;
  if (user == null) {
    throw Exception('User must be signed in.');
  }
  return user.uid;
}

DatabaseReference get _logsRef =>
    _database.ref('users/$_uid/logs/$_deviceId');

  String get _deviceId => 'esp32_CP_DEVICE';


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