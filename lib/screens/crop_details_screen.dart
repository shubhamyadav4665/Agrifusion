// lib/screens/crop_details_screen.dart (FINAL CODE WITH CHAT BUTTON)

import 'package:agrifusion/screens/contract_preview_screen.dart';
import 'package:agrifusion/screens/widgets/make_contract_dialog.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:agrifusion/utils/language_manager.dart';
import 'package:translator/translator.dart';
import 'package:agrifusion/screens/chat_screen.dart';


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


class CropDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> cropData;
  final String cropId;

  const CropDetailsScreen({
    super.key,
    required this.cropData,
    required this.cropId,
  });

  @override
  State<CropDetailsScreen> createState() => _CropDetailsScreenState();
}

class _CropDetailsScreenState extends State<CropDetailsScreen> {
  void _showMakeContractDialog(BuildContext context) {
    try {
      final dynamic quantityValue = widget.cropData['quantity'];
      final dynamic priceValue = widget.cropData['price'];

      final double availableQuantity =
          double.tryParse(quantityValue.toString()) ?? 0.0;
      final double farmerPrice = double.tryParse(priceValue.toString()) ?? 0.0;
      
      if (availableQuantity <= 0 || farmerPrice <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content:
                  _TranslatedText('Crop data is invalid. Quantity or Price is 0.')),
        );
        return;
      }
      
      showDialog(
        context: context,
        builder: (_) => MakeContractDialog(
          availableQuantity: availableQuantity,
          farmerPrice: farmerPrice,
          onPreview: (quantity, price) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ContractPreviewScreen(
                  cropData: widget.cropData,
                  cropId: widget.cropId,
                  buyerQuantity: quantity,
                  buyerPrice: price,
                ),
              ),
            );
          },
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: _TranslatedText('Error opening dialog: ${e.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.cropData['cropName'] ?? 'Crop Details'),
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('farmers')
            .doc(widget.cropData['farmerId'])
            .get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: _TranslatedText('Farmer details not found.'));
          }

          final farmerData = snapshot.data!.data() as Map<String, dynamic>;

          return Scaffold(
             body: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _TranslatedText(
                    'Farmer Details',
                    style: TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal),
                  ),
                  const SizedBox(height: 8),
                  _buildTranslatedDetailRow('Full Name:', farmerData['name'] ?? 'N/A'),
                  _buildTranslatedDetailRow(
                      'Contact Number:', farmerData['contactNo'] ?? 'N/A'),
                  _buildTranslatedDetailRow('District:',
                      farmerData['homeAddress']?['district'] ?? 'N/A'),
                  _buildTranslatedDetailRow('Village:',
                      farmerData['homeAddress']?['villageCity'] ?? 'N/A'),
                  
                  const SizedBox(height: 24),
                  const _TranslatedText(
                    'Crop Details',
                     style: TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal),
                  ),
                   const SizedBox(height: 8),
                  _buildTranslatedDetailRow(
                      'Crop Name:', widget.cropData['cropName'] ?? 'N/A'),
                  _buildTranslatedDetailRow(
                      'Available Quantity:', '${widget.cropData['quantity']} ${widget.cropData['unit'] ?? ''}'),
                  _buildTranslatedDetailRow(
                      'Price:', '₹${widget.cropData['price']} / ${widget.cropData['unit'] ?? ''}'),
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
                      label: const _TranslatedText('Chat'),
                       style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                         side: const BorderSide(color: Colors.green),
                      ),
                      onPressed: () {
                        final farmerId = farmerData['uid'];
                        final farmerEmail = farmerData['email'];

                        if (farmerId != null && farmerEmail != null) {
                           Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ChatScreen(
                                receiverEmail: farmerEmail,
                                receiverId: farmerId,
                              ),
                            ),
                          );
                        } else {
                           ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Cannot start chat. Farmer details missing.'))
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => _showMakeContractDialog(context),
                      child:
                          const _TranslatedText('Make a Contract', style: TextStyle(fontSize: 16)),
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

  Widget _buildTranslatedDetailRow(String label, String value) {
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