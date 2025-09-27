
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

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


class FarmerRegistrationScreen extends StatefulWidget {
  const FarmerRegistrationScreen({super.key});
  @override
  FarmerRegistrationScreenState createState() =>
      FarmerRegistrationScreenState();
}

class FarmerRegistrationScreenState extends State<FarmerRegistrationScreen> {
  int _currentStep = 0;
  bool _isLoading = false;
  File? _sevenTwelveImage;
  File? _farmerPhoto;
  String? _selectedGender;

  final List<GlobalKey<FormState>> _formKeys = [
    GlobalKey<FormState>(),
    GlobalKey<FormState>(),
    GlobalKey<FormState>(),
  ];

  final _nameController = TextEditingController();
  final _contactController = TextEditingController();
  final _aadharController = TextEditingController();
  final _emailController =
      TextEditingController();
  final _passwordController = TextEditingController();
  final _homeStateController = TextEditingController();
  final _homeDistrictController = TextEditingController();
  final _homeVillageController = TextEditingController();
  final _homePincodeController = TextEditingController();
  final _farmStateController = TextEditingController();
  final _farmDistrictController = TextEditingController();
  final _farmVillageController = TextEditingController();
  final _farmPincodeController = TextEditingController();
  final _farmSurveyController = TextEditingController();
  final _cropTypeController = TextEditingController();
  final _farmSizeController = TextEditingController();

