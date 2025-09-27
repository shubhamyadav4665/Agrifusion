import 'package:agrifusion/screens/buyer_home_page.dart';
import 'package:agrifusion/screens/my_contracts_page.dart';
import 'package:agrifusion/screens/profile_page.dart';
import 'package:flutter/material.dart';

import 'package:agrifusion/utils/language_manager.dart';
import 'package:translator/translator.dart';

class BuyerDashboardScreen extends StatefulWidget {
  const BuyerDashboardScreen({super.key});

  @override
  State<BuyerDashboardScreen> createState() => _BuyerDashboardScreenState();
}

class _BuyerDashboardScreenState extends State<BuyerDashboardScreen> {
  int _selectedIndex = 0;

  static final List<Widget> _pages = <Widget>[
    const BuyerHomePage(),
    const MyContractsPage(),
    const ProfilePage(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: TranslatedBottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}


class TranslatedBottomNavigationBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const TranslatedBottomNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  Future<List<String>> _translateLabels(List<String> labels, String langCode) async {
    if (langCode == 'en') {
      return labels;
    }
    final translator = GoogleTranslator();
    final translations = await Future.wait(
      labels.map((label) => translator.translate(label, to: langCode)),
    );
    return translations.map((t) => t.text).toList();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LanguageManager.instance.selectedLanguage,
      builder: (context, langCode, child) {
        return FutureBuilder<List<String>>(
          future: _translateLabels(['Home', 'My Contracts', 'Profile'], langCode),
          builder: (context, snapshot) {
            List<String> labels = ['Home', 'My Contracts', 'Profile'];
            if (snapshot.connectionState == ConnectionState.done && snapshot.hasData) {
              labels = snapshot.data!;
            }

            return BottomNavigationBar(
              currentIndex: currentIndex,
              onTap: onTap,
              items: <BottomNavigationBarItem>[
                BottomNavigationBarItem(
                  icon: const Icon(Icons.home_outlined),
                  activeIcon: const Icon(Icons.home),
                  label: labels[0],
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.article_outlined),
                  activeIcon: const Icon(Icons.article),
                  label: labels[1],
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.person_outline),
                  activeIcon: const Icon(Icons.person),
                  label: labels[2],
                ),
              ],
            );
          },
        );
      },
    );
  }
}