import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
          future:
              _translator.translate(text, to: currentLanguage).then((t) => t.text),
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

class MakeContractDialog extends StatefulWidget {
  final double availableQuantity;
  final double farmerPrice;
  final Function(double quantity, double price) onPreview;

  const MakeContractDialog({
    Key? key,
    required this.availableQuantity,
    required this.farmerPrice,
    required this.onPreview,
  }) : super(key: key);

  @override
  _MakeContractDialogState createState() => _MakeContractDialogState();
}

class _MakeContractDialogState extends State<MakeContractDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _quantityController;
  late TextEditingController _priceController;

  @override
  void initState() {
    super.initState();
    _quantityController = TextEditingController();
    _priceController =
        TextEditingController(text: widget.farmerPrice.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();

    final isValid = _formKey.currentState?.validate() ?? false;

    if (!isValid) {
      return;
    }

    final enteredQuantity = double.tryParse(_quantityController.text);
    final enteredPrice = double.tryParse(_priceController.text);

    if (enteredQuantity == null || enteredPrice == null) {
      return;
    }

    widget.onPreview(enteredQuantity, enteredPrice);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const _TranslatedText('Make a Contract'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _quantityController,
              decoration: InputDecoration(
                labelText: 'How much quantity do you need? (Kg)',
                hintText: 'Available: ${widget.availableQuantity} Kg',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))
              ],
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter quantity';
                }
                final quantity = double.tryParse(value);
                if (quantity == null) {
                  return 'Enter a valid number';
                }
                if (quantity > widget.availableQuantity) {
                  return 'Cannot exceed available quantity';
                }
                if (quantity <= 0) {
                  return 'Quantity must be greater than 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _priceController,
              decoration: InputDecoration(
                labelText: 'At what price will you buy? (₹/Kg)',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))
              ],
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter price';
                }
                final price = double.tryParse(value);
                if (price == null || price <= 0) {
                  return 'Enter a valid price';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const _TranslatedText('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          onPressed: _submit,
          child: const _TranslatedText('Preview Contract'),
        ),
      ],
    );
  }
}