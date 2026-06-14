import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';
import 'config/env.dart';
import 'data/services/notification_service.dart';
import 'data/services/token_storage.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/auth/views/login_page.dart';
import 'ui/features/home/views/home_page.dart';
import 'ui/features/notifikasi/views/notifikasi_page.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'firebase_options.dart';

/// Global navigator key untuk navigasi dari NotificationService
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final tokenStorage = TokenStorage();
  final isLoggedIn = await tokenStorage.hasToken();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Register background handler as early as possible
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // Inisialisasi Notification Service (FCM + Local Notifications)
  // Dibungkus try-catch agar app tetap jalan meski FCM bermasalah
  try {
    await NotificationService.instance.initialize();

    // Set navigator key agar NotificationService bisa navigasi
    NotificationService.instance.navigatorKey = navigatorKey;

    // Set callback: saat push notification ditekan dari background/terminated,
    // selalu navigasi ke halaman NotifikasiPage
    NotificationService.instance.onNotificationTap = (data) {
      navigatorKey.currentState?.push(
        MaterialPageRoute(builder: (_) => const NotifikasiPage()),
      );
    };

    debugPrint('NotificationService berhasil diinisialisasi');
  } catch (e) {
    debugPrint('NotificationService gagal: $e — app tetap berjalan');
  }

  runApp(MyApp(isLoggedIn: isLoggedIn));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;

  const MyApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return ToastificationWrapper(
      child: MaterialApp(
        navigatorKey: navigatorKey,
        title: Env.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: isLoggedIn ? const HomePage() : const LoginPage(),
      ),
    );
  }
}
