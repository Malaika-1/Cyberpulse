import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'security_event_details_screen.dart';

class SecurityEventsScreen extends StatefulWidget {
  final bool isStudentResearcher;

  const SecurityEventsScreen({
    super.key,
    required this.isStudentResearcher,
  });

  @override
  State<SecurityEventsScreen> createState() =>
      _SecurityEventsScreenState();
}

class _SecurityEventsScreenState extends State<SecurityEventsScreen> {
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  StreamSubscription<DatabaseEvent>? _anomaliesSubscription;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final List<Map<String, dynamic>> _events = [];
  final Set<String> _selectedIds = {};

  String _moduleFilter = 'All Modules';
  String _severityFilter = 'All Severity';

  bool _loading = true;
  bool _acknowledgingAll = false;
  bool _selectionMode = false;
  bool _deletingBulk = false;

  bool get _isStudentRole => widget.isStudentResearcher;

  ThemeData get _theme => Theme.of(context);
  ColorScheme get _colors => _theme.colorScheme;
  bool get _isDark => _theme.brightness == Brightness.dark;
  Color get _background => _theme.scaffoldBackgroundColor;
  Color get _card => _colors.surface;
  Color get _text => _colors.onSurface;
  Color get _muted => _colors.onSurface.withValues(alpha: 0.62);
  Color get _border => _colors.onSurface.withValues(
        alpha: _isDark ? 0.12 : 0.10,
      );
  Color get _accent => _colors.primary;
  Color get _success =>
      _isDark ? const Color(0xFF00D68F) : const Color(0xFF00875A);
  Color get _danger => _colors.error;
  Color get _warning =>
      _isDark ? const Color(0xFFFFB020) : const Color(0xFFB77900);

DatabaseReference? _anomaliesRef() {
  final uid = _auth.currentUser?.uid;
  if (uid == null) return null;
  return _database.ref('users/$uid/anomalies');
}
  @override
  void initState() {
    super.initState();
    _listenToAnomalies();
  }

  @override
  void dispose() {
    _anomaliesSubscription?.cancel();
    super.dispose();
  }

  // ============================================================
  // FIREBASE LISTENER
  // ============================================================

  void _listenToAnomalies() {
    _anomaliesSubscription?.cancel();

    final ref = _anomaliesRef();
if (ref == null) {
  if (mounted) {
    setState(() {
      _events.clear();
      _loading = false;
    });
  }
  return;
}

_anomaliesSubscription = ref.onValue.listen(
      (DatabaseEvent event) {
        final List<Map<String, dynamic>> loadedEvents = [];

        final value = event.snapshot.value;

        if (value is Map) {
          value.forEach((key, rawValue) {
            if (rawValue is Map) {
              final Map<String, dynamic> eventData =
                  Map<String, dynamic>.from(rawValue);

              eventData['eventId'] ??= key.toString();

              loadedEvents.add(eventData);
            }
          });
        }

        loadedEvents.sort((a, b) {
          final aTime = _timestampMillis(a['timestamp']);
          final bTime = _timestampMillis(b['timestamp']);
          return bTime.compareTo(aTime);
        });

        if (!mounted) return;

        final validIds = loadedEvents
            .map((e) => e['eventId']?.toString() ?? '')
            .where((id) => id.isNotEmpty)
            .toSet();

        setState(() {
          _events
            ..clear()
            ..addAll(loadedEvents);

          _selectedIds.removeWhere((id) => !validIds.contains(id));
          if (_selectedIds.isEmpty) {
            _selectionMode = false;
          }

          _loading = false;
        });
      },
      onError: (_) {
        if (!mounted) return;

        setState(() {
          _loading = false;
        });

        _showSnackBar(
          'Unable to load security events.',
          isError: true,
        );
      },
    );
  }

  // ============================================================
  // HELPERS
  // ============================================================

  int _timestampMillis(dynamic timestamp) {
    if (timestamp == null) return 0;

    int? rawInt;
    if (timestamp is int) {
      rawInt = timestamp;
    } else if (timestamp is double) {
      rawInt = timestamp.toInt();
    } else {
      rawInt = int.tryParse(timestamp.toString());
    }

    if (rawInt != null) {
      if (rawInt > 0 && rawInt < 100000000000) {
        return rawInt * 1000;
      }
      return rawInt;
    }

    final date = DateTime.tryParse(timestamp.toString());
    return date?.millisecondsSinceEpoch ?? 0;
  }

