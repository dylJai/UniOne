import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'app_background.dart';
import 'login_page.dart';
import 'home_page.dart';
import 'splash_screen.dart';
import 'task_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(
    MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => TaskProvider())],
      child: const UniOneApp(),
    ),
  );
}

class UniOneApp extends StatelessWidget {
  const UniOneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark, primarySwatch: Colors.blue),

      // Start the app at the Splash Screen every time
      home: const SplashScreen(),

      // Define named routes for use with Navigator.pushNamed
      routes: {
        '/login': (context) => const LoginPage(),
        '/home': (context) => const HomePage(),
        '/splash': (context) => const SplashScreen(),
      },

      // Global glassmorphism background wrapper
      builder: (context, child) {
        return AppBackground(child: child!);
      },
    );
  }
}
