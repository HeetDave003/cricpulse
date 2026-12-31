import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme.dart';
import 'data/firestore_repository.dart';
import 'ui/screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0D1426),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  await Firebase.initializeApp();
  final repo = CricPulseRepository();
  runApp(CricPulseApp(repo: repo));
}

class CricPulseApp extends StatelessWidget {
  const CricPulseApp({super.key, required this.repo});

  final CricPulseRepository repo;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CricPulse',
      debugShowCheckedModeBanner: false,
      theme: buildCricPulseTheme(),
      home: HomeScreen(repo: repo),
    );
  }
}
