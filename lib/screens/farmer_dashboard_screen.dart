
import 'package:flutter/material.dart';
import 'package:agrifusion/screens/add_crop_screen.dart';
import 'package:agrifusion/screens/buyer_requests_feed_screen.dart';
import 'package:agrifusion/screens/farmer_profile_page.dart';

import 'package:agrifusion/utils/language_manager.dart';
import 'package:translator/translator.dart';

class FarmerDashboardScreen extends StatefulWidget {
  final String userRole;
  const FarmerDashboardScreen({super.key, required this.userRole});

  @override
  State<FarmerDashboardScreen> createState() => _FarmerDashboardScreenState();
}

class _FarmerDashboardScreenState extends State<FarmerDashboardScreen> {
  int _selectedIndex = 0;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = <Widget>[
      const BuyerRequestsFeedScreen(),
      AddCropScreen(onCropAdded: () => _onItemTapped(0)),
      FarmerProfilePage(userRole: widget.userRole),
    ];
  }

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
          future: _translateLabels(['Home', 'Add Crop', 'Profile'], langCode),
          builder: (context, snapshot) {
            List<String> labels = ['Home', 'Add Crop', 'Profile'];
            if (snapshot.connectionState == ConnectionState.done && snapshot.hasData) {
              labels = snapshot.data!;
            }

            return BottomNavigationBar(
              type: BottomNavigationBarType.fixed,
              currentIndex: currentIndex,
              onTap: onTap,
              items: <BottomNavigationBarItem>[
                BottomNavigationBarItem(
                  icon: const Icon(Icons.home_outlined),
                  activeIcon: const Icon(Icons.home),
                  label: labels[0],
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.add_circle_outline),
                  activeIcon: const Icon(Icons.add_circle),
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