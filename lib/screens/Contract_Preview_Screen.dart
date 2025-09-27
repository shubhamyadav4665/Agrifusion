// lib/screens/ContractPreviewScreen.dart (FINAL & UPDATED)

import 'package:agrifusion/screens/buyer_dashboard_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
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


class ContractPreviewScreen extends StatefulWidget {
  final Map<String, dynamic> cropData;
  final String cropId;
  final double buyerQuantity;
  final double buyerPrice;

  const ContractPreviewScreen({
    Key? key,
    required this.cropData,
    required this.cropId,
    required this.buyerQuantity,
    required this.buyerPrice,
  }) : super(key: key);

  @override
  _ContractPreviewScreenState createState() => _ContractPreviewScreenState();
}

class _ContractPreviewScreenState extends State<ContractPreviewScreen> {
  bool _isLoading = false;
  
  Future<String> tr(String text) async {
    final langCode = LanguageManager.instance.selectedLanguage.value;
    if (langCode == 'en' || text.isEmpty) {
      return text;
    }
    final translator = GoogleTranslator();
    try {
      return (await translator.translate(text, to: langCode)).text;
    } catch (e) {
      return text;
    }
  }

  Future<String> _generateContractText(
      Map<String, dynamic> farmerData, Map<String, dynamic> buyerData) async {
    final double totalAmount = widget.buyerQuantity * widget.buyerPrice;
    final double advanceAmount = totalAmount * 0.40; // 40% advance
    final String harvestDate = (widget.cropData['harvestDate'] as Timestamp?)
            ?.toDate()
            .toLocal()
            .toString()
            .split(' ')[0] ??
        'N/A';
    final String contractDate =
        DateTime.now().toLocal().toString().split(' ')[0];
    
    return """
${await tr('CROP PURCHASE AGREEMENT')}
================================
${await tr('Date of Agreement')}: $contractDate

${await tr('This agreement is made between')}:

${await tr('Party 1: The Seller (Farmer)')}
- ${await tr('Full Name')}: ${farmerData['name'] ?? 'N/A'}
- ${await tr('Address')}: ${farmerData['farmAddress']?['villageCity'] ?? ''}, ${farmerData['farmAddress']?['district'] ?? ''}
- ${await tr('Contact No')}: ${farmerData['contactNo'] ?? 'N/A'}
- ${await tr('Agrifusion UID')}: ${widget.cropData['farmerId']}

${await tr('AND')}

${await tr('Party 2: The Buyer')}
- ${await tr('Full Name')}: ${buyerData['name'] ?? 'N/A'}
- ${await tr('Address')}: ${buyerData['shopAddress']?['city'] ?? ''}, ${buyerData['shopAddress']?['state'] ?? ''}
- ${await tr('Contact No')}: ${buyerData['contactNo'] ?? 'N/A'}
- ${await tr('Agrifusion UID')}: ${FirebaseAuth.instance.currentUser!.uid}
================================

${await tr('TERMS AND CONDITIONS')}

${await tr('Clause 1: Details of the Crop')}
- ${await tr('Crop Name')}: ${widget.cropData['cropName']}
- ${await tr('Total Quantity')}: ${widget.buyerQuantity} Kg
- ${await tr('Estimated Harvest Date')}: $harvestDate

${await tr('Clause 2: Price and Quantity Fixation')}
- ${await tr('Fixed Price')}: ₹${widget.buyerPrice.toStringAsFixed(2)} ${await tr('per Kg')}.
- ${await tr('Price & Quantity Stability')}: ${await tr('Once this contract is finalized, the agreed-upon price and quantity shall not be changed due to market fluctuations or any other reasons.')}

${await tr('Clause 3: Payment Terms')}
- ${await tr('Advance Payment (40%)')}: ₹${advanceAmount.toStringAsFixed(2)} ${await tr('to be paid upon signing this contract.')}
- ${await tr('Final Payment')}: ${await tr('The remaining amount of')} ₹${(totalAmount - advanceAmount).toStringAsFixed(2)} ${await tr('shall be paid within 48 hours of successful delivery and quality inspection.')}

... (Baaki ka contract text same rahega) ...

${await tr('DISCLAIMER')}: ${await tr('This is a legally binding digital agreement. Agrifusion is a platform provider and is not liable for any disputes.')}
""";
  }

  Future<void> _sendContractRequest(Map<String, dynamic> farmerData, Map<String, dynamic> buyerData) async {
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("Buyer not logged in!");

      await FirebaseFirestore.instance.collection('offers').add({
        'cropId': widget.cropId,
        'farmerId': widget.cropData['farmerId'],
        'buyerId': user.uid,
        'quantity': widget.buyerQuantity,
        'price': widget.buyerPrice,
        'status': 'pending',
        'requestSentAt': FieldValue.serverTimestamp(),
        'cropDetails': widget.cropData,
        'farmerName': farmerData['name'] ?? 'N/A',
        'buyerName': buyerData['name'] ?? 'N/A',
        'cropName': widget.cropData['cropName'],
        'originalQuantity': widget.cropData['quantity'],
        'offeredQuantity': widget.buyerQuantity,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Offer has been sent to the farmer!'),
            backgroundColor: Colors.green,
          ),
        );
          Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (context) => const BuyerDashboardScreen()),
              (Route<dynamic> route) => false,
);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sending request: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final farmerId = widget.cropData['farmerId'];
    final buyerId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const _TranslatedText("Contract Preview")),
      body: FutureBuilder<List<DocumentSnapshot>>(
        future: Future.wait([
          FirebaseFirestore.instance.collection('farmers').doc(farmerId).get(),
          FirebaseFirestore.instance.collection('buyers').doc(buyerId).get(),
        ]),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Firebase Error: ${snapshot.error}"));
          }
          if (!snapshot.hasData || snapshot.data!.length < 2) {
            return const Center(child: _TranslatedText("Could not fetch user data."));
          }
          final farmerDoc = snapshot.data![0];
          final buyerDoc = snapshot.data![1];

          if (!farmerDoc.exists || !buyerDoc.exists) {
            return const Center(child: Text("Error: Farmer or Buyer details not found."));
          }

          final farmerData = farmerDoc.data() as Map<String, dynamic>;
          final buyerData = buyerDoc.data() as Map<String, dynamic>;

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: FutureBuilder<String>(
                    future: _generateContractText(farmerData, buyerData),
                    builder: (context, contractSnapshot) {
                      if (contractSnapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (contractSnapshot.hasError || !contractSnapshot.hasData) {
                        return const _TranslatedText('Could not generate contract.');
                      }
                      return Text(
                        contractSnapshot.data!,
                        style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13.5,
                            color: Colors.grey[850],
                            height: 1.5),
                      );
                    },
                  )
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => _sendContractRequest(farmerData, buyerData),
                          child: const _TranslatedText(
                              'I Agree & Send Offer',
                              style: TextStyle(fontSize: 16)),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
