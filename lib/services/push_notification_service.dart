import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../firebase_options.dart';
import 'notifikasi_service.dart';
import 'session.dart';

class PushNotificationService {
  PushNotificationService._();

  static final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static const AndroidNotificationChannel _androidChannel =
      AndroidNotificationChannel(
        'reloop_notifications',
        'Notifikasi Reloop',
        description: 'Notifikasi pesanan, chat, dan aktivitas Reloop.',
        importance: Importance.max,
      );
  static final StreamController<RemoteMessage> _messages =
      StreamController<RemoteMessage>.broadcast();
  static final StreamController<RemoteMessage> _foregroundMessages =
      StreamController<RemoteMessage>.broadcast();

  static Stream<RemoteMessage> get messages => _messages.stream;
  static Stream<RemoteMessage> get foregroundMessages =>
      _foregroundMessages.stream;

  static StreamSubscription<RemoteMessage>? _foregroundSubscription;
  static StreamSubscription<RemoteMessage>? _openedSubscription;
  static StreamSubscription<String>? _tokenSubscription;
  static Timer? _inboxPollingTimer;
  static bool _initialized = false;
  static bool _inboxPolling = false;
  static bool _inboxSeeded = false;
  static String? _inboxPollingUserId;
  static final Set<String> _seenNotificationIds = {};

