import 'package:flutter/foundation.dart';

// Yeh class poore app mein language ko manage karegi
class LanguageManager {
  // Singleton pattern to ensure only one instance exists
  LanguageManager._privateConstructor();
  static final LanguageManager instance = LanguageManager._privateConstructor();

  // ValueNotifier ka use karenge taaki jab language change ho, to UI update ho jaaye
  // Default language 'en' (English) set kar rahe hain
  final ValueNotifier<String> selectedLanguage = ValueNotifier('en');

  // Yeh function language change karne ke kaam aayega
  void changeLanguage(String languageCode) {
    selectedLanguage.value = languageCode;
  }
}