  final ImagePicker _picker = ImagePicker();
  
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
      final List<Future<Translation>> translationFutures = _genders.map((g) => translator.translate(g, to: langCode)).toList();
      final translations = await Future.wait(translationFutures);
      _translatedGenders = translations.map((t) => t.text).toList();
    }
    if(mounted) {
      setState(() {
        _isTranslatingGenders = false;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _aadharController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _homeStateController.dispose();
    _homeDistrictController.dispose();
    _homeVillageController.dispose();
    _homePincodeController.dispose();
    _farmStateController.dispose();
    _farmDistrictController.dispose();
    _farmVillageController.dispose();
    _farmPincodeController.dispose();
    _farmSurveyController.dispose();
    _cropTypeController.dispose();
    _farmSizeController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(
      ImageSource source, Function(File) onImagePicked) async {
    final pickedFile = await _picker.pickImage(source: source);
    if (pickedFile != null) {
      setState(() => onImagePicked(File(pickedFile.path)));
    }
  }

  Future<String> _uploadImageToFirebase(File image, String path) async {
    final ref = FirebaseStorage.instance.ref().child(path);
    final uploadTask = ref.putFile(image);
    final snapshot = await uploadTask.whenComplete(() => {});
    return await snapshot.ref.getDownloadURL();
  }

  Future<void> _register() async {
    if (!_formKeys[0].currentState!.validate() ||
        !_formKeys[1].currentState!.validate() ||
        !_formKeys[2].currentState!.validate()) {
      return;
    }
    if (_sevenTwelveImage == null || _farmerPhoto == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please upload both documents.')));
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

      String sevenTwelveUrl = await _uploadImageToFirebase(
          _sevenTwelveImage!, 'farmer_documents/$uid/7_12.jpg');
      String farmerPhotoUrl =
          await _uploadImageToFirebase(_farmerPhoto!, 'farmer_photos/$uid.jpg');

      await FirebaseFirestore.instance.collection('farmers').doc(uid).set({
        'uid': uid,
        'name': _nameController.text,
        'email': _emailController.text,
        'contactNo': _contactController.text,
        'aadharCardNo': _aadharController.text,
        'gender': _selectedGender,
        'homeAddress': {
          'state': _homeStateController.text,
          'district': _homeDistrictController.text,
          'villageCity': _homeVillageController.text,
          'pincode': _homePincodeController.text,
        },
        'farmAddress': {
          'state': _farmStateController.text,
          'district': _farmDistrictController.text,
          'villageCity': _farmVillageController.text,
          'pincode': _farmPincodeController.text,
        },
        'farmSurveyNo': _farmSurveyController.text,
        'cropType': _cropTypeController.text.split(','),
        'farmSize': _farmSizeController.text,
        'sevenTwelveImageUrl': sevenTwelveUrl,
        'farmerPhotoUrl': farmerPhotoUrl,
        'role': 'Farmer',
        'createdAt': Timestamp.now(),
      });

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Registration Successful! Please login.'),
          backgroundColor: Colors.green));
      Navigator.of(context).pop();
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e.message ?? "Error"), backgroundColor: Colors.red));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('An error occurred: $e'),
            backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // ## CHANGE: Title translated ##
        title: const _TranslatedText('Farmer Registration')),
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
                    foregroundColor: Colors.white,
                  ),
                  child: _isLoading && _currentStep == 2
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 3))
                      : _TranslatedText(_currentStep == 2 ? 'REGISTER' : 'CONTINUE'),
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
        // ## CHANGE: Step title translated ##
        title: const _TranslatedText('Personal Details'),
        content: Form(
          key: _formKeys[0],
          child: Column(children: [
            _buildTextField(_nameController, 'Name (as per Aadhar)'),
            _buildTextField(_contactController, 'Contact No.',
                keyboardType: TextInputType.phone),
            _buildTextField(_emailController, 'Email',
                keyboardType:
                    TextInputType.emailAddress),
            _buildTextField(_aadharController, 'Aadhar Card No.',
                keyboardType: TextInputType.number),
             _isTranslatingGenders
            ? const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Center(child: CircularProgressIndicator()))
            : DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Gender'),
                value: _selectedGender,
                items: _translatedGenders
                    .map((String value) => DropdownMenuItem<String>(
                        value: _genders[_translatedGenders.indexOf(value)], child: Text(value)))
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
        title: const _TranslatedText('Address Details'),
        content: Form(
          key: _formKeys[1],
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
            const _TranslatedText('Farm Address',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black54)),
            _buildTextField(_farmStateController, 'State'),
            _buildTextField(_farmDistrictController, 'District'),
            _buildTextField(_farmVillageController, 'Village/City'),
            _buildTextField(_farmPincodeController, 'Pincode',
                keyboardType: TextInputType.number),
          ]),
        ),
        isActive: _currentStep >= 1,
        state: _currentStep > 1 ? StepState.complete : StepState.indexed,
      ),
      Step(
        title: const _TranslatedText('Farm & Documents'),
        content: Form(
          key: _formKeys[2],
          child: Column(children: [
            _buildTextField(_farmSurveyController, 'Farm Survey No.'),
            _buildTextField(_cropTypeController, 'Crops (e.g., Wheat,Cotton)'),
            _buildTextField(_farmSizeController, 'Farm Size (e.g., 5 Acres)'),
            _buildTextField(_passwordController, 'Password', obscureText: true),
            const SizedBox(height: 20),
            ElevatedButton(
                onPressed: () => _pickImage(ImageSource.gallery,
                    (file) => setState(() => _sevenTwelveImage = file)),
                child: const _TranslatedText('Upload 7/12')),
            _sevenTwelveImage != null
                ? Image.file(_sevenTwelveImage!, height: 100)
                : const SizedBox(),
            ElevatedButton(
                onPressed: () => _pickImage(ImageSource.camera,
                    (file) => setState(() => _farmerPhoto = file)),
                child: const _TranslatedText('Upload Photo')),
            _farmerPhoto != null
                ? Image.file(_farmerPhoto!, height: 100)
                : const SizedBox(),
          ]),
        ),
        isActive: _currentStep >= 2,
      ),
    ];
  }

  Widget _buildTextField(TextEditingController controller, String label,
      {TextInputType? keyboardType, bool obscureText = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
        keyboardType: keyboardType,
        obscureText: obscureText,
        validator: (value) {
          if (value == null || value.isEmpty) return 'This field is required';
          if (label == 'Contact No.' && value.length != 10) {
            return 'Must be 10 digits';
          }
          if (label == 'Aadhar Card No.' && value.length != 12) {
            return 'Must be 12 digits';
          }
          if (label == 'Pincode' && value.length != 6) {
            return 'Must be 6 digits';
          }
          if (label == 'Password' && value.length < 6) {
            return 'Must be at least 6 characters';
          }
          if (label == 'Email' && !RegExp(r'\S+@\S+\.\S+').hasMatch(value)) {
            return 'Please enter a valid email';
          }
          return null;
        },
      ),
    );
  }
}