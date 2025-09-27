import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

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

class BuyerRegistrationScreen extends StatefulWidget {
  const BuyerRegistrationScreen({super.key});
  @override
  BuyerRegistrationScreenState createState() => BuyerRegistrationScreenState();
}

class BuyerRegistrationScreenState extends State<BuyerRegistrationScreen> {
  int _currentStep = 0;
  String? _selectedGender;
  bool _isLoading = false;

  final List<GlobalKey<FormState>> _formKeys = [
    GlobalKey<FormState>(),
    GlobalKey<FormState>(),
    GlobalKey<FormState>()
  ];

  final _nameController = TextEditingController();
  final _contactController = TextEditingController();
  final _emailController = TextEditingController();
  final _aadharController = TextEditingController();
  final _businessNameController = TextEditingController();
  final _gstController = TextEditingController();
  final _productsInterestController = TextEditingController();
  final _homeStateController = TextEditingController();
  final _homeDistrictController = TextEditingController();
  final _homeVillageController = TextEditingController();
  final _homePincodeController = TextEditingController();
  final _shopStateController = TextEditingController();
  final _shopDistrictController = TextEditingController();
  final _shopVillageController = TextEditingController();
  final _shopPincodeController = TextEditingController();
  final _passwordController = TextEditingController();

  final List<String> _genders = ['Male', 'Female', 'Other'];
  List<String> _translatedGenders = [];
  bool _isTranslatingGenders = true;

  @override
  void initState() {
    super.initState();
    _translateDropdowns();
  }

