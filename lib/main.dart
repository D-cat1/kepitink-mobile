import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';
import 'config/env.dart';
import 'data/services/token_storage.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/auth/views/login_page.dart';
import 'ui/features/home/views/home_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final tokenStorage = TokenStorage();
  final isLoggedIn = await tokenStorage.hasToken();

  runApp(MyApp(isLoggedIn: isLoggedIn));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;

  const MyApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return ToastificationWrapper(
      child: MaterialApp(
        title: Env.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: isLoggedIn ? const HomePage() : const LoginPage(),
      ),
    );
  }
}
