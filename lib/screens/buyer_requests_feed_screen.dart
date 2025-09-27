// lib/screens/buyer_requests_feed_screen.dart (FINAL UPDATED CODE)

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:agrifusion/utils/language_manager.dart';
import 'package:translator/translator.dart';

// ## CHANGE 1: Nayi screen ka import add kiya hai ##
import 'package:agrifusion/screens/buyer_details_screen.dart';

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

class BuyerRequestsFeedScreen extends StatefulWidget {
  const BuyerRequestsFeedScreen({super.key});

  @override
  State<BuyerRequestsFeedScreen> createState() =>
      _BuyerRequestsFeedScreenState();
}

class _BuyerRequestsFeedScreenState extends State<BuyerRequestsFeedScreen> {
  Future<void> _declineOffer(String offerId) async {
    try {
      await FirebaseFirestore.instance
          .collection('offers')
          .doc(offerId)
          .update({'status': 'declined'});

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Offer has been declined.'),
          backgroundColor: Colors.red,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error declining offer: $e')));
      }
    }
  }

  // ## CHANGE 2: _acceptOffer wala function yahan se HATA diya gaya hai ##
  // Kyunki ab yeh logic BuyerDetailsScreen mein hai.

  @override
  Widget build(BuildContext context) {
    final farmer = FirebaseAuth.instance.currentUser;
    if (farmer == null) {
      return const Scaffold(
          body: Center(child: _TranslatedText("Please login again.")));
    }

    return Scaffold(
      appBar: AppBar(
        title: const _TranslatedText("Buyer Offers"),
        actions: [
          IconButton(
              icon: const Icon(Icons.notifications_none), onPressed: () {}),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('offers')
            .where('farmerId', isEqualTo: farmer.uid)
            .where('status', isEqualTo: 'pending')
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
                child: _TranslatedText('You have no new counter-offers.'));
          }

          final offers = snapshot.data!.docs;

          return ListView.builder(
            itemCount: offers.length,
            itemBuilder: (context, index) {
              final offerData = offers[index].data() as Map<String, dynamic>;
              final offerId = offers[index].id;

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                elevation: 2,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const _TranslatedText("Counter-Offer from: ",
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF43553A))),
                          Text("${offerData['buyerName'] ?? 'N/A'}",
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF43553A)))
                        ],
                      ),
                      const Divider(),
                      // Baaki details waise hi rahengi...
                      Row(
                        children: [
                           const _TranslatedText("Crop: "),
                           Text("${offerData['cropName'] ?? 'N/A'}"),
                        ],
                      ),
                       Row(
                        children: [
                          const _TranslatedText('New Offered Quantity: '),
                          Text(
                            '${offerData['offeredQuantity'] ?? 'N/A'}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                                fontSize: 16),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                              onPressed: () => _declineOffer(offerId),
                              child: const _TranslatedText("Decline",
                                  style: TextStyle(color: Colors.red))),
                          const SizedBox(width: 8),

                          // ## CHANGE 3: Accept button ka logic badal gaya hai ##
                          ElevatedButton(
                              onPressed: () {
                                // Ab yeh seedha nayi screen par navigate karega
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => BuyerDetailsScreen(
                                      offerData: offerData,
                                      offerId: offerId,
                                    ),
                                  ),
                                );
                              },
                              child: const _TranslatedText("View Details")),
                        ],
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