  Future<void> _translateDropdowns() async {
    final langCode = LanguageManager.instance.selectedLanguage.value;
    if (langCode == 'en') {
      _translatedGenders = List.from(_genders);
    } else {
      final translator = GoogleTranslator();
      final List<Future<Translation>> translationFutures =
          _genders.map((g) => translator.translate(g, to: langCode)).toList();
      final translations = await Future.wait(translationFutures);
      _translatedGenders = translations.map((t) => t.text).toList();
    }
    if (mounted) {
      setState(() {
        _isTranslatingGenders = false;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _emailController.dispose();
    _aadharController.dispose();
    _businessNameController.dispose();
    _gstController.dispose();
    _productsInterestController.dispose();
    _homeStateController.dispose();
    _homeDistrictController.dispose();
    _homeVillageController.dispose();
    _homePincodeController.dispose();
    _shopStateController.dispose();
    _shopDistrictController.dispose();
    _shopVillageController.dispose();
    _shopPincodeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKeys[0].currentState!.validate() ||
        !_formKeys[1].currentState!.validate() ||
        !_formKeys[2].currentState!.validate()) {
      return;
    }
    setState(() => _isLoading = true);

    try {
      UserCredential userCredential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      String uid = userCredential.user!.uid;

      await FirebaseFirestore.instance.collection('buyers').doc(uid).set({
        'uid': uid,
        'name': _nameController.text,
        'contactNo': _contactController.text,
        'email': _emailController.text,
        'aadharCardNo': _aadharController.text,
        'gender': _selectedGender,
        'businessName': _businessNameController.text,
        'gstNo': _gstController.text,
        'productsInterest': _productsInterestController.text.split(','),
        'homeAddress': {
          'state': _homeStateController.text,
          'district': _homeDistrictController.text,
          'villageCity': _homeVillageController.text,
          'pincode': _homePincodeController.text,
        },
        'shopAddress': {
          'state': _shopStateController.text,
          'district': _shopDistrictController.text,
          'villageCity': _shopVillageController.text,
          'pincode': _shopPincodeController.text,
        },
        'role': 'Buyer',
        'createdAt': Timestamp.now(),
      });

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Registration Successful! Please login.'),
          backgroundColor: Colors.green));
      Navigator.of(context).pop();
    } on FirebaseAuthException catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e.message ?? "Error"), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const _TranslatedText('Buyer Registration'),
      ),
      body: Stepper(
        type: StepperType.vertical,
        currentStep: _currentStep,
        onStepContinue: () {
          if (_formKeys[_currentStep].currentState!.validate()) {
            final isLastStep = _currentStep == 2;
            if (isLastStep) {
              _register();
            } else {
              setState(() => _currentStep += 1);
            }
          }
        },
        onStepCancel:
            _currentStep == 0 ? null : () => setState(() => _currentStep -= 1),
        controlsBuilder: (BuildContext context, ControlsDetails details) {
          return Padding(
            padding: const EdgeInsets.only(top: 24.0),
            child: Row(
              children: <Widget>[
                ElevatedButton(
                  onPressed: _isLoading ? null : details.onStepContinue,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white),
                  child: _isLoading && _currentStep == 2
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 3))
                      : _TranslatedText(
                          _currentStep == 2 ? 'REGISTER' : 'CONTINUE'),
                ),
                if (_currentStep != 0)
                  TextButton(
                    onPressed: details.onStepCancel,
                    child: const _TranslatedText('BACK',
                        style: TextStyle(color: Colors.grey)),
                  ),
              ],
            ),
          );
        },
        steps: _buildSteps(),
      ),
    );
  }

  List<Step> _buildSteps() {
    return [
      Step(
        title: const _TranslatedText('Personal Details'),
        content: Form(
          key: _formKeys[0],
          child: Column(children: [
            _buildTextField(_nameController, 'Name (as per Aadhar)'),
            _buildTextField(_contactController, 'Contact No.',
                keyboardType: TextInputType.phone),
            _buildTextField(_emailController, 'Email Address',
                keyboardType: TextInputType.emailAddress),
            _buildTextField(_aadharController, 'Aadhar Card No.',
                keyboardType: TextInputType.number),
            _isTranslatingGenders
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator()))
                : DropdownButtonFormField<String>(
                    decoration: const InputDecoration(labelText: 'Gender'),
                    value: _selectedGender,
                    items: _translatedGenders
                        .map((String value) => DropdownMenuItem<String>(
                            value: _genders[_translatedGenders.indexOf(value)],
                            child: Text(value)))
                        .toList(),
                    onChanged: (newValue) =>
                        setState(() => _selectedGender = newValue),
                    validator: (value) =>
                        value == null ? 'Please select a gender' : null,
                  ),
          ]),
        ),
        isActive: _currentStep >= 0,
        state: _currentStep > 0 ? StepState.complete : StepState.indexed,
      ),
      Step(
        title: const _TranslatedText('Business Details'),
        content: Form(
          key: _formKeys[1],
          child: Column(children: [
            _buildTextField(
                _businessNameController, 'Occupation / Business Name'),
            _buildTextField(_gstController, 'GST Number'),
            _buildTextField(_productsInterestController,
                'Products of Interest (e.g., Wheat)'),
          ]),
        ),
        isActive: _currentStep >= 1,
        state: _currentStep > 1 ? StepState.complete : StepState.indexed,
      ),
      Step(
        title: const _TranslatedText('Address & Security'),
        content: Form(
          key: _formKeys[2],
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const _TranslatedText('Home Address',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black54)),
            _buildTextField(_homeStateController, 'State'),
            _buildTextField(_homeDistrictController, 'District'),
            _buildTextField(_homeVillageController, 'Village/City'),
            _buildTextField(_homePincodeController, 'Pincode',
                keyboardType: TextInputType.number),
            const SizedBox(height: 16),
            const _TranslatedText('Shop Address',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black54)),
            _buildTextField(_shopStateController, 'State'),
            _buildTextField(_shopDistrictController, 'District'),
            _buildTextField(_shopVillageController, 'Village/City'),
            _buildTextField(_shopPincodeController, 'Pincode',
                keyboardType: TextInputType.number),
            const SizedBox(height: 16),
            _buildTextField(_passwordController, 'Password', obscureText: true),
          ]),
        ),
        isActive: _currentStep >= 2,
      ),
    ];
  }

  Widget _buildTextField(TextEditingController controller, String label,
      {TextInputType? keyboardType, bool obscureText = false}) {    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
        keyboardType: keyboardType,
        obscureText: obscureText,
        validator: (value) {
          if (value == null || value.isEmpty) return 'This field is required';
          if (label == 'Contact No.' && value.length != 10)
            return 'Must be 10 digits';
          if (label == 'Aadhar Card No.' && value.length != 12)
            return 'Must be 12 digits';
          if (label == 'Pincode' && value.length != 6)
            return 'Must be 6 digits';
          if (label == 'GST Number' && value.length != 15)
            return 'Must be 15 characters';
          if (label == 'Password' && value.length < 6)
            return 'Must be at least 6 characters';
          if (label == 'Email Address' &&
              !RegExp(r'\S+@\S+\.\S+').hasMatch(value))
            return 'Please enter a valid email';
          return null;
        },
      ),
    );
  }
}
