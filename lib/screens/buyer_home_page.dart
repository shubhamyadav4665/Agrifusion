import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import 'package:agrifusion/screens/crop_details_screen.dart';
import 'package:agrifusion/screens/chat_list_screen.dart';
import 'package:agrifusion/screens/notifications_screen.dart';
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
          future: _translator
              .translate(text, to: currentLanguage)
              .then((t) => t.text),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting ||
                !snapshot.hasData ||
                snapshot.hasError) {
              return Text(text, style: style, textAlign: textAlign);
            }
            return Text(snapshot.data!, style: style, textAlign: textAlign);
          },
        );
      },
    );
  }
}

class BuyerHomePage extends StatelessWidget {
  const BuyerHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const _TranslatedText("Marketplace"),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const NotificationsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ChatListScreen()),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('crops')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(
                child: _TranslatedText('Something went wrong.'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
                child: _TranslatedText('No crops are available right now.'));
          }

          final crops = snapshot.data!.docs;

          return ListView.builder(
            itemCount: crops.length,
            itemBuilder: (context, index) {
              final cropData = crops[index].data() as Map<String, dynamic>;

              final harvestDate = cropData['harvestDate'] as Timestamp?;
              final formattedDate = harvestDate != null
                  ? DateFormat.yMMMd().format(harvestDate.toDate())
                  : 'N/A';

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(cropData['cropName'] ?? 'No Name',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      const Divider(),
                      Row(
                        children: [
                          const _TranslatedText('Farmer: '),
                          Text(cropData['farmerName'] ?? 'N/A'),
                        ],
                      ),
                      Row(
                        children: [
                          const _TranslatedText('Quantity: '),
                          Text('${cropData['quantity'] ?? 'N/A'}'),
                          if (cropData['unit'] != null)
                            Text(' ${cropData['unit']}'),
                        ],
                      ),
                      Row(
                        children: [
                          const _TranslatedText('Price: '),
                          Text('₹${cropData['price'] ?? 'N/A'} / kg'),
                        ],
                      ),
                      Row(
                        children: [
                          const _TranslatedText('Location: '),
                          Expanded(
                              child: Text(cropData['location'] ?? 'N/A',
                                  overflow: TextOverflow.ellipsis)),
                        ],
                      ),
                      Row(
                        children: [
                          const _TranslatedText('Available from: '),
                          Text(formattedDate),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CropDetailsScreen(
                                  cropData: cropData,
                                  cropId: crops[index].id,
                                ),
                              ),
                            );
                          },
                          child: const _TranslatedText('View Details'),
                        ),
                      )
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}