import 'package:agrifusion/utils/language_manager.dart';
import 'package:flutter/material.dart';
// Sirf naye 'translator' package ko import kiya hai
import 'package:translator/translator.dart';

class TranslatedText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  const TranslatedText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    // ValueListenableBuilder sunta rahega ki language change hui ya nahi
    return ValueListenableBuilder<String>(
      valueListenable: LanguageManager.instance.selectedLanguage,
      builder: (context, currentLanguage, child) {
        // Agar English select hai, to translate karne ki zaroorat nahi
        if (currentLanguage == 'en') {
          return Text(text, style: style, textAlign: textAlign);
        }
        // FutureBuilder API call ko handle karta hai
        return FutureBuilder<String>(
          // Hum text ko currentLanguage mein translate kar rahe hain
          future: _translateText(text, currentLanguage),
          builder: (context, snapshot) {
            // Jab tak translation ho rahi hai, English text dikhao
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Text(text, style: style, textAlign: textAlign);
            }
            // Error aane par bhi English text dikha do
            if (snapshot.hasError || !snapshot.hasData) {
              return Text(text, style: style, textAlign: textAlign);
            }
            // Jab translation mil jaaye, to translated text dikhao
            return Text(snapshot.data!, style: style, textAlign: textAlign);
          },
        );
      },
    );
  }

  // Alag se function banaya taaki code saaf rahe
  Future<String> _translateText(String originalText, String langCode) async {
    // *** YAHAN PAR MAIN CHANGE KIYA GAYA HAI ***
    // Naye package se translate karne ka tareeka
    final translator = GoogleTranslator();
    var translation = await translator.translate(originalText, to: langCode);
    return translation.text;
  }
}