  static Future<void> initialize() async {
    if (kIsWeb || _initialized) return;
    _initialized = true;

    const androidSettings = AndroidInitializationSettings('ic_notification');
    await _localNotifications.initialize(
      const InitializationSettings(android: androidSettings),
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_androidChannel);

    _foregroundSubscription = FirebaseMessaging.onMessage.listen(
      _publishForegroundMessage,
      onError: (Object error) => debugPrint('FCM foreground error: $error'),
    );
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
      _publishOpenedMessage,
      onError: (Object error) => debugPrint('FCM opened-message error: $error'),
    );
    _tokenSubscription = _messaging.onTokenRefresh.listen(
      (token) => unawaited(_registerToken(token)),
      onError: (Object error) => debugPrint('FCM token refresh error: $error'),
    );
  }

  static void setAppForeground(bool foreground) {
    if (foreground) {
      if (Session.token != null && Session.token!.isNotEmpty) {
        _startInboxPolling();
      }
      return;
    }

    _inboxPollingTimer?.cancel();
    _inboxPollingTimer = null;
  }

  static Future<void> initializeForSignedInUser() async {
    final accessToken = Session.token;
    if (accessToken == null || accessToken.isEmpty) return;

    _startInboxPolling();
    if (kIsWeb) return;
    await initialize();

    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;

      final token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _registerToken(token, accessToken: accessToken);
      }

      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) _publishOpenedMessage(initialMessage);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'notifikasi push',
          context: ErrorDescription(
            'saat mengaktifkan Firebase Cloud Messaging',
          ),
        ),
      );
    }
  }

  static Future<void> registerAfterLogin(String accessToken) async {
    if (kIsWeb || accessToken.isEmpty) return;
    await initialize();
    _startInboxPolling();

    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('FCM notification permission denied by user.');
        return;
      }

      final token = await _messaging.getToken();
      if (token == null || token.isEmpty) {
        debugPrint('FCM did not return a device token.');
        return;
      }
      await _registerToken(token, accessToken: accessToken);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'notifikasi push',
          context: ErrorDescription('saat mendaftarkan perangkat'),
        ),
      );
    }
  }

  static void _startInboxPolling() {
    final userId = Session.user['id']?.toString();
    if (_inboxPollingTimer != null && _inboxPollingUserId == userId) return;

    final userChanged = _inboxPollingUserId != userId;
    _inboxPollingTimer?.cancel();
    _inboxPollingUserId = userId;
    if (userChanged) {
      _inboxSeeded = false;
      _seenNotificationIds.clear();
    }
    unawaited(_pollInbox());
    _inboxPollingTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(_pollInbox()),
    );
  }

  static Future<void> _pollInbox() async {
    if (_inboxPolling) return;
    final token = Session.token;
    if (token == null || token.isEmpty) {
      _inboxPollingTimer?.cancel();
      _inboxPollingTimer = null;
      _inboxPollingUserId = null;
      _inboxSeeded = false;
      _seenNotificationIds.clear();
      return;
    }

    _inboxPolling = true;
    try {
      final notifications = await NotifikasiService.fetch();
      final unseen = <Map<String, dynamic>>[];

      for (final notification in notifications) {
        final id = notification['notifikasi_id']?.toString();
        if (id == null || id.isEmpty) continue;
        if (_seenNotificationIds.add(id) && _inboxSeeded) {
          unseen.add(notification);
        }
      }

      if (!_inboxSeeded) {
        _inboxSeeded = true;
        return;
      }
      if (unseen.isEmpty) return;

      final latest = unseen.first;
      final message = RemoteMessage(
        data: {
          'notifikasi_id': latest['notifikasi_id']?.toString() ?? '',
          'tipe_notifikasi': latest['tipe_notifikasi']?.toString() ?? '',
          'title': latest['judul']?.toString() ?? 'Notifikasi baru',
          'body': latest['isi_notifikasi']?.toString() ?? '',
        },
      );
      await _showSystemNotification(message);
      _messages.add(message);
      _foregroundMessages.add(message);
    } catch (error) {
      debugPrint('Gagal memeriksa inbox notifikasi: $error');
    } finally {
      _inboxPolling = false;
    }
  }

  static void _publishForegroundMessage(RemoteMessage message) {
    final id = message.data['notifikasi_id']?.toString();
    if (id != null && id.isNotEmpty && !_seenNotificationIds.add(id)) return;
    unawaited(_showSystemNotification(message));
    _messages.add(message);
    _foregroundMessages.add(message);
  }

  static void _publishOpenedMessage(RemoteMessage message) {
    final id = message.data['notifikasi_id']?.toString();
    if (id != null && id.isNotEmpty) _seenNotificationIds.add(id);
    _messages.add(message);
  }

  /// FCM menampilkan notifikasi Android secara otomatis hanya saat aplikasi
  /// berada di background. Saat foreground, tampilkan sendiri melalui channel
  /// sistem agar muncul di status bar perangkat, bukan sebagai banner Flutter.
  static Future<void> _showSystemNotification(RemoteMessage message) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    final title = message.notification?.title?.trim().isNotEmpty == true
        ? message.notification!.title!.trim()
        : message.data['title']?.toString().trim();
    final body = message.notification?.body?.trim().isNotEmpty == true
        ? message.notification!.body!.trim()
        : message.data['body']?.toString().trim();

    await _localNotifications.show(
      DateTime.now().microsecondsSinceEpoch.remainder(1 << 31),
      title == null || title.isEmpty ? 'Notifikasi Reloop' : title,
      body == null || body.isEmpty ? null : body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'reloop_notifications',
          'Notifikasi Reloop',
          channelDescription: 'Notifikasi pesanan, chat, dan aktivitas Reloop.',
          importance: Importance.max,
          priority: Priority.high,
          icon: 'ic_notification',
        ),
      ),
    );
  }

  static Future<void> unregisterDeviceToken(String accessToken) async {
    if (kIsWeb || accessToken.isEmpty) return;

    try {
      final token = await _messaging.getToken();
      if (token == null || token.isEmpty) return;
      await http
          .delete(
            Uri.parse(ApiConfig.notifikasiDeviceToken),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $accessToken',
            },
            body: jsonEncode({'token': token}),
          )
          .timeout(const Duration(seconds: 5));
    } catch (error) {
      debugPrint('Token notifikasi belum bisa dilepas: $error');
    }
  }

  static Future<void> _registerToken(
    String fcmToken, {
    String? accessToken,
  }) async {
    var bearerToken = accessToken ?? Session.token;
    if (bearerToken == null || bearerToken.isEmpty) return;

    Future<http.Response> send(String token) => http
        .post(
          Uri.parse(ApiConfig.notifikasiDeviceToken),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'token': fcmToken,
            'platform': defaultTargetPlatform.name,
          }),
        )
        .timeout(const Duration(seconds: 15));

    try {
      var response = await send(bearerToken);
      if (response.statusCode == 401 && await Session.refreshToken()) {
        bearerToken = Session.token;
        if (bearerToken != null && bearerToken.isNotEmpty) {
          response = await send(bearerToken);
        }
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        debugPrint(
          'Pendaftaran token notifikasi gagal (${response.statusCode}).',
        );
      }
    } catch (error) {
      debugPrint('Token notifikasi belum bisa didaftarkan: $error');
    }
  }

  @visibleForTesting
  static Future<void> dispose() async {
    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _tokenSubscription?.cancel();
    _inboxPollingTimer?.cancel();
    _foregroundSubscription = null;
    _openedSubscription = null;
    _tokenSubscription = null;
    _inboxPollingTimer = null;
    _inboxPollingUserId = null;
    _inboxSeeded = false;
    _inboxPolling = false;
    _seenNotificationIds.clear();
    _initialized = false;
  }
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}