  String _displayModule(dynamic value) {
    final module = value?.toString().trim();

    if (module == null || module.isEmpty) {
      return 'Unknown Module';
    }

    final lower = module.toLowerCase();

    if (lower.contains('rfid') || lower.contains('nfc')) {
      return 'RFID/NFC';
    }

    if (lower.contains('infrared') || lower == 'ir') {
      return 'Infrared';
    }

    if (lower.contains('sub-ghz') ||
        lower.contains('sub ghz') ||
        lower.contains('subghz') ||
        lower == 'rf') {
      return 'Sub-GHz RF';
    }

    if (lower.contains('wi-fi') ||
        lower.contains('wifi') ||
        lower.contains('bluetooth')) {
      return 'Wi-Fi/Bluetooth';
    }

    return module;
  }

  String _displaySeverity(dynamic value) {
    final severity = value?.toString().toLowerCase().trim();

    switch (severity) {
      case 'critical':
        return 'Critical';

      case 'high':
        return 'High';

      case 'medium':
        return 'Medium';

      case 'low':
        return 'Low';

      case 'info':
      case 'informational':
        return 'Info';

      default:
        return 'Info';
    }
  }

  String _displayType(dynamic value) {
    final type = value?.toString().trim();

    if (type == null || type.isEmpty) {
      return 'Security Event';
    }

    switch (type.toLowerCase()) {
      case 'rfid_unexpected_activity':
      case 'rfid_unexpected_tag':
        return 'Unexpected RFID/NFC Tag';

      case 'ir_unexpected_signal':
      case 'infrared_unexpected_activity':
        return 'Unexpected Infrared Signal';

      case 'rf_unexpected_transmission':
      case 'rf_unexpected_activity':
      case 'subghz_unexpected_activity':
        return 'Unexpected Sub-GHz RF Burst';

      case 'wifi_unexpected_activity':
        return 'Unexpected Wi-Fi Activity';

      case 'bluetooth_unexpected_activity':
        return 'Unexpected Bluetooth Activity';

      default:
        return _humanize(type);
    }
  }

