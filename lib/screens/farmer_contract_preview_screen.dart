// lib/screens/farmer_contract_preview_screen.dart (ERROR FIXED)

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
      future:
          GoogleTranslator().translate(text, to: langCode).then((t) => t.text),
      builder: (context, snapshot) {
        return Text(snapshot.data ?? text, style: style);
      },
    );
  }
}

class FarmerContractPreviewScreen extends StatefulWidget {
  final Map<String, dynamic> offerData;
  final Map<String, dynamic> buyerData;
  final Map<String, dynamic> farmerData;
  final String offerId;

  const FarmerContractPreviewScreen({
    super.key,
    required this.offerData,
    required this.buyerData,
    required this.farmerData,
    required this.offerId,
  });

  @override
  State<FarmerContractPreviewScreen> createState() =>
      _FarmerContractPreviewScreenState();
}

class _FarmerContractPreviewScreenState
    extends State<FarmerContractPreviewScreen> {
  bool _isLoading = false;

  Future<void> _acceptOfferAndFinalize() async {
    setState(() => _isLoading = true);
    final FirebaseFirestore firestore = FirebaseFirestore.instance;

    try {
      await firestore.runTransaction((transaction) async {
        final cropRef =
            firestore.collection('crops').doc(widget.offerData['cropId']);
        final offerRef = firestore.collection('offers').doc(widget.offerId);

        final cropSnapshot = await transaction.get(cropRef);
        if (!cropSnapshot.exists) throw Exception("Crop does not exist!");

        final currentQuantity = cropSnapshot.data()!['quantity'] as num;
        final offeredQuantity = widget.offerData['offeredQuantity'] as num;

        if (currentQuantity < offeredQuantity)
          throw Exception("Not enough quantity available.");

        final newQuantity = currentQuantity - offeredQuantity;

        transaction.update(cropRef, {'quantity': newQuantity});
        transaction.update(offerRef, {'status': 'accepted'});

        final contractRef = firestore.collection('contracts').doc();
        transaction.set(contractRef, {
          'cropId': widget.offerData['cropId'],
          'farmerId': widget.offerData['farmerId'],
          'buyerId': widget.offerData['buyerId'],
          'cropName': widget.offerData['cropName'],
          'quantity': offeredQuantity,
          'price': widget.offerData['price'],
          'status': 'active',
          'acceptedAt': FieldValue.serverTimestamp(),
          'cropDetails': widget.offerData['cropDetails'],
          'buyerName': widget.offerData['buyerName'],
          'farmerName': widget.offerData['farmerName'],
        });

        final notificationRef = firestore.collection('notifications').doc();
        transaction.set(notificationRef, {
          'userId': widget.offerData['buyerId'],
          'title': 'Offer Accepted! 🎉',
          'body':
              'Your offer for ${widget.offerData['cropName']} has been accepted by ${widget.offerData['farmerName']}.',
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
          'type': 'contract_accepted',
        });
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Offer accepted! New contract has been created.'),
          backgroundColor: Colors.green,
        ));
        int count = 0;
        Navigator.of(context).popUntil((_) => count++ >= 2);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<String> tr(String text) async {
    final langCode = LanguageManager.instance.selectedLanguage.value;
    if (langCode == 'en' || text.isEmpty) return text;
    final translator = GoogleTranslator();
    try {
      return (await translator.translate(text, to: langCode)).text;
    } catch (e) {
      return text;
    }
  }

  Future<String> _generateContractText() async {
    // ## YAHAN ERROR THA - ISE THEEK KAR DIYA GAYA HAI ##
    final double totalAmount = ((widget.offerData['offeredQuantity'] as num) *
            (widget.offerData['price'] as num))
        .toDouble();
    final double advanceAmount = totalAmount * 0.40;
    final String harvestDate =
        (widget.offerData['cropDetails']['harvestDate'] as Timestamp?)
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
- ${await tr('Full Name')}: ${widget.farmerData['name'] ?? 'N/A'}
- ${await tr('Address')}: ${widget.farmerData['farmAddress']?['villageCity'] ?? ''}, ${widget.farmerData['farmAddress']?['district'] ?? ''}
- ${await tr('Contact No')}: ${widget.farmerData['contactNo'] ?? 'N/A'}
- ${await tr('Agrifusion UID')}: ${widget.offerData['farmerId']}

${await tr('AND')}

${await tr('Party 2: The Buyer')}
- ${await tr('Full Name')}: ${widget.buyerData['name'] ?? 'N/A'}
- ${await tr('Address')}: ${widget.buyerData['shopAddress']?['villageCity'] ?? ''}, ${widget.buyerData['shopAddress']?['district'] ?? ''}
- ${await tr('Contact No')}: ${widget.buyerData['contactNo'] ?? 'N/A'}
- ${await tr('Agrifusion UID')}: ${widget.offerData['buyerId']}
================================

${await tr('TERMS AND CONDITIONS')}

${await tr('Clause 1: Details of the Crop')}
- ${await tr('Crop Name')}: ${widget.offerData['cropName']}
- ${await tr('Total Quantity')}: ${widget.offerData['offeredQuantity']} Kg
- ${await tr('Estimated Harvest Date')}: $harvestDate

${await tr('Clause 2: Price and Quantity Fixation')}
- ${await tr('Fixed Price')}: ₹${(widget.offerData['price'] as num).toStringAsFixed(2)} ${await tr('per Kg')}.
- ${await tr('Price & Quantity Stability')}: ${await tr('Once this contract is finalized, the agreed-upon price and quantity shall not be changed due to market fluctuations or any other reasons.')}

${await tr('Clause 3: Payment Terms')}
- ${await tr('Advance Payment (40%)')}: ₹${advanceAmount.toStringAsFixed(2)} ${await tr('to be paid upon signing this contract.')}
- ${await tr('Final Payment')}: ${await tr('The remaining amount of')} ₹${(totalAmount - advanceAmount).toStringAsFixed(2)} ${await tr('shall be paid within 48 hours of successful delivery and quality inspection.')}

${await tr('Clause 4: Cancellation Policy')}
- ${await tr('Cancellation by Farmer')}: ${await tr('If the Farmer cancels this contract for any personal reason (excluding natural disasters), they must refund the entire advance amount to the Buyer within 7 working days.')}
- ${await tr('Cancellation by Buyer')}: ${await tr('If the Buyer cancels this contract for any reason, the advance payment is strictly non-refundable.')}

${await tr('Clause 5: Delivery and Handover')}
- ${await tr('Delivery Location')}: ${await tr('The crop will be delivered at')} ${widget.farmerData['farmAddress']?['villageCity'] ?? await tr('Farmer\'s Location')}.
- ${await tr('Quality Inspection')}: ${await tr('The Buyer has the right to inspect the quality of the crop at the time of delivery.')}

${await tr('Clause 6: Force Majeure (Natural Disaster)')}
- ${await tr('In the event of crop destruction due to flood, drought, fire, pest attack, or other acts of God beyond the Farmer\'s control, the Farmer must notify Agrifusion within 48 hours.')}
- ${await tr('The Agrifusion team will verify the claim. If the claim is found to be genuine, this contract will be considered void, and the Farmer will refund the advance payment to the Buyer.')}

${await tr('Clause 7: Dispute Resolution')}
- ${await tr('Any disputes arising from this agreement shall be resolved through mutual discussion. If unresolved, the matter will fall under the jurisdiction of the courts in Surat, Gujarat.')}

${await tr('Clause 8: Arrangement of Transport')}
- ${await tr('The responsibility for arranging the necessary vehicle (e.g., truck, tempo) for transportation shall lie with the Buyer.')}

${await tr('Clause 9: Process After Rejection of Goods')}
- ${await tr('If the Buyer rejects the crop based on poor quality, the Farmer must collect the rejected goods from the delivery location within 24 hours.')}

${await tr('Clause 10: Official Communication Channel')}
- ${await tr('All official communication, modifications, or complaints related to this contract must be made exclusively through the Agrifusion App Chat feature.')}

${await tr('Clause 11: Partial Acceptance')}
- ${await tr('The Buyer has the right to partially accept the goods that meet the quality standards and reject the rest. Payment will be made on a pro-rata basis for the accepted quantity only.')}

${await tr('DISCLAIMER')}: ${await tr('This is a legally binding digital agreement. Agrifusion is a platform provider and is not liable for any disputes.')}
""";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const _TranslatedText('Final Contract Preview'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: FutureBuilder<String>(
          future: _generateContractText(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return const Center(
                  child: _TranslatedText('Could not generate contract.'));
            }
            return Text(
              snapshot.data!,
              style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13.5,
                  color: Colors.grey[850],
                  height: 1.5),
            );
          },
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(12.0),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : ElevatedButton.icon(
                icon: const Icon(Icons.gavel),
                label: const _TranslatedText('Accept & Finalize Contract'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _acceptOfferAndFinalize,
              ),
      ),
    );
  }
}
