// lib/screens/buyer_details_screen.dart (FINAL UPDATED CODE)

import 'package:agrifusion/screens/chat_screen.dart';
import 'package:agrifusion/screens/farmer_contract_preview_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:agrifusion/utils/language_manager.dart';
import 'package:translator/translator.dart';


class _TranslatedText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  const _TranslatedText(this.text, {super.key, this.style});
  @override
  Widget build(BuildContext context) {
    final langCode = LanguageManager.instance.selectedLanguage.value;
    if (langCode == 'en') return Text(text, style: style);
    return FutureBuilder<String>(
      future: GoogleTranslator().translate(text, to: langCode).then((t) => t.text),
      builder: (context, snapshot) {
        return Text(snapshot.data ?? text, style: style);
      },
    );
  }
}


class BuyerDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> offerData;
  final String offerId;

  const BuyerDetailsScreen({
    super.key,
    required this.offerData,
    required this.offerId,
  });

  @override
  State<BuyerDetailsScreen> createState() => _BuyerDetailsScreenState();
}

class _BuyerDetailsScreenState extends State<BuyerDetailsScreen> {
  // ## CHANGE: _acceptOffer wala function yahan se HATA diya gaya hai ##
  // Kyunki ab yeh logic FarmerContractPreviewScreen mein hai.

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const _TranslatedText('Buyer Details'),
      ),
      body: FutureBuilder<List<DocumentSnapshot>>(
        // ## CHANGE: Ab hum ek saath Buyer aur Farmer dono ka data la rahe hain ##
        future: Future.wait([
          FirebaseFirestore.instance.collection('buyers').doc(widget.offerData['buyerId']).get(),
          FirebaseFirestore.instance.collection('farmers').doc(widget.offerData['farmerId']).get(),
        ]),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.length < 2 || !snapshot.data![0].exists || !snapshot.data![1].exists) {
            return const Center(child: _TranslatedText('User details not found.'));
          }

          final buyerData = snapshot.data![0].data() as Map<String, dynamic>;
          final farmerData = snapshot.data![1].data() as Map<String, dynamic>;

          return Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Offer Details'),
                  _buildDetailRow('Crop Name:', widget.offerData['cropName'] ?? 'N/A'),
                  _buildDetailRow('Offered Quantity:', '${widget.offerData['offeredQuantity']} Kg'),
                  _buildDetailRow('Offered Price:', '₹${widget.offerData['price']} per Kg'),
                  const SizedBox(height: 24),
                  
                  _buildSectionTitle('Buyer Information'),
                  _buildDetailRow('Full Name:', buyerData['name'] ?? 'N/A'),
                  _buildDetailRow('Contact Number:', buyerData['contactNo'] ?? 'N/A'),
                  _buildDetailRow('Business Name:', buyerData['businessName'] ?? 'N/A'),
                  _buildDetailRow('District:', buyerData['homeAddress']?['district'] ?? 'N/A'),
                  _buildDetailRow('Village/City:', buyerData['homeAddress']?['villageCity'] ?? 'N/A'),
                ],
              ),
            ),
            bottomNavigationBar: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.chat_bubble_outline),
                        label: const _TranslatedText('Chat with Buyer'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: Colors.green),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ChatScreen(
                                receiverEmail: buyerData['email'] ?? widget.offerData['buyerName'],
                                receiverId: widget.offerData['buyerId'],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.description_outlined),
                        label: const _TranslatedText('Preview Contract'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        // ## CHANGE: Ab yeh button nayi screen kholega ##
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => FarmerContractPreviewScreen(
                                offerData: widget.offerData,
                                offerId: widget.offerId,
                                buyerData: buyerData,
                                farmerData: farmerData,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return _TranslatedText(
      title,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TranslatedText(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}