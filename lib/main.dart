// main.dart (Updated)

import 'package:agrifusion/screens/language_selection_screen.dart'; // <-- Ise change kiya hai
import 'package:agrifusion/utils/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Agrifusion',
      debugShowCheckedModeBanner: false,

      theme: AppTheme.mainTheme,

      // Yahan WelcomeScreen ki jagah LanguageSelectionScreen kar diya hai
      home: const LanguageSelectionScreen(),
    );
  }
}
