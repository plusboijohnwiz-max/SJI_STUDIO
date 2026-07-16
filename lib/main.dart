import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/studio_screen.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/community_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'iOS Studio - SJI',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.grey[900],
        appBarTheme: const AppBarTheme(backgroundColor: Colors.blue, foregroundColor: Colors.white),
        brightness: Brightness.dark,
      ),
      home: const HomeScreen(),
      routes: {
        '/studio': (context) => const StudioScreen(),
        '/library': (context) => const LibraryScreen(),
        '/community': (context) => const CommunityScreen(),
      },
    );
  }
}
