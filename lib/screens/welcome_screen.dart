import 'package:flutter/material.dart';
import 'package:agrifusion/screens/farmer_login_screen.dart';
import 'package:agrifusion/screens/buyer_login_screen.dart';

import 'package:agrifusion/utils/language_manager.dart';
import 'package:translator/translator.dart';

class _TranslatedText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  static final _translator = GoogleTranslator();

  const _TranslatedText(this.text, {this.style, this.textAlign});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LanguageManager.instance.selectedLanguage,
      builder: (context, currentLanguage, child) { 
        if (currentLanguage == 'en') {
          return Text(text, style: style, textAlign: textAlign);
        }
        return FutureBuilder<String>(
          future: _translator
              .translate(text, to: currentLanguage)
              .then((t) => t.text),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Text(text, style: style, textAlign: textAlign);
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return Text(text, style: style, textAlign: textAlign);
            }
            return Text(snapshot.data!, style: style, textAlign: textAlign);
          },
        );
      },
    );
  }
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _navigateToFarmerFlow(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const FarmerLoginScreen()),
    );
  }

  void _navigateToBuyerFlow(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const BuyerLoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5EFE6),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Image.asset('assets/images/agro_logo.png', height: 150),
                const SizedBox(height: 30),
                const _TranslatedText(
                  'Welcome to AgroFusion',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF43553A)),
                ),
                const SizedBox(height: 40),
                const _TranslatedText(
                  'Choose Your Role',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87),
                ),
                const SizedBox(height: 20),
                _RoleSelectionButton(
                  icon: Icons.agriculture_outlined,
                  title: 'I am a Farmer',
                  onTap: () => _navigateToFarmerFlow(context),
                ),
                const SizedBox(height: 16),
                _RoleSelectionButton(
                  icon: Icons.shopping_bag_outlined,
                  title: 'I am a Buyer',
                  onTap: () => _navigateToBuyerFlow(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleSelectionButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _RoleSelectionButton(
      {required this.icon, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton.icon(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF4CAF50),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 5,
        ),
        icon: Icon(icon, size: 28),
        label: _TranslatedText(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
