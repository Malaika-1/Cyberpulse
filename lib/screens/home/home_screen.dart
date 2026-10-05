import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/app_preferences_service.dart';

import '../security/security_events_screen.dart';
import '../monitor/monitor_screen.dart';
import '../control/control_center_screen.dart';
import '../learning/learning_hub_screen.dart';
import '../logs/logs_screen.dart';

class HomeScreen extends StatefulWidget {
  final bool isStudentResearcher;
  final String role;
  final VoidCallback onSettings;

  const HomeScreen({
    super.key,
    required this.isStudentResearcher,
    required this.role,
    required this.onSettings,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  // ============================================================
  // CYBERPULSE DEVICE
  // ============================================================

  final String _deviceId = 'esp32_CP_DEVICE';

  StreamSubscription<DatabaseEvent>?
      _deviceStatusSubscription;

  StreamSubscription<DatabaseEvent>?
      _securityAlertsSubscription;

  StreamSubscription<DatabaseEvent>?
      _activitySubscription;

  Timer? _deviceStatusTimer;

  bool _isRefreshing = false;

  Map<String, dynamic> _deviceData = {};

  List<Map<String, dynamic>> _activities = [];

  List<Map<String, dynamic>> _securityAlerts = [];

  bool _deviceLoading = true;

  bool _activityLoading = true;

  bool _alertsLoading = true;

  // ============================================================
  // THEME
  // ============================================================

  ThemeData get _theme => Theme.of(context);

  ColorScheme get _colors => _theme.colorScheme;

  bool get _isDark =>
      _theme.brightness == Brightness.dark;

  Color get _background =>
      _theme.scaffoldBackgroundColor;

  Color get _card =>
      _colors.surface;

  Color get _field => _isDark
      ? const Color(0xFF151E31)
      : const Color(0xFFF0F4F5);

  Color get _accent =>
      _colors.primary;

  Color get _secondary =>
      _colors.secondary;

  Color get _text =>
      _colors.onSurface;

  Color get _muted =>
      _colors.onSurface.withValues(alpha: 0.62);

  Color get _border =>
      _colors.onSurface.withValues(
        alpha: _isDark ? 0.055 : 0.10,
      );

  Color get _danger => _isDark
      ? const Color(0xFFFF647C)
      : const Color(0xFFD32F2F);

  Color get _success => _isDark
      ? const Color(0xFF00FFD1)
      : const Color(0xFF00897B);

  Color get _softText => _isDark
      ? const Color(0xFFCBD5E1)
      : const Color(0xFF455A64);

  // ============================================================
  // ROLE
  // ============================================================

  bool get _isStudentRole {
    return widget.isStudentResearcher;
  }

  String get _roleLabel {
    return _isStudentRole
        ? 'Student / Researcher'
        : 'Common User';
  }

  // ============================================================
  // USER NAME
  // ============================================================

  String get _userName {
    final user = _auth.currentUser;

    if (user == null) {
      return 'User';
    }

    if (user.displayName != null &&
        user.displayName!.trim().isNotEmpty) {
      return user.displayName!.trim();
    }

    if (user.email != null &&
        user.email!.contains('@')) {
      return user.email!.split('@').first;
    }

    return 'User';
  }

  // ============================================================
  // DEVICE STATUS LISTENER
  // ============================================================

  void _listenToDeviceStatus() {
    final ref =
        _database.ref('devices/$_deviceId');

    _deviceStatusSubscription =
        ref.onValue.listen(
      (event) {
        if (!mounted) return;

        final value = event.snapshot.value;

        setState(() {
          if (value is Map) {
            _deviceData =
                Map<String, dynamic>.from(value);
          } else {
            _deviceData = {};
          }

          _deviceLoading = false;
        });
      },
      onError: (error) {
        debugPrint(
          'Device status listener error: $error',
        );

        if (!mounted) return;

        setState(() {
          _deviceData = {};
          _deviceLoading = false;
        });
      },
    );
  }

  // ============================================================
  // SECURITY ALERTS REAL-TIME LISTENER
  // ============================================================

  void _listenToSecurityAlerts() {
    final ref =
        _database.ref('anomalies');

    _securityAlertsSubscription =
        ref.onValue.listen(
      (event) {
        if (!mounted) return;

        final List<Map<String, dynamic>>
            loadedAlerts = [];

        final value =
            event.snapshot.value;

        if (value is Map) {
          final rawAlerts =
              Map<dynamic, dynamic>.from(value);

          rawAlerts.forEach(
            (key, value) {
              if (value is Map) {
                final alert =
                    Map<String, dynamic>.from(
                  value.map(
                    (innerKey, innerValue) {
                      return MapEntry(
                        innerKey.toString(),
                        innerValue,
                      );
                    },
                  ),
                );

                alert['eventId'] =
                    key.toString();

                loadedAlerts.add(alert);
              }
            },
          );
        }

        loadedAlerts.sort(
          (a, b) {
            final aTime = _toInt(
              a['timestamp'] ??
                  a['createdAt'] ??
                  a['time'],
            );

            final bTime = _toInt(
              b['timestamp'] ??
                  b['createdAt'] ??
                  b['time'],
            );

            return bTime.compareTo(aTime);
          },
        );

        setState(() {
          _securityAlerts =
              loadedAlerts;

          _alertsLoading = false;
        });
      },
      onError: (error) {
        debugPrint(
          'Security alerts listener error: $error',
        );

        if (!mounted) return;

        setState(() {
          _securityAlerts = [];
          _alertsLoading = false;
        });
      },
    );
  }

  // ============================================================
  // RECENT ACTIVITY REAL-TIME LISTENER
  // ============================================================

  void _listenToRecentActivity() {
    final ref =
        _database.ref('logs/$_deviceId');

    _activitySubscription =
        ref.onValue.listen(
      (event) {
        if (!mounted) return;

        final List<Map<String, dynamic>>
            loadedActivities = [];

        final value =
            event.snapshot.value;

        if (value is Map) {
          final rawLogs =
              Map<dynamic, dynamic>.from(value);

          rawLogs.forEach(
            (key, value) {
              if (value is Map) {
                final activity =
                    Map<String, dynamic>.from(
                  value.map(
                    (innerKey, innerValue) {
                      return MapEntry(
                        innerKey.toString(),
                        innerValue,
                      );
                    },
                  ),
                );

                activity['activityId'] =
                    key.toString();

                loadedActivities.add(activity);
              }
            },
          );
        }

        loadedActivities.sort(
          (a, b) {
            final aTime = _toInt(
              a['timestamp'] ??
                  a['createdAt'] ??
                  a['time'],
            );

            final bTime = _toInt(
              b['timestamp'] ??
                  b['createdAt'] ??
                  b['time'],
            );

            return bTime.compareTo(aTime);
          },
        );

        setState(() {
          _activities =
              loadedActivities
                  .take(5)
                  .toList();

          _activityLoading = false;
        });
      },
      onError: (error) {
        debugPrint(
          'Recent activity listener error: $error',
        );

        if (!mounted) return;

        setState(() {
          _activities = [];
          _activityLoading = false;
        });
      },
    );
  }

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _listenToDeviceStatus();

    _listenToSecurityAlerts();

    _listenToRecentActivity();

    _deviceStatusTimer =
        Timer.periodic(
      const Duration(seconds: 5),
      (_) {
        if (mounted) {
          setState(() {});
        }
      },
    );
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _deviceStatusSubscription?.cancel();

    _securityAlertsSubscription?.cancel();

    _activitySubscription?.cancel();

    _deviceStatusTimer?.cancel();

    super.dispose();
  }

  // ============================================================
  // DASHBOARD REFRESH
  // ============================================================

  Future<void> _loadDashboardData() async {
    await Future.wait([
      _loadDeviceData(),
      _loadUserActivities(),
    ]);
  }

  Future<void> _refreshDashboard() async {
    if (_isRefreshing) return;

    setState(() {
      _isRefreshing = true;
    });

    await _loadDashboardData();

    if (!mounted) return;

    setState(() {
      _isRefreshing = false;
    });

    _showSnackBar(
      'Dashboard refreshed',
      isError: false,
    );
  }

  // ============================================================
  // LOAD DEVICE DATA
  // ============================================================

  Future<void> _loadDeviceData() async {
    try {
      final snapshot = await _database
          .ref('devices/$_deviceId')
          .get();

      if (!mounted) return;

      if (snapshot.exists &&
          snapshot.value is Map) {
        final rawData =
            Map<dynamic, dynamic>.from(
          snapshot.value as Map,
        );

        setState(() {
          _deviceData = rawData.map(
            (key, value) => MapEntry(
              key.toString(),
              value,
            ),
          );

          _deviceLoading = false;
        });
      } else {
        setState(() {
          _deviceData = {};
          _deviceLoading = false;
        });
      }
    } catch (error) {
      debugPrint(
        'Device data error: $error',
      );

      if (!mounted) return;

      setState(() {
        _deviceData = {};
        _deviceLoading = false;
      });
    }
  }

  // ============================================================
  // LOAD RECENT ACTIVITIES
  // ============================================================

  Future<void> _loadUserActivities() async {
    try {
      final snapshot = await _database
          .ref('logs/$_deviceId')
          .get();

      if (!mounted) return;

      final List<Map<String, dynamic>>
          loadedActivities = [];

      if (snapshot.exists &&
          snapshot.value is Map) {
        final rawActivities =
            Map<dynamic, dynamic>.from(
          snapshot.value as Map,
        );

        rawActivities.forEach(
          (key, value) {
            if (value is Map) {
              final activity =
                  Map<String, dynamic>.from(
                value.map(
                  (innerKey, innerValue) {
                    return MapEntry(
                      innerKey.toString(),
                      innerValue,
                    );
                  },
                ),
              );

              activity['activityId'] =
                  key.toString();

              loadedActivities.add(
                activity,
              );
            }
          },
        );
      }

      loadedActivities.sort(
        (a, b) {
          final aTime = _toInt(
            a['timestamp'] ??
                a['createdAt'] ??
                a['time'],
          );

          final bTime = _toInt(
            b['timestamp'] ??
                b['createdAt'] ??
                b['time'],
          );

          return bTime.compareTo(aTime);
        },
      );

      setState(() {
        _activities =
            loadedActivities
                .take(5)
                .toList();

        _activityLoading = false;
      });
    } catch (error) {
      debugPrint(
        'Recent activity loading error: $error',
      );

      if (!mounted) return;

      setState(() {
        _activities = [];
        _activityLoading = false;
      });
    }
  }

  // ============================================================
  // INTEGER CONVERSION
  // ============================================================

  int _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is double) {
      return value.toInt();
    }

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }

  // ============================================================
  // DEVICE ONLINE / OFFLINE
  // ============================================================

  bool get _isDeviceOnline {
    final lastSeen =
        _toInt(_deviceData['lastSeen']);

    if (lastSeen <= 0) {
      return false;
    }

    final lastSeenMs =
        lastSeen < 1000000000000
            ? lastSeen * 1000
            : lastSeen;

    final now =
        DateTime.now()
            .millisecondsSinceEpoch;

    final difference =
        now - lastSeenMs;

    return difference >= 0 &&
        difference <= 30000;
  }

  // ============================================================
  // DEVICE STATUS
  // ============================================================

  String get _deviceStatus {
    if (_deviceLoading) {
      return 'Checking...';
    }

    if (_isDeviceOnline) {
      return 'Online';
    }

    return 'Offline';
  }

  Color get _deviceStatusColor {
    if (_isDeviceOnline) {
      return _success;
    }

    return _danger;
  }

  // ============================================================
  // BATTERY
  // ============================================================

  String get _batteryText {
    final battery =
        _deviceData['battery'] ??
            _deviceData['batteryLevel'] ??
            _deviceData['battery_level'];

    if (battery == null) {
      return '--';
    }

    return '${battery.toString()}%';
  }

  // ============================================================
  // CONNECTION
  // ============================================================

  String get _connectionText {
    final connection =
        _deviceData['connection'] ??
            _deviceData['connectionType'] ??
            _deviceData['connection_type'] ??
            _deviceData['network'];

    if (connection == null ||
        connection
            .toString()
            .trim()
            .isEmpty) {
      return '--';
    }

    return connection.toString();
  }

  // ============================================================
  // FIRMWARE
  // ============================================================

  String get _firmwareText {
    final firmware =
        _deviceData['firmware'] ??
            _deviceData['firmwareVersion'] ??
            _deviceData['firmware_version'] ??
            _deviceData['version'];

    if (firmware == null ||
        firmware
            .toString()
            .trim()
            .isEmpty) {
      return '--';
    }

    return firmware.toString();
  }

  // ============================================================
  // LAST SYNC
  // ============================================================

  String get _lastSyncText {
    final timestamp = _toInt(
      _deviceData['lastSeen'] ??
          _deviceData['last_seen'] ??
          _deviceData['updatedAt'] ??
          _deviceData['updated_at'] ??
          _deviceData['timestamp'],
    );

    if (timestamp <= 0) {
      return 'Not available';
    }

    final milliseconds =
        timestamp < 1000000000000
            ? timestamp * 1000
            : timestamp;

    final dateTime =
        DateTime.fromMillisecondsSinceEpoch(
      milliseconds,
    );

    return DateFormat(
      'dd MMM, hh:mm a',
    ).format(dateTime);
  }

  // ============================================================
  // ACTIVITY TIME
  // ============================================================

  String _formatActivityTime(
    Map<String, dynamic> activity,
  ) {
    final timestamp = _toInt(
      activity['timestamp'] ??
          activity['createdAt'] ??
          activity['time'],
    );

    if (timestamp <= 0) {
      return 'Unknown time';
    }

    final milliseconds =
        timestamp < 1000000000000
            ? timestamp * 1000
            : timestamp;

    final dateTime =
        DateTime.fromMillisecondsSinceEpoch(
      milliseconds,
    );

    return DateFormat(
      'dd MMM, hh:mm a',
    ).format(dateTime);
  }

  // ============================================================
  // ACTIVITY TITLE
  // ============================================================

  String _activityTitle(
    Map<String, dynamic> activity,
  ) {
    return (
      activity['title'] ??
          activity['action'] ??
          activity['event'] ??
          activity['message'] ??
          'Device activity'
    ).toString();
  }

  // ============================================================
  // ACTIVITY SUBTITLE
  // ============================================================

  String _activitySubtitle(
    Map<String, dynamic> activity,
  ) {
    return (
      activity['description'] ??
          activity['details'] ??
          activity['type'] ??
          activity['status'] ??
          'Activity recorded'
    ).toString();
  }

  // ============================================================
  // NAVIGATION ACTIONS
  // ============================================================

  void _openMonitor() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MonitorScreen(
          isStudentResearcher:
              _isStudentRole,
        ),
      ),
    );
  }

  void _openControl() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ControlCenterScreen(
          isStudentResearcher:
              _isStudentRole,
        ),
      ),
    );
  }

  void _openLearning() {
    if (!_isStudentRole) {
      _showSnackBar(
        'Learning Hub is available for Student / Researcher accounts.',
      );

      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            const LearningHubScreen(),
      ),
    );
  }

  void _openSecurityAlerts() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            SecurityEventsScreen(
          isStudentResearcher:
              _isStudentRole,
        ),
      ),
    );
  }

  // ============================================================
  // OPEN REAL LOGS SCREEN
  // ============================================================

  void _openActivityLogs() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LogsScreen(
          isStudentResearcher:
              _isStudentRole,
        ),
      ),
    );
  }

  // ============================================================
  // ACTIVITY DETAILS
  // ============================================================

  void _openActivityDetails(
    Map<String, dynamic> activity,
  ) {
    final title =
        _activityTitle(activity);

    final description =
        _activitySubtitle(activity);

    final time =
        _formatActivityTime(activity);

    showModalBottomSheet(
      context: context,
      backgroundColor: _card,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding:
                const EdgeInsets.fromLTRB(
              20,
              8,
              20,
              28,
            ),
            child: Column(
              mainAxisSize:
                  MainAxisSize.min,
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      height: 44,
                      width: 44,
                      decoration:
                          BoxDecoration(
                        color: _accent
                            .withValues(
                          alpha: 0.09,
                        ),
                        borderRadius:
                            BorderRadius
                                .circular(13),
                      ),
                      child: Icon(
                        Icons.bolt_rounded,
                        color: _accent,
                      ),
                    ),

                    const SizedBox(
                      width: 12,
                    ),

                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          color: _text,
                          fontSize: 16,
                          fontWeight:
                              FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                Text(
                  description,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    Icon(
                      Icons.schedule_outlined,
                      color: _muted,
                      size: 17,
                    ),

                    const SizedBox(
                      width: 7,
                    ),

                    Text(
                      time,
                      style: TextStyle(
                        color: _softText,
                        fontSize: 11,
                        fontWeight:
                            FontWeight.w600,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(
                        sheetContext,
                      );

                      _openActivityLogs();
                    },
                    child: const Text(
                      'Open Logs & History',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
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
          content: Text(
            message,
            style: TextStyle(
              color: _text,
            ),
          ),
          backgroundColor: isError
              ? (_isDark
                  ? const Color(0xFF7F1D1D)
                  : const Color(0xFFFFE5E5))
              : (_isDark
                  ? const Color(0xFF123044)
                  : const Color(0xFFE6F4F1)),
          behavior:
              SnackBarBehavior.floating,
        ),
      );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final compactMode =
        AppPreferencesService
            .instance
            .compactMode;

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: RefreshIndicator(
          color: _accent,
          backgroundColor: _card,
          onRefresh:
              _refreshDashboard,
          child: CustomScrollView(
            physics:
                const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _buildTopBar(),
              ),

              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  18,
                  compactMode ? 10 : 18,
                  18,
                  28,
                ),
                sliver: SliverList(
                  delegate:
                      SliverChildListDelegate(
                    [
                      _buildGreeting(),

                      SizedBox(
                        height:
                            compactMode
                                ? 14
                                : 22,
                      ),

                      _buildDeviceCard(),

                      SizedBox(
                        height:
                            compactMode
                                ? 14
                                : 20,
                      ),

                      _buildSecurityOverview(),

                      SizedBox(
                        height:
                            compactMode
                                ? 14
                                : 20,
                      ),

                      _buildSectionTitle(
                        title:
                            'Quick Actions',
                        subtitle:
                            'Access CyberPulse tools',
                      ),

                      const SizedBox(
                        height: 12,
                      ),

                      _buildQuickActions(),

                      SizedBox(
                        height:
                            compactMode
                                ? 18
                                : 26,
                      ),

                      _buildSectionTitle(
                        title:
                            'Recent Activity',
                        subtitle:
                            'Latest device and account events',
                        trailing:
                            TextButton(
                          onPressed:
                              _openActivityLogs,
                          child: Text(
                            'View all',
                            style:
                                TextStyle(
                              color:
                                  _accent,
                              fontWeight:
                                  FontWeight
                                      .w600,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(
                        height: 10,
                      ),

                      _buildRecentActivity(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // TOP BAR
  // ============================================================

  Widget _buildTopBar() {
    return Padding(
      padding:
          const EdgeInsets.fromLTRB(
        18,
        14,
        12,
        0,
      ),
      child: Row(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration:
                BoxDecoration(
              color: _field,
              borderRadius:
                  BorderRadius.circular(13),
              border: Border.all(
                color: _accent.withValues(
                  alpha: 0.18,
                ),
              ),
            ),
            child: Icon(
              Icons.radar_rounded,
              color: _accent,
              size: 23,
            ),
          ),

          const SizedBox(width: 11),

          Expanded(
            child: Text(
              'CyberPulse',
              style: TextStyle(
                color: _text,
                fontSize: 21,
                fontWeight:
                    FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ),

          IconButton(
            onPressed:
                widget.onSettings,
            tooltip: 'Settings',
            icon: Icon(
              Icons.settings_outlined,
              color: _muted,
              size: 23,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // GREETING
  // ============================================================

  Widget _buildGreeting() {
    final hour =
        DateTime.now().hour;

    String greeting;

    if (hour < 12) {
      greeting = 'Good morning';
    } else if (hour < 17) {
      greeting = 'Good afternoon';
    } else {
      greeting = 'Good evening';
    }

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          '$greeting, $_userName',
          style: TextStyle(
            color: _text,
            fontSize: 25,
            fontWeight:
                FontWeight.w800,
            letterSpacing: -0.7,
          ),
        ),

        const SizedBox(height: 8),

        Row(
          children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration:
                  BoxDecoration(
                color: _accent.withValues(
                  alpha: 0.09,
                ),
                borderRadius:
                    BorderRadius.circular(20),
                border: Border.all(
                  color:
                      _accent.withValues(
                    alpha: 0.2,
                  ),
                ),
              ),
              child: Row(
                mainAxisSize:
                    MainAxisSize.min,
                children: [
                  Icon(
                    Icons
                        .verified_user_outlined,
                    color: _accent,
                    size: 14,
                  ),

                  const SizedBox(
                    width: 6,
                  ),

                  Text(
                    _roleLabel,
                    style: TextStyle(
                      color: _isDark
                          ? const Color(
                              0xFF9FFFEF,
                            )
                          : _accent,
                      fontSize: 11,
                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 9),

            Expanded(
              child: Text(
                'Your signal intelligence workspace',
                maxLines: 1,
                overflow:
                    TextOverflow.ellipsis,
                style: TextStyle(
                  color: _muted,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ============================================================
  // DEVICE CARD
  // ============================================================

  Widget _buildDeviceCard() {
    final gradientStart = _isDark
        ? const Color(0xFF102A38)
        : const Color(0xFFE7F4F2);

    final gradientEnd = _isDark
        ? const Color(0xFF0B1726)
        : Colors.white;

    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(18),
      decoration:
          BoxDecoration(
        gradient: LinearGradient(
          colors: [
            gradientStart,
            gradientEnd,
          ],
          begin:
              Alignment.topLeft,
          end:
              Alignment.bottomRight,
        ),
        borderRadius:
            BorderRadius.circular(22),
        border: Border.all(
          color: _accent.withValues(
            alpha: 0.18,
          ),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 44,
                width: 44,
                decoration:
                    BoxDecoration(
                  color:
                      _accent.withValues(
                    alpha: 0.1,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    14,
                  ),
                ),
                child: Icon(
                  Icons.memory_rounded,
                  color: _accent,
                  size: 24,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CyberPulse Device',
                      style: TextStyle(
                        color: _text,
                        fontSize: 16,
                        fontWeight:
                            FontWeight.w800,
                      ),
                    ),

                    const SizedBox(
                      height: 4,
                    ),

                    Text(
                      'ESP32_CP_DEVICE',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),

              _buildStatusBadge(),
            ],
          ),

          const SizedBox(height: 20),

          Divider(
            color: _border,
            height: 1,
          ),

          const SizedBox(height: 17),

          Row(
            children: [
              Expanded(
                child:
                    _buildDeviceMetric(
                  icon: Icons
                      .battery_5_bar_rounded,
                  label: 'Battery',
                  value:
                      _batteryText,
                ),
              ),

              Expanded(
                child:
                    _buildDeviceMetric(
                  icon:
                      Icons.wifi_rounded,
                  label:
                      'Connection',
                  value:
                      _connectionText,
                ),
              ),

              Expanded(
                child:
                    _buildDeviceMetric(
                  icon: Icons
                      .memory_rounded,
                  label: 'Firmware',
                  value:
                      _firmwareText,
                ),
              ),
            ],
          ),

          const SizedBox(height: 17),

          Row(
            children: [
              Icon(
                Icons.sync_rounded,
                color: _muted,
                size: 14,
              ),

              const SizedBox(width: 6),

              Text(
                'Last sync:',
                style: TextStyle(
                  color: _muted,
                  fontSize: 11,
                ),
              ),

              const SizedBox(width: 5),

              Expanded(
                child: Text(
                  _lastSyncText,
                  textAlign:
                      TextAlign.end,
                  style: TextStyle(
                    color: _softText,
                    fontSize: 11,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // STATUS BADGE
  // ============================================================

  Widget _buildStatusBadge() {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration:
          BoxDecoration(
        color:
            _deviceStatusColor
                .withValues(
          alpha: 0.1,
        ),
        borderRadius:
            BorderRadius.circular(20),
        border: Border.all(
          color:
              _deviceStatusColor
                  .withValues(
            alpha: 0.25,
          ),
        ),
      ),
      child: Row(
        mainAxisSize:
            MainAxisSize.min,
        children: [
          Container(
            height: 7,
            width: 7,
            decoration:
                BoxDecoration(
              color:
                  _deviceStatusColor,
              shape:
                  BoxShape.circle,
            ),
          ),

          const SizedBox(width: 6),

          Text(
            _deviceStatus,
            style: TextStyle(
              color:
                  _deviceStatusColor,
              fontSize: 10,
              fontWeight:
                  FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // DEVICE METRIC
  // ============================================================

  Widget _buildDeviceMetric({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      children: [
        Icon(
          icon,
          color: _isDark
              ? const Color(0xFF8CA3B8)
              : _secondary,
          size: 18,
        ),

        const SizedBox(height: 7),

        Text(
          value,
          maxLines: 1,
          overflow:
              TextOverflow.ellipsis,
          style: TextStyle(
            color: _text,
            fontSize: 12,
            fontWeight:
                FontWeight.w700,
          ),
        ),

        const SizedBox(height: 4),

        Text(
          label,
          maxLines: 1,
          overflow:
              TextOverflow.ellipsis,
          style: TextStyle(
            color: _muted,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // SECURITY OVERVIEW
  // ============================================================

  Widget _buildSecurityOverview() {
    final alertCount =
        _securityAlerts.length;

    final hasAlerts =
        alertCount > 0;

    final alertColor =
        hasAlerts
            ? _danger
            : _success;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap:
            _openSecurityAlerts,
        borderRadius:
            BorderRadius.circular(19),
        child: Ink(
          padding:
              const EdgeInsets.all(16),
          decoration:
              BoxDecoration(
            color: _card,
            borderRadius:
                BorderRadius.circular(
              19,
            ),
            border: Border.all(
              color: _border,
            ),
          ),
          child: Row(
            children: [
              Container(
                height: 44,
                width: 44,
                decoration:
                    BoxDecoration(
                  color:
                      alertColor.withValues(
                    alpha: 0.1,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    14,
                  ),
                ),
                child: Icon(
                  hasAlerts
                      ? Icons
                          .warning_amber_rounded
                      : Icons
                          .shield_outlined,
                  color: alertColor,
                  size: 23,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Security Overview',
                            style:
                                TextStyle(
                              color:
                                  _text,
                              fontSize:
                                  14,
                              fontWeight:
                                  FontWeight
                                      .w800,
                            ),
                          ),
                        ),

                        if (hasAlerts)
                          Container(
                            padding:
                                const EdgeInsets
                                    .symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration:
                                BoxDecoration(
                              color:
                                  _danger
                                      .withValues(
                                alpha: 0.10,
                              ),
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                20,
                              ),
                            ),
                            child: Text(
                              '$alertCount',
                              style:
                                  TextStyle(
                                color:
                                    _danger,
                                fontSize:
                                    10,
                                fontWeight:
                                    FontWeight
                                        .w800,
                              ),
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(
                      height: 5,
                    ),

                    Text(
                      _alertsLoading
                          ? 'Checking security events...'
                          : !hasAlerts
                              ? 'No security alerts detected'
                              : '$alertCount security alert${alertCount == 1 ? '' : 's'} require attention',
                      style: TextStyle(
                        color: hasAlerts
                            ? _danger
                                .withValues(
                                alpha: 0.85,
                              )
                            : _muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 4),

              Icon(
                Icons
                    .chevron_right_rounded,
                color: hasAlerts
                    ? _danger
                    : _muted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _buildSectionTitle({
    required String title,
    required String subtitle,
    Widget? trailing,
  }) {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: _text,
                  fontSize: 17,
                  fontWeight:
                      FontWeight.w800,
                ),
              ),

              const SizedBox(
                height: 4,
              ),

              Text(
                subtitle,
                style: TextStyle(
                  color: _muted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),

        if (trailing != null)
          trailing,
      ],
    );
  }

  // ============================================================
  // QUICK ACTIONS
  // ============================================================

  Widget _buildQuickActions() {
    final actions = <Widget>[
      _buildActionCard(
        icon: Icons.radar_rounded,
        title: 'Monitor',
        subtitle: 'View signals',
        onTap: _openMonitor,
      ),

      _buildActionCard(
        icon: Icons.tune_rounded,
        title: 'Control',
        subtitle: 'Manage device',
        onTap: _openControl,
      ),
    ];

    if (_isStudentRole) {
      actions.add(
        _buildActionCard(
          icon:
              Icons.school_rounded,
          title: 'Learn',
          subtitle:
              'Research hub',
          onTap:
              _openLearning,
        ),
      );
    }

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics:
          const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.55,
      children: actions,
    );
  }

  // ============================================================
  // ACTION CARD
  // ============================================================

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius:
            BorderRadius.circular(17),
        child: Ink(
          padding:
              const EdgeInsets.all(14),
          decoration:
              BoxDecoration(
            color: _card,
            borderRadius:
                BorderRadius.circular(17),
            border: Border.all(
              color: _border,
            ),
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            mainAxisAlignment:
                MainAxisAlignment.center,
            children: [
              Container(
                height: 34,
                width: 34,
                decoration:
                    BoxDecoration(
                  color:
                      _accent.withValues(
                    alpha: 0.09,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    10,
                  ),
                ),
                child: Icon(
                  icon,
                  color: _accent,
                  size: 19,
                ),
              ),

              const Spacer(),

              Text(
                title,
                style: TextStyle(
                  color: _text,
                  fontSize: 13,
                  fontWeight:
                      FontWeight.w800,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                subtitle,
                style: TextStyle(
                  color: _muted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // RECENT ACTIVITY
  // ============================================================

  Widget _buildRecentActivity() {
    if (_activityLoading) {
      return _buildEmptyActivityCard(
        icon:
            Icons.hourglass_empty_rounded,
        title:
            'Loading activity',
        subtitle:
            'Fetching your recent events...',
      );
    }

    if (_activities.isEmpty) {
      return _buildEmptyActivityCard(
        icon:
            Icons.history_rounded,
        title:
            'No recent activity',
        subtitle:
            'Your device activity will appear here.',
      );
    }

    return Container(
      decoration:
          BoxDecoration(
        color: _card,
        borderRadius:
            BorderRadius.circular(18),
        border: Border.all(
          color: _border,
        ),
      ),
      child: ListView.separated(
        itemCount:
            _activities.length,
        shrinkWrap: true,
        physics:
            const NeverScrollableScrollPhysics(),
        padding:
            const EdgeInsets.symmetric(
          vertical: 5,
        ),
        separatorBuilder:
            (_, __) {
          return Divider(
            height: 1,
            indent: 64,
            endIndent: 16,
            color: _border,
          );
        },
        itemBuilder:
            (context, index) {
          final activity =
              _activities[index];

          return ListTile(
            onTap: () {
              _openActivityDetails(
                activity,
              );
            },

            contentPadding:
                const EdgeInsets
                    .symmetric(
              horizontal: 14,
              vertical: 4,
            ),

            leading: Container(
              height: 38,
              width: 38,
              decoration:
                  BoxDecoration(
                color: _field,
                borderRadius:
                    BorderRadius.circular(
                  12,
                ),
              ),
              child: Icon(
                _activityIcon(
                  activity,
                ),
                color: _accent,
                size: 19,
              ),
            ),

            title: Text(
              _activityTitle(
                activity,
              ),
              maxLines: 1,
              overflow:
                  TextOverflow.ellipsis,
              style: TextStyle(
                color: _text,
                fontSize: 12,
                fontWeight:
                    FontWeight.w700,
              ),
            ),

            subtitle: Padding(
              padding:
                  const EdgeInsets.only(
                top: 4,
              ),
              child: Text(
                _activitySubtitle(
                  activity,
                ),
                maxLines: 1,
                overflow:
                    TextOverflow.ellipsis,
                style: TextStyle(
                  color: _muted,
                  fontSize: 10,
                ),
              ),
            ),

            trailing: Row(
              mainAxisSize:
                  MainAxisSize.min,
              children: [
                Text(
                  _formatActivityTime(
                    activity,
                  ),
                  style: TextStyle(
                    color: _muted,
                    fontSize: 9,
                  ),
                ),

                const SizedBox(
                  width: 5,
                ),

                Icon(
                  Icons
                      .chevron_right_rounded,
                  color: _muted,
                  size: 17,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // ACTIVITY ICON
  // ============================================================

  IconData _activityIcon(
    Map<String, dynamic> activity,
  ) {
    final text =
        '${activity['action'] ?? ''} '
        '${activity['type'] ?? ''} '
        '${activity['event'] ?? ''} '
        '${activity['title'] ?? ''}'
            .toLowerCase();

    if (text.contains('rfid') ||
        text.contains('nfc')) {
      return Icons.contactless_rounded;
    }

    if (text.contains('ir') ||
        text.contains('infrared')) {
      return Icons.settings_remote_rounded;
    }

    if (text.contains('anomal') ||
        text.contains('security') ||
        text.contains('alert')) {
      return Icons.warning_amber_rounded;
    }

    if (text.contains('device')) {
      return Icons.memory_rounded;
    }

    return Icons.bolt_rounded;
  }

  // ============================================================
  // EMPTY ACTIVITY
  // ============================================================

  Widget _buildEmptyActivityCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 24,
      ),
      decoration:
          BoxDecoration(
        color: _card,
        borderRadius:
            BorderRadius.circular(18),
        border: Border.all(
          color: _border,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: _muted,
            size: 30,
          ),

          const SizedBox(height: 10),

          Text(
            title,
            style: TextStyle(
              color: _text,
              fontSize: 13,
              fontWeight:
                  FontWeight.w700,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            subtitle,
            textAlign:
                TextAlign.center,
            style: TextStyle(
              color: _muted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
