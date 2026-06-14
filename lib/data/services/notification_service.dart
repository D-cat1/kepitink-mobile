import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../ui/features/notifikasi/views/notifikasi_page.dart';
import 'api_client.dart';

/// Handler untuk notifikasi saat app di background/terminated.
/// HARUS berupa top-level function (bukan method dari class).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (e) {
    // Firebase may already be initialized in the isolate
  }
  debugPrint('FCM Background: ${message.notification?.title}');
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  /// Callback saat user tap notifikasi — set ini dari widget/page utama
  Function(Map<String, dynamic> data)? onNotificationTap;

  /// Navigator key untuk navigasi tanpa BuildContext
  GlobalKey<NavigatorState>? navigatorKey;

  /// FCM token saat ini
  String? _currentToken;
  String? get currentToken => _currentToken;

  // =========================================================================
  // INITIALIZATION
  // =========================================================================

  Future<void> initialize() async {
    debugPrint('FCM Init: 1. Requesting permission...');
    // 1. Request permission (wajib untuk iOS & Android 13+)
    await _requestPermission();
    debugPrint('FCM Init: Permission requested.');

    debugPrint('FCM Init: 2. Setting up local notifications...');
    // 2. Setup local notifications (untuk foreground)
    await _setupLocalNotifications();
    debugPrint('FCM Init: Local notifications setup complete.');

    debugPrint('FCM Init: 3. Checking/setting auto-init...');
    // 4. Pastikan auto-init aktif (fix untuk hang di Android)
    final autoInitEnabled = _messaging.isAutoInitEnabled;
    debugPrint('FCM Init: Auto-init value currently: $autoInitEnabled');
    if (!autoInitEnabled) {
      await _messaging.setAutoInitEnabled(true);
      debugPrint('FCM auto-init diaktifkan');
    }

    debugPrint('FCM Init: 5. Getting FCM token safely...');
    // 5. Ambil FCM token dengan timeout agar tidak hang
    await _getTokenSafely();
    debugPrint('FCM Init: Token retrieval check complete.');

    // 6. Listen token refresh — jika getToken gagal, token bisa didapat di sini
    _messaging.onTokenRefresh.listen((newToken) {
      _currentToken = newToken;
      debugPrint('FCM Token refreshed: $newToken');
      // Token akan dikirim ulang ke server melalui auth flow
    });

    // 7. Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // 8. Handle notification tap saat app di background
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // 9. Cek apakah app dibuka dari notifikasi (terminated state)
    try {
      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        _handleNotificationTap(initialMessage);
      }
    } catch (e) {
      debugPrint('Error getting initial message: $e');
    }
  }

  /// Ambil FCM token dengan timeout 10 detik.
  /// Jika gagal/timeout, token akan didapat lewat onTokenRefresh.
  Future<void> _getTokenSafely() async {
    try {
      debugPrint('FCM: Memulai getToken()...');
      _currentToken = await _messaging.getToken().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          debugPrint(
            'FCM getToken() TIMEOUT setelah 10 detik — '
            'token akan didapat lewat onTokenRefresh',
          );
          return null;
        },
      );
      if (_currentToken != null) {
        debugPrint('FCM Token: $_currentToken');
      } else {
        debugPrint('FCM Token null — menunggu onTokenRefresh');
      }
    } catch (e) {
      debugPrint('FCM getToken() ERROR: $e');
      // Tidak throw — app tetap jalan, token akan didapat lewat onTokenRefresh
    }
  }

  Future<void> _requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    debugPrint('Notification permission: ${settings.authorizationStatus}');
  }

  Future<void> _setupLocalNotifications() async {
    // Android initialization
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    // iOS initialization
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (details) {
        // Handle tap pada local notification
        if (details.payload != null) {
          final data = jsonDecode(details.payload!);
          onNotificationTap?.call(Map<String, dynamic>.from(data));
        }
      },
    );

    // Buat notification channel untuk Android
    const androidChannel = AndroidNotificationChannel(
      'kepitink_notifications', // ID harus sama dengan di AndroidManifest
      'Notifikasi Kepitink',
      description: 'Notifikasi untuk aplikasi Kepitink',
      importance: Importance.high,
      playSound: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(androidChannel);
  }

  /// Tampilkan notifikasi lokal saat app di foreground.
  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('Foreground message: ${message.notification?.title}');

    final notification = message.notification;
    if (notification == null) return;

    _localNotifications.show(
      notification.hashCode,
      notification.title,
      notification.body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'kepitink_notifications',
          'Notifikasi Kepitink',
          channelDescription: 'Notifikasi untuk aplikasi Kepitink',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  /// Handle ketika user tap notifikasi.
  /// Jika onNotificationTap di-set, panggil callback tersebut.
  /// Jika tidak, navigasi ke halaman NotifikasiPage menggunakan navigatorKey.
  void _handleNotificationTap(RemoteMessage message) {
    debugPrint('Notification tapped: ${message.data}');
    if (onNotificationTap != null) {
      onNotificationTap!(message.data);
    } else {
      // Default: navigasi ke halaman notifikasi
      _navigateToNotifikasiPage();
    }
  }

  /// Navigasi ke halaman NotifikasiPage menggunakan navigatorKey.
  void _navigateToNotifikasiPage() {
    final navigator = navigatorKey?.currentState;
    if (navigator != null) {
      navigator.push(
        MaterialPageRoute(builder: (_) => const NotifikasiPage()),
      );
    } else {
      debugPrint('Navigator key belum di-set, tidak bisa navigasi');
    }
  }

  /// Kirim FCM token ke backend Laravel setelah login.
  /// Panggil ini setelah user berhasil login dan punya JWT token.
  Future<bool> sendTokenToServer() async {
    final fcmToken = _currentToken;
    if (fcmToken == null) {
      debugPrint('FCM token belum tersedia');
      return false;
    }

    try {
      final apiClient = ApiClient();
      final response = await apiClient.postAuthenticated(
        '/fcm-token',
        body: {'token': fcmToken, 'device_name': _getDeviceName()},
      );

      if (response.statusCode == 200) {
        debugPrint('FCM token berhasil dikirim ke server');
        return true;
      } else {
        debugPrint('Gagal kirim FCM token: ${response.body}');
        return false;
      }
    } catch (e) {
      debugPrint('Error kirim FCM token: $e');
      return false;
    }
  }

  /// Hapus FCM token dari backend saat logout.
  Future<bool> removeTokenFromServer() async {
    final fcmToken = _currentToken;
    if (fcmToken == null) return true;

    try {
      final apiClient = ApiClient();
      final response = await apiClient.deleteAuthenticated(
        '/fcm-token',
        body: {'token': fcmToken},
      );

      if (response.statusCode == 200) {
        debugPrint('FCM token berhasil dihapus dari server');
        return true;
      } else {
        debugPrint('Gagal hapus FCM token: ${response.body}');
        return false;
      }
    } catch (e) {
      debugPrint('Error hapus FCM token: $e');
      return false;
    }
  }

  String _getDeviceName() {
    if (Platform.isAndroid) return 'Android';
    if (Platform.isIOS) return 'iOS';
    return 'Unknown';
  }
}
