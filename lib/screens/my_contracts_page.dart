
import 'package:flutter/material.dart';

// Translation ke liye zaroori imports
import 'package:agrifusion/utils/language_manager.dart';
import 'package:translator/translator.dart';


class _TranslatedText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  static final _translator = GoogleTranslator();

  const _TranslatedText(this.text, {super.key, this.style, this.textAlign});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LanguageManager.instance.selectedLanguage,
      builder: (context, currentLanguage, child) {
        if (currentLanguage == 'en') {
          return Text(text, style: style, textAlign: textAlign);
        }
        return FutureBuilder<String>(
          future: _translator.translate(text, to: currentLanguage).then((t) => t.text),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting || !snapshot.hasData || snapshot.hasError) {
              return Text(text, style: style, textAlign: textAlign);
            }
            return Text(snapshot.data!, style: style, textAlign: textAlign);
          },
        );
      },
    );
  }
}


class MyContractsPage extends StatelessWidget {
  const MyContractsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const _TranslatedText('My Contracts'),
          bottom: const TabBar(
            tabs: [
              Tab(child: _TranslatedText('Active Contracts')),
              Tab(child: _TranslatedText('Past Contracts')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ListView.builder(
              itemCount: 3,
              itemBuilder: (context, index) =>
                  const ContractCard(isActive: true),
            ),
            ListView.builder(
              itemCount: 5,
              itemBuilder: (context, index) =>
                  const ContractCard(isActive: false),
            ),
          ],
        ),
      ),
    );
  }
}


class ContractCard extends StatelessWidget {
  final bool isActive;
  const ContractCard({super.key, required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        title: const Row(
          children: [
            _TranslatedText('Crop Name: '),
            Text('Organic Wheat'),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
             const Row(
              children: [
                _TranslatedText('Farmer: '),
                Text('Farmer Name'),
              ],
            ),
            Wrap( 
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const _TranslatedText('Quantity: '),
                const Text('500 kg | '),
                const _TranslatedText('Price: '),
                const Text('₹1,25,000'),
              ],
            ),
            const Row(
              children: [
                _TranslatedText('Date: '),
                Text('15 Sep 2025 - 20 Sep 2025'),
              ],
            ),
            const SizedBox(height: 4),
            Chip(
              label: _TranslatedText(isActive ? 'Status: Ongoing' : 'Status: Completed'),
              backgroundColor:
                  isActive ? Colors.blue.shade100 : Colors.green.shade100,
            ),
          ],
        ),
      ),
    );
  }
}