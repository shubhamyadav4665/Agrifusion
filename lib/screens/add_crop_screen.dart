import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:agrifusion/utils/language_manager.dart';
import 'package:translator/translator.dart';
class _TranslatedText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  static final _translator = GoogleTranslator();
  const _TranslatedText(this.text, {this.style, this.textAlign});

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

class AddCropScreen extends StatefulWidget {
  final VoidCallback onCropAdded;
  const AddCropScreen({super.key, required this.onCropAdded});

  @override
  State<AddCropScreen> createState() => _AddCropScreenState();
}

class _AddCropScreenState extends State<AddCropScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cropNameController = TextEditingController();
  final _quantityController = TextEditingController();
  final _priceController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _selectedCategory;
  String? _selectedUnit;
  DateTime? _harvestDate;
  bool _isLoading = false;

  final List<String> _categories = [
    'Vegetable',
    'Fruit',
    'Grain',
    'Spice',
    'Other'
  ];
  final List<String> _units = ['kg', 'Quintal', 'Ton'];

  List<String> _translatedCategories = [];
  bool _isTranslatingCategories = true;

  @override
  void initState() {
    super.initState();
    _translateDropdowns();
  }

  Future<void> _translateDropdowns() async {
    final langCode = LanguageManager.instance.selectedLanguage.value;
    if (langCode == 'en') {
      _translatedCategories = List.from(_categories);
    } else {
      final translator = GoogleTranslator();
      final List<Future<Translation>> translationFutures = _categories
          .map((c) => translator.translate(c, to: langCode))
          .toList();
      final translations = await Future.wait(translationFutures);
      _translatedCategories = translations.map((t) => t.text).toList();
    }
    setState(() {
      _isTranslatingCategories = false;
    });
  }

  @override
  void dispose() {
    _cropNameController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _harvestDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _harvestDate) {
      setState(() {
        _harvestDate = picked;
      });
    }
  }

  Future<void> _submitCrop() async {
    if (!_formKey.currentState!.validate() || _harvestDate == null) {
      if (_harvestDate == null && mounted) {
        // NOTE: SnackBar messages are not translated in this step.
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select a harvest date.')));
      }
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _isLoading = true);

    try {
      final farmerDoc = await FirebaseFirestore.instance
          .collection('farmers')
          .doc(user.uid)
          .get();
      final farmerName = farmerDoc.data()?['name'] ?? 'Anonymous Farmer';

      await FirebaseFirestore.instance.collection('crops').add({
        'cropName': _cropNameController.text,
        'category': _selectedCategory,
        'price': double.tryParse(_priceController.text) ?? 0,
        'quantity': double.tryParse(_quantityController.text) ?? 0,
        'unit': _selectedUnit,
        'location': _locationController.text,
        'description': _descriptionController.text,
        'harvestDate': Timestamp.fromDate(_harvestDate!),
        'farmerId': user.uid,
        'farmerName': farmerName,
        'createdAt': Timestamp.now(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Crop added successfully!'),
            backgroundColor: Colors.green));
        widget.onCropAdded();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Failed to add crop: $e'),
            backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.green.shade50,
      appBar: AppBar(
        title: const _TranslatedText("Add New Crop"),
        backgroundColor: Colors.green.shade800,
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ElevatedButton(
          onPressed: _isLoading ? null : _submitCrop,
          child: _isLoading
              ? const CircularProgressIndicator(color: Colors.white)
              : const _TranslatedText('Submit Crop'),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _cropNameController,
                decoration: const InputDecoration(
                    labelText: 'Product Name *',
                    hintText: 'e.g., Fresh Tomatoes',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.grass)),
                validator: (value) =>
                    value!.isEmpty ? 'Product name is required' : null,
              ),
              const SizedBox(height: 16),

              _isTranslatingCategories
                  ? const Center(child: CircularProgressIndicator())
                  : DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                          labelText: 'Category *',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.category)),
                      value: _selectedCategory,
                      hint: const Text(
                          'Select category'), 
                      items: _translatedCategories.map((String category) {
                        final originalCategory = _categories[
                            _translatedCategories.indexOf(category)];
                        return DropdownMenuItem(
                            value: originalCategory, child: Text(category));
                      }).toList(),
                      onChanged: (newValue) =>
                          setState(() => _selectedCategory = newValue),
                      validator: (value) =>
                          value == null ? 'Category is required' : null,
                    ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _priceController,
                decoration: const InputDecoration(
                    labelText: 'Price per Kg (₹) *',
                    border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value!.isEmpty) return 'Price is required';
                  if (double.tryParse(value) == null)
                    return 'Please enter a valid number';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _quantityController,
                      decoration: const InputDecoration(
                          labelText: 'Quantity *',
                          border: OutlineInputBorder()),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value!.isEmpty) return 'Quantity is required';
                        if (double.tryParse(value) == null)
                          return 'Please enter a valid number';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                          labelText: 'Unit *', border: OutlineInputBorder()),
                      value: _selectedUnit,
                      // The units are simple and common, so we are not translating them
                      items: _units
                          .map((String unit) =>
                              DropdownMenuItem(value: unit, child: Text(unit)))
                          .toList(),
                      onChanged: (newValue) =>
                          setState(() => _selectedUnit = newValue),
                      validator: (value) =>
                          value == null ? 'Unit is required' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(
                    labelText: 'Location *',
                    hintText: 'e.g., Udhna, Surat',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.location_on)),
                validator: (value) =>
                    value!.isEmpty ? 'Location is required' : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Describe your product quality, etc.',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.description)),
                maxLines: 3,
              ),
              const SizedBox(height: 16),

              OutlinedButton.icon(
                icon: const Icon(Icons.calendar_today),
                label: _harvestDate == null
                    ? const _TranslatedText(
                        'Select Harvest/Availability Date *')
                    : _TranslatedText(
                        'Harvest Date: ${DateFormat.yMMMd().format(_harvestDate!)}',
                      ),
                onPressed: () => _selectDate(context),
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }
}