  String _humanize(String value) {
    return value
        .replaceAll('_', ' ')
        .replaceAll('-', ' ')
        .split(' ')
        .where((word) => word.isNotEmpty)
        .map(
          (word) =>
              '${word[0].toUpperCase()}'
              '${word.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  IconData _eventIcon(String module) {
    final lower = module.toLowerCase();

    if (lower.contains('rfid') || lower.contains('nfc')) {
      return Icons.contactless;
    }

    if (lower.contains('infrared') || lower == 'ir') {
      return Icons.settings_remote_outlined;
    }

    if (lower.contains('sub-ghz') ||
        lower.contains('sub ghz') ||
        lower.contains('subghz') ||
        lower == 'rf') {
      return Icons.cell_tower;
    }

    if (lower.contains('wi-fi') ||
        lower.contains('wifi') ||
        lower.contains('bluetooth')) {
      return Icons.wifi_tethering;
    }

    return Icons.security;
  }

  Color _severityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'critical':
      case 'high':
        return _danger;

      case 'medium':
        return _warning;

      case 'low':
        return _success;

      default:
        return _accent;
    }
  }

  String _formatTimestamp(dynamic timestamp) {
    final millis = _timestampMillis(timestamp);

    if (millis <= 0) {
      return 'Unknown time';
    }

    final date = DateTime.fromMillisecondsSinceEpoch(millis);

    return DateFormat('dd MMM yyyy • hh:mm a').format(date);
  }

  String _safeDescription(Map<String, dynamic> event) {
    final module = _displayModule(event['module']);

    return 'Security activity was detected '
        'in the $module module. '
        'Technical details are restricted '
        'to Student / Researcher accounts.';
  }

  bool _isAcknowledged(Map<String, dynamic> event) {
    final value = event['acknowledged'];

    if (value is bool) {
      return value;
    }

    return value?.toString().toLowerCase() == 'true';
  }

  // ============================================================
  // FILTERS
  // ============================================================

  List<String> get _availableModules {
    final modules = <String>{
      'RFID/NFC',
      'Infrared',
      'Sub-GHz RF',
    };

    for (final event in _events) {
      modules.add(_displayModule(event['module']));
    }

    final result = modules.toList()..sort();

    return [
      'All Modules',
      ...result,
    ];
  }

  List<Map<String, dynamic>> get _filteredEvents {
    return _events.where((event) {
      final module = _displayModule(event['module']);
      final severity = _displaySeverity(event['severity']);

      final moduleMatches =
          _moduleFilter == 'All Modules' || module == _moduleFilter;

      final severityMatches =
          _severityFilter == 'All Severity' || severity == _severityFilter;

      return moduleMatches && severityMatches;
    }).toList();
  }

  // ============================================================
  // SELECTION HELPERS
  // ============================================================

  void _enterSelectionMode([String? initialEventId]) {
    if (!_isStudentRole) return;

    setState(() {
      _selectionMode = true;
      if (initialEventId != null && initialEventId.isNotEmpty) {
        _selectedIds.add(initialEventId);
      }
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelection(String eventId) {
    if (eventId.isEmpty) return;

    setState(() {
      if (_selectedIds.contains(eventId)) {
        _selectedIds.remove(eventId);
        if (_selectedIds.isEmpty) {
          _selectionMode = false;
        }
      } else {
        _selectedIds.add(eventId);
      }
    });
  }

  void _toggleSelectAllVisible(List<Map<String, dynamic>> visibleEvents) {
    final visibleIds = visibleEvents
        .map((e) => e['eventId']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();

    final allSelected = visibleIds.isNotEmpty &&
        visibleIds.every((id) => _selectedIds.contains(id));

    setState(() {
      if (allSelected) {
        _selectedIds.removeAll(visibleIds);
        if (_selectedIds.isEmpty) {
          _selectionMode = false;
        }
      } else {
        _selectionMode = true;
        _selectedIds.addAll(visibleIds);
      }
    });
  }

  // ============================================================
  // ACKNOWLEDGE
  // ============================================================

  Future<void> _acknowledgeEvent(
    Map<String, dynamic> event,
  ) async {
    if (!_isStudentRole) return;

    final eventId = event['eventId']?.toString();

    if (eventId == null || eventId.isEmpty) {
      _showSnackBar(
        'Unable to identify this alert.',
        isError: true,
      );
      return;
    }

    try {
     final ref = _anomaliesRef();
if (ref == null) return;
await ref.child(eventId).update({
  'acknowledged': true,
  'requiresInvestigation': false,
});
      if (!mounted) return;

      _showSnackBar('Alert acknowledged.');
    } catch (_) {
      if (!mounted) return;

      _showSnackBar(
        'Unable to acknowledge alert.',
        isError: true,
      );
    }
  }

  Future<void> _acknowledgeAllUnseen() async {
    if (!_isStudentRole || _acknowledgingAll) return;

    final unseen =
        _events.where((e) => !_isAcknowledged(e)).toList();

    if (unseen.isEmpty) return;

    try {
      setState(() {
        _acknowledgingAll = true;
      });

      final updates = <String, Object?>{};
      for (final event in unseen) {
        final id = event['eventId']?.toString();
        if (id != null && id.isNotEmpty) {
          updates['$id/acknowledged'] = true;
          updates['$id/requiresInvestigation'] = false;
        }
      }

    if (updates.isNotEmpty) {
        final ref = _anomaliesRef();
        if (ref == null) {
          if (mounted) {
            setState(() {
              _acknowledgingAll = false;
            });
          }
          return;
        }
        await ref.update(updates);
      }} catch (_) {
      if (!mounted) return;

      setState(() {
        _acknowledgingAll = false;
      });

      _showSnackBar(
        'Unable to acknowledge alerts.',
        isError: true,
      );
    }
  }

  // ============================================================
  // SINGLE & BULK DELETE
  // ============================================================

  Future<void> _deleteEvent(
    Map<String, dynamic> event,
  ) async {
    if (!_isStudentRole) return;

    final eventId = event['eventId']?.toString();

    if (eventId == null || eventId.isEmpty) {
      _showSnackBar(
        'Unable to identify this alert.',
        isError: true,
      );
      return;
    }

    final confirmed = await _showDeleteConfirmation(event);

    if (!confirmed || !mounted) {
      return;
    }

    try {
      final ref = _anomaliesRef();
if (ref == null) return;
await ref.child(eventId).remove();

      if (!mounted) return;

      Navigator.of(context).pop();

      _showSnackBar('Security alert deleted.');
    } catch (_) {
      if (!mounted) return;

      _showSnackBar(
        'Unable to delete alert.',
        isError: true,
      );
    }
  }

  Future<void> _deleteSelectedEvents() async {
    if (!_isStudentRole || _selectedIds.isEmpty || _deletingBulk) return;

    final idsToDelete = _selectedIds.toList();
    final count = idsToDelete.length;

    final confirmed = await _showBulkDeleteConfirmation(
      title: 'Delete $count Selected ${count == 1 ? 'Alert' : 'Alerts'}?',
      summary: '$count selected security ${count == 1 ? 'event' : 'events'}',
      description:
          'The selected alerts will be permanently removed from the CyberPulse security log.',
      buttonLabel: 'Delete Selected ($count)',
    );

    if (!confirmed || !mounted) return;

    try {
      setState(() {
        _deletingBulk = true;
      });

      final updates = <String, Object?>{};
      for (final id in idsToDelete) {
        updates[id] = null;
      }

     final ref = _anomaliesRef();
if (ref == null) return;
await ref.update(updates);

      if (!mounted) return;

      setState(() {
        _deletingBulk = false;
        _selectedIds.clear();
        _selectionMode = false;
      });

      _showSnackBar(
        '$count security ${count == 1 ? 'alert' : 'alerts'} deleted.',
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _deletingBulk = false;
      });

      _showSnackBar(
        'Unable to delete selected alerts.',
        isError: true,
      );
    }
  }

  Future<void> _deleteAllEvents() async {
    if (!_isStudentRole || _events.isEmpty || _deletingBulk) return;

    final totalCount = _events.length;

    final confirmed = await _showBulkDeleteConfirmation(
      title: 'Delete All Security Alerts?',
      summary: 'All $totalCount recorded security ${totalCount == 1 ? 'event' : 'events'}',
      description:
          'This will clear the entire CyberPulse anomaly log permanently and cannot be undone.',
      buttonLabel: 'Delete All ($totalCount)',
    );

    if (!confirmed || !mounted) return;

    try {
      setState(() {
        _deletingBulk = true;
      });

      final ref = _anomaliesRef();
if (ref == null) return;
await ref.remove();

      if (!mounted) return;

      setState(() {
        _deletingBulk = false;
        _selectedIds.clear();
        _selectionMode = false;
      });

      _showSnackBar('All security alerts deleted.');
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _deletingBulk = false;
      });

      _showSnackBar(
        'Unable to delete all alerts.',
        isError: true,
      );
    }
  }

  Future<bool> _showBulkDeleteConfirmation({
    required String title,
    required String summary,
    required String description,
    required String buttonLabel,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        final colors = Theme.of(sheetContext).colorScheme;

        return Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(26),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.onSurface.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: colors.error.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.delete_sweep_outlined,
                        color: colors.error,
                        size: 25,
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.onSurface.withValues(alpha: 0.035),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: colors.onSurface.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Target Scope',
                        style: TextStyle(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        summary,
                        style: TextStyle(
                          color: colors.error,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: colors.error,
                      size: 20,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        description,
                        style: TextStyle(
                          color: colors.onSurface.withValues(alpha: 0.68),
                          fontSize: 12,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(sheetContext).pop(false);
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          Navigator.of(sheetContext).pop(true);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.error,
                          foregroundColor: colors.onError,
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(buttonLabel),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    return result ?? false;
  }

  Future<bool> _showDeleteConfirmation(
    Map<String, dynamic> event,
  ) async {
    final severity = _displaySeverity(event['severity']);
    final module = _displayModule(event['module']);

    final result = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        final colors = Theme.of(sheetContext).colorScheme;

        return Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(26),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.onSurface.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: colors.error.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.delete_outline,
                        color: colors.error,
                        size: 25,
                      ),
                    ),
                    const SizedBox(width: 13),
                    const Expanded(
                      child: Text(
                        'Delete Security Alert?',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.onSurface.withValues(alpha: 0.035),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: colors.onSurface.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Alert Summary',
                        style: TextStyle(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _displayType(event['type']),
                        style: TextStyle(
                          color: colors.onSurface.withValues(alpha: 0.70),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$module • $severity',
                        style: TextStyle(
                          color: colors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: colors.error,
                      size: 20,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'This action permanently removes '
                        'the alert from the CyberPulse '
                        'security log and cannot be undone.',
                        style: TextStyle(
                          color: colors.onSurface.withValues(alpha: 0.68),
                          fontSize: 12,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(sheetContext).pop(false);
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          Navigator.of(sheetContext).pop(true);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.error,
                          foregroundColor: colors.onError,
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Delete Alert'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    return result ?? false;
  }

  // ============================================================
  // SNACKBAR
  // ============================================================

  void _showSnackBar(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline
                    : Icons.check_circle_outline,
                color: Colors.white,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredEvents;

    return PopScope(
      canPop: !_selectionMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectionMode) {
          _exitSelectionMode();
        }
      },
      child: Scaffold(
        backgroundColor: _background,
        appBar: _buildAppBar(filtered),
        bottomNavigationBar:
            (_isStudentRole && _selectionMode && _selectedIds.isNotEmpty)
                ? _buildSelectionBottomBar()
                : null,
        body: RefreshIndicator(
          onRefresh: () async {
            await Future<void>.delayed(
              const Duration(milliseconds: 500),
            );
          },
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _buildBody(filtered),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(List<Map<String, dynamic>> filtered) {
    if (_isStudentRole && _selectionMode) {
      final allVisibleSelected = filtered.isNotEmpty &&
          filtered.every(
            (e) => _selectedIds.contains(e['eventId']?.toString() ?? ''),
          );

      return AppBar(
        backgroundColor: _background,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Cancel selection',
          icon: const Icon(Icons.close),
          onPressed: _exitSelectionMode,
        ),
        title: Text(
          '${_selectedIds.length} Selected',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          if (filtered.isNotEmpty)
            TextButton(
              onPressed: () => _toggleSelectAllVisible(filtered),
              child: Text(
                allVisibleSelected ? 'Deselect All' : 'Select All',
                style: TextStyle(
                  color: _accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      );
    }

    return AppBar(
      backgroundColor: _background,
      elevation: 0,
      title: const Text(
        'Security Events',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      actions: [
        if (_isStudentRole && _events.isNotEmpty) ...[
          IconButton(
            tooltip: 'Select alerts to delete',
            icon: const Icon(Icons.checklist_rounded),
            onPressed: () => _enterSelectionMode(),
          ),
          PopupMenuButton<String>(
            tooltip: 'Manage alerts',
            icon: const Icon(Icons.more_vert),
            color: _card,
            onSelected: (value) {
              if (value == 'select') {
                _enterSelectionMode();
              } else if (value == 'delete_all') {
                _deleteAllEvents();
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem<String>(
                value: 'select',
                child: Row(
                  children: [
                    Icon(Icons.check_box_outlined, size: 19),
                    SizedBox(width: 10),
                    Text('Select to Delete'),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'delete_all',
                child: Row(
                  children: [
                    Icon(Icons.delete_sweep_outlined, size: 19, color: _danger),
                    const SizedBox(width: 10),
                    Text(
                      'Delete All Alerts',
                      style: TextStyle(
                        color: _danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ] else if (_isStudentRole)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _accent.withValues(alpha: 0.20),
                  ),
                ),
                child: Text(
                  'Research Mode',
                  style: TextStyle(
                    color: _accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSelectionBottomBar() {
    final count = _selectedIds.length;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: _card,
        border: Border(
          top: BorderSide(color: _border),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _deletingBulk ? null : _exitSelectionMode,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: _deletingBulk ? null : _deleteSelectedEvents,
                icon: _deletingBulk
                    ? SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _colors.onError,
                        ),
                      )
                    : const Icon(Icons.delete_outline),
                label: Text(
                  'Delete Selected ($count)',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _danger,
                  foregroundColor: _colors.onError,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(List<Map<String, dynamic>> filtered) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _buildHeader(),
        const SizedBox(height: 18),
        _buildStats(),
        const SizedBox(height: 18),
        _buildFilters(),
        const SizedBox(height: 18),
        if (filtered.isEmpty)
          _buildEmptyState()
        else
          ...filtered.map(_buildEventCard),
      ],
    );
  }

  Widget _buildHeader() {
    final hasUnseen = _events.any((e) => !_isAcknowledged(e));

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Security Monitoring',
                style: TextStyle(
                  color: _text,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _isStudentRole
                    ? 'Review, acknowledge, and manage detected security events.'
                    : 'Review security activity detected by CyberPulse.',
                style: TextStyle(
                  color: _muted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        if (_isStudentRole && hasUnseen && !_selectionMode) ...[
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed:
                _acknowledgingAll ? null : _acknowledgeAllUnseen,
            icon: _acknowledgingAll
                ? SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _accent,
                    ),
                  )
                : Icon(
                    Icons.done_all_rounded,
                    size: 18,
                    color: _accent,
                  ),
            label: Text(
              'Mark All Seen',
              style: TextStyle(
                color: _accent,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStats() {
    final total = _events.length;

    final unacknowledged =
        _events.where((event) => !_isAcknowledged(event)).length;

    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            icon: Icons.security,
            title: 'Total Events',
            value: total.toString(),
            color: _accent,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            icon: Icons.notifications_active_outlined,
            title: 'Unacknowledged',
            value: unacknowledged.toString(),
            color: unacknowledged > 0 ? _warning : _success,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: TextStyle(
                    color: _text,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Row(
      children: [
        Expanded(
          child: _buildDropdown(
            value: _moduleFilter,
            items: _availableModules,
            icon: Icons.memory_outlined,
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                _moduleFilter = value;
              });
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildDropdown(
            value: _severityFilter,
            items: const [
              'All Severity',
              'Critical',
              'High',
              'Medium',
              'Low',
              'Info',
            ],
            icon: Icons.filter_list,
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                _severityFilter = value;
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required IconData icon,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.contains(value) ? value : items.first,
          isExpanded: true,
          icon: Icon(Icons.keyboard_arrow_down, color: _muted),
          dropdownColor: _card,
          style: TextStyle(color: _text, fontSize: 12),
          onChanged: onChanged,
          items: items.map(
            (item) {
              return DropdownMenuItem<String>(
                value: item,
                child: Row(
                  children: [
                    Icon(icon, size: 17, color: _accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            },
          ).toList(),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 50,
      ),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Icon(
            Icons.shield_outlined,
            size: 58,
            color: _success,
          ),
          const SizedBox(height: 16),
          Text(
            _events.isEmpty
                ? 'No Security Events'
                : 'No Matching Events',
            style: TextStyle(
              color: _text,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _events.isEmpty
                ? 'CyberPulse has not recorded any security events yet.'
                : 'Try changing the module or severity filter.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _muted,
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventCard(Map<String, dynamic> event) {
    final eventId = event['eventId']?.toString() ?? '';
    final module = _displayModule(event['module']);
    final severity = _displaySeverity(event['severity']);
    final acknowledged = _isAcknowledged(event);
    final severityColor = _severityColor(severity);
    final isSelected = _selectionMode && _selectedIds.contains(eventId);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isSelected
            ? _accent.withValues(alpha: _isDark ? 0.12 : 0.06)
            : _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isSelected
              ? _accent
              : acknowledged
                  ? _border
                  : severityColor.withValues(alpha: 0.28),
          width: isSelected ? 1.5 : 1.0,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onLongPress: _isStudentRole
            ? () => _enterSelectionMode(eventId)
            : null,
        onTap: () {
          if (_selectionMode) {
            _toggleSelection(eventId);
            return;
          }

          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => SecurityEventDetailsScreen(
                event: event,
                isStudentResearcher: _isStudentRole,
                onAcknowledge: _acknowledgeEvent,
                onDelete: _deleteEvent,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_selectionMode) ...[
                    Padding(
                      padding: const EdgeInsets.only(right: 10, top: 8),
                      child: Icon(
                        isSelected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: isSelected ? _accent : _muted,
                        size: 24,
                      ),
                    ),
                  ],
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: severityColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      _eventIcon(module),
                      color: severityColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _displayType(event['type']),
                          style: TextStyle(
                            color: _text,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          module,
                          style: TextStyle(
                            color: _accent,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildSeverityBadge(severity, severityColor),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                _isStudentRole
                    ? (event['description']
                                ?.toString()
                                .trim()
                                .isNotEmpty ==
                            true
                        ? event['description'].toString()
                        : 'Security event detected.')
                    : _safeDescription(event),
                style: TextStyle(
                  color: _muted,
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(
                    Icons.schedule_outlined,
                    size: 15,
                    color: _muted,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      _formatTimestamp(event['timestamp']),
                      style: TextStyle(
                        color: _muted,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  _buildStatusBadge(acknowledged),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSeverityBadge(
    String severity,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        severity,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildStatusBadge(bool acknowledged) {
    final color = acknowledged ? _success : _warning;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            acknowledged
                ? Icons.check_circle_outline
                : Icons.pending_outlined,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            acknowledged ? 'Seen' : 'New',
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}