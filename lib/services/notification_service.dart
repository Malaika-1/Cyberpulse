
import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../firebase_options.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    if (message.notification != null || kIsWeb) return;

    final plugin = FlutterLocalNotificationsPlugin();

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );

    await plugin.initialize(settings: settings);

    const channel = AndroidNotificationChannel(
      'cyberpulse_alerts',
      'CyberPulse Alerts',
      description: 'CyberPulse device notifications',
      importance: Importance.max,
      playSound: true,
    );

    if (defaultTargetPlatform == TargetPlatform.android) {
      await plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
    }

    await plugin.show(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: message.data['title']?.toString() ?? 'CyberPulse',
      body: message.data['body']?.toString() ??
          'You have a new device alert.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'cyberpulse_alerts',
          'CyberPulse Alerts',
          channelDescription: 'CyberPulse device notifications',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  } catch (e) {
    debugPrint('Background notification error: $e');
  }
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedAppSubscription;
  StreamSubscription<String>? _tokenRefreshSubscription;
  StreamSubscription<User?>? _authSubscription;

  StreamSubscription<DatabaseEvent>? _pairingSubscription;
  StreamSubscription<DatabaseEvent>? _deviceSubscription;

  Timer? _statusTimer;

  bool _initialized = false;
  bool? _lastOnlineState;
  int? _lastBatteryLevel;

  String? _monitoringUid;
  String? _monitoringDeviceId;

  static const int onlineTimeoutSeconds = 30;
  static const int lowBatteryThreshold = 20;

  static const AndroidNotificationChannel _channel =
      AndroidNotificationChannel(
    'cyberpulse_alerts',
    'CyberPulse Alerts',
    description: 'Device status, security and experiment notifications',
    importance: Importance.max,
    playSound: true,
  );

  Future<void> initialize() async {
    if (_initialized) return;

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );

    await _localNotifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_channel);
    }

    if (!kIsWeb) {
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
        alert: false,
        badge: true,
        sound: false,
      );

      _foregroundSubscription =
          FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      _openedAppSubscription =
          FirebaseMessaging.onMessageOpenedApp.listen(
        _handleMessageOpenedApp,
      );

      _tokenRefreshSubscription =
          FirebaseMessaging.instance.onTokenRefresh.listen((token) {
        final user = _auth.currentUser;
        if (user != null) {
          unawaited(_saveToken(user.uid, token));
        }
      });

      final initialMessage =
          await FirebaseMessaging.instance.getInitialMessage();

      if (initialMessage != null) {
        _handleMessageOpenedApp(initialMessage);
      }
    }

    _authSubscription = _auth.authStateChanges().listen((user) {
      if (user == null) {
        unawaited(_stopDeviceMonitoring());
        return;
      }

      unawaited(registerCurrentUserToken());
      unawaited(_startDeviceMonitoring(user.uid));
    });

    final currentUser = _auth.currentUser;
    if (currentUser != null) {
      unawaited(registerCurrentUserToken());
      await _startDeviceMonitoring(currentUser.uid);
    }

    _initialized = true;
  }

  Future<bool> requestPermission() async {
    if (kIsWeb) return false;

    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    final authorized =
        settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;

    if (!authorized) return false;

    if (defaultTargetPlatform == TargetPlatform.android) {
      final plugin = _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      return await plugin?.requestNotificationsPermission() ?? true;
    }

    return true;
  }

  Future<String?> getFcmToken() async {
    try {
      if (kIsWeb) return null;
      return await FirebaseMessaging.instance.getToken();
    } catch (e) {
      debugPrint('FCM token error: $e');
      return null;
    }
  }

  Future<void> registerCurrentUserToken() async {
    if (kIsWeb) return;

    final user = _auth.currentUser;
    if (user == null) return;

    final token = await getFcmToken();
    if (token == null || token.isEmpty) return;

    await _saveToken(user.uid, token);
  }

  Future<void> _saveToken(String uid, String token) async {
    try {
      final tokenId =
          base64Url.encode(utf8.encode(token)).replaceAll('=', '');

      await _database.ref('users/$uid/fcmTokens/$tokenId').update({
        'token': token,
        'platform': defaultTargetPlatform.name,
        'enabled': true,
        'updatedAt': ServerValue.timestamp,
      });
    } catch (e) {
      debugPrint('FCM token registration failed: $e');
    }
  }

  // ------------------------------------------------------------
  // DEVICE MONITORING
  // ------------------------------------------------------------

  Future<void> _startDeviceMonitoring(String uid) async {
    if (_monitoringUid == uid && _pairingSubscription != null) return;

    await _stopDeviceMonitoring();
    _monitoringUid = uid;

    final pairingRef = _database.ref('users/$uid/device/deviceId');

    _pairingSubscription = pairingRef.onValue.listen(
      (event) {
        final deviceId = event.snapshot.value?.toString();

        if (deviceId == null || deviceId.isEmpty) {
          unawaited(_stopDeviceListener());
          return;
        }

        if (_monitoringDeviceId == deviceId &&
            _deviceSubscription != null) {
          return;
        }

        unawaited(_listenToDevice(uid, deviceId));
      },
      onError: (error) {
        debugPrint('Pairing notification listener error: $error');
      },
    );
  }

  Future<void> _listenToDevice(
    String uid,
    String deviceId,
  ) async {
    await _stopDeviceListener();

    _monitoringDeviceId = deviceId;
    _lastOnlineState = null;
    _lastBatteryLevel = null;

    final deviceRef = _database.ref('devices/$deviceId');

    _deviceSubscription = deviceRef.onValue.listen(
      (event) {
        final value = event.snapshot.value;

        if (value is! Map) return;

        final data = Map<dynamic, dynamic>.from(value);

        _processDeviceData(uid, deviceId, data);
      },
      onError: (error) {
        debugPrint('Device notification listener error: $error');
      },
    );

    _statusTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _checkOnlineStatus(uid, deviceId),
    );
  }

  void _processDeviceData(
    String uid,
    String deviceId,
    Map<dynamic, dynamic> data,
  ) {
    final lastSeen = _parseTimestamp(data['lastSeen']);

    final online = lastSeen != null &&
        !DateTime.now().difference(lastSeen).isNegative &&
        DateTime.now().difference(lastSeen).inSeconds <=
            onlineTimeoutSeconds;

    _handleOnlineTransition(uid, deviceId, online);

    final battery = _parseBattery(data['battery']);

    if (battery != null) {
      _handleBatteryChange(uid, deviceId, battery);
    }
  }

  void _checkOnlineStatus(String uid, String deviceId) {
    if (_monitoringDeviceId != deviceId) return;

    // The lastSeen value is maintained by the device listener.
    // Re-read it so offline transitions are detected even when
    // the device stops sending updates.
    unawaited(
      _database.ref('devices/$deviceId/lastSeen').get().then((snapshot) {
        if (_monitoringDeviceId != deviceId) return;

        final lastSeen = _parseTimestamp(snapshot.value);

        final online = lastSeen != null &&
            !DateTime.now().difference(lastSeen).isNegative &&
            DateTime.now().difference(lastSeen).inSeconds <=
                onlineTimeoutSeconds;

        _handleOnlineTransition(uid, deviceId, online);
      }).catchError((error) {
        debugPrint('Online status check error: $error');
      }),
    );
  }

  void _handleOnlineTransition(
    String uid,
    String deviceId,
    bool online,
  ) {
    // Establish initial state without generating a notification.
    if (_lastOnlineState == null) {
      _lastOnlineState = online;
      return;
    }

    if (_lastOnlineState == online) return;

    _lastOnlineState = online;

    unawaited(
      _showIfEnabled(
        uid: uid,
        setting: 'deviceStatus',
        title: online ? 'Device Online' : 'Device Offline',
        body: online
            ? 'CyberPulse ($deviceId) is now online.'
            : 'CyberPulse ($deviceId) has gone offline.',
        payload: {'type': 'deviceStatus', 'deviceId': deviceId},
      ),
    );
  }

  void _handleBatteryChange(
    String uid,
    String deviceId,
    int battery,
  ) {
    final previous = _lastBatteryLevel;
    _lastBatteryLevel = battery;

    // Notify only when battery crosses from above 20% to 20% or below.
    if (previous == null ||
        previous <= lowBatteryThreshold ||
        battery > lowBatteryThreshold) {
      return;
    }

    unawaited(
      _showIfEnabled(
        uid: uid,
        setting: 'lowBattery',
        title: 'Low Battery',
        body: 'CyberPulse battery is at $battery%. Please recharge it.',
        payload: {
          'type': 'lowBattery',
          'deviceId': deviceId,
          'battery': battery,
        },
      ),
    );
  }

  Future<void> _showIfEnabled({
    required String uid,
    required String setting,
    required String title,
    required String body,
    Map<String, dynamic>? payload,
  }) async {
    try {
      final snapshot = await _database
          .ref('users/$uid/notificationSettings/$setting')
          .get();

      // Notifications are enabled by default.
      if (snapshot.value == false) return;

      await showNotification(
        title: title,
        body: body,
        payload: payload == null ? null : jsonEncode(payload),
      );
    } catch (e) {
      debugPrint('Notification preference error: $e');
    }
  }

  Future<void> _stopDeviceListener() async {
    _statusTimer?.cancel();
    _statusTimer = null;

    await _deviceSubscription?.cancel();
    _deviceSubscription = null;

    _monitoringDeviceId = null;
    _lastOnlineState = null;
    _lastBatteryLevel = null;
  }

  Future<void> _stopDeviceMonitoring() async {
    await _stopDeviceListener();

    await _pairingSubscription?.cancel();
    _pairingSubscription = null;

    _monitoringUid = null;
  }

  // ------------------------------------------------------------
  // FCM MESSAGE HANDLING
  // ------------------------------------------------------------

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final title = message.notification?.title ??
        message.data['title']?.toString() ??
        'CyberPulse';

    final body = message.notification?.body ??
        message.data['body']?.toString() ??
        'You have a new notification.';

    await showNotification(
      title: title,
      body: body,
      payload: jsonEncode(message.data),
    );
  }

  void _handleMessageOpenedApp(RemoteMessage message) {
    debugPrint('FCM notification opened: ${jsonEncode(message.data)}');
  }

  // ------------------------------------------------------------
  // LOCAL NOTIFICATIONS
  // ------------------------------------------------------------

  Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    if (kIsWeb) {
      debugPrint('Local notifications are not configured for web.');
      return;
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'cyberpulse_alerts',
        'CyberPulse Alerts',
        channelDescription: 'CyberPulse device notifications',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await _localNotifications.show(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  Future<void> showTestNotification() async {
    await showNotification(
      title: 'CyberPulse Test',
      body: 'Your notification system is working!',
    );
  }

  void _onNotificationTap(NotificationResponse response) {
    debugPrint('Local notification tapped: ${response.payload ?? ''}');
  }

  // ------------------------------------------------------------
  // HELPERS
  // ------------------------------------------------------------

  int? _parseBattery(dynamic value) {
    if (value == null) return null;

    final parsed = double.tryParse(value.toString());
    if (parsed == null || !parsed.isFinite) return null;

    return parsed.round().clamp(0, 100);
  }

  DateTime? _parseTimestamp(dynamic value) {
    if (value == null) return null;

    if (value is num) {
      final number = value.toInt();

      return DateTime.fromMillisecondsSinceEpoch(
        number < 1000000000000 ? number * 1000 : number,
      );
    }

    final parsed = int.tryParse(value.toString());

    if (parsed != null) {
      return DateTime.fromMillisecondsSinceEpoch(
        parsed < 1000000000000 ? parsed * 1000 : parsed,
      );
    }

    return DateTime.tryParse(value.toString());
  }

  // ------------------------------------------------------------
  // DISPOSE
  // ------------------------------------------------------------

  Future<void> dispose() async {
    await _foregroundSubscription?.cancel();
    await _openedAppSubscription?.cancel();
    await _tokenRefreshSubscription?.cancel();
    await _authSubscription?.cancel();

    _foregroundSubscription = null;
    _openedAppSubscription = null;
    _tokenRefreshSubscription = null;
    _authSubscription = null;

    await _stopDeviceMonitoring();

    _initialized = false;
  }
}
