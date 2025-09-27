
import 'package:agrifusion/screens/farmer_login_screen.dart';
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


class FarmerProfilePage extends StatefulWidget {
  const FarmerProfilePage({super.key, required String userRole});

  @override
  State<FarmerProfilePage> createState() => _FarmerProfilePageState();
}

class _FarmerProfilePageState extends State<FarmerProfilePage> {
  bool _isEditing = false;
  bool _isLoading = false;

  final _nameController = TextEditingController();
  final _contactController = TextEditingController();
  final _homeDistrictController = TextEditingController();
  final _homeVillageController = TextEditingController();
  final _farmSizeController = TextEditingController();

  late Future<DocumentSnapshot<Map<String, dynamic>>> _userDataFuture;

  @override
  void initState() {
    super.initState();
    _userDataFuture = _getUserData();
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> _getUserData() async {
    final user = FirebaseAuth.instance.currentUser!;
    return FirebaseFirestore.instance.collection('farmers').doc(user.uid).get();
  }

  Future<void> _saveProfile() async {
    setState(() => _isLoading = true);
    final user = FirebaseAuth.instance.currentUser!;
    try {
      await FirebaseFirestore.instance
          .collection('farmers')
          .doc(user.uid)
          .update({
        'name': _nameController.text,
        'contactNo': _contactController.text,
        'farmSize': _farmSizeController.text,
        'homeAddress.district': _homeDistrictController.text,
        'homeAddress.villageCity': _homeVillageController.text,
      });
      if(mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: _TranslatedText('Profile updated!'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to update: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if(mounted) {
        setState(() {
        _isLoading = false;
        _isEditing = false;
      });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _homeDistrictController.dispose();
    _homeVillageController.dispose();
    _farmSizeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const _TranslatedText('Profile'),
        actions: [
          IconButton(
            onPressed: () {
              if (_isEditing)
                _saveProfile();
              else
                setState(() => _isEditing = true);
            },
            icon: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(color: Colors.white))
                : Icon(_isEditing ? Icons.save : Icons.edit),
          )
        ],
      ),
      body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: _userDataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || !snapshot.data!.exists)
            return const Center(child: _TranslatedText('Could not load farmer data.'));

          final userData = snapshot.data!.data()!;
          if (_nameController.text.isEmpty && !_isEditing) {
            _nameController.text = userData['name'] ?? '';
            _contactController.text = userData['contactNo'] ?? '';
            _farmSizeController.text = userData['farmSize'] ?? '';
            _homeDistrictController.text =
                userData['homeAddress']?['district'] ?? '';
            _homeVillageController.text =
                userData['homeAddress']?['villageCity'] ?? '';
          }

          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              const Center(
                  child: CircleAvatar(
                      radius: 50, child: Icon(Icons.person, size: 50))),
              const SizedBox(height: 20),

              const _TranslatedText("Personal & Farm Details",
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: Colors.green)),
              const Divider(),

              _buildInfoField(_nameController, 'Full Name', Icons.person,
                  isEditable: _isEditing),
              _buildInfoField(_contactController, 'Phone Number', Icons.phone,
                  isEditable: _isEditing),
              _buildInfoField(_farmSizeController, 'Farm Size', Icons.landscape,
                  isEditable: _isEditing),
              _buildInfoField(
                  TextEditingController(text: userData['email'] ?? 'N/A'),
                  'Email',
                  Icons.email,
                  isEditable: false),
              const SizedBox(height: 24),
              const _TranslatedText("Address Details",
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: Colors.green)),
              const Divider(),
              _buildInfoField(
                  _homeDistrictController, 'District', Icons.location_city,
                  isEditable: _isEditing),
              _buildInfoField(
                  _homeVillageController, 'Village', Icons.location_on,
                  isEditable: _isEditing),
              const SizedBox(height: 40),
              Center(
                child: TextButton(
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    if (context.mounted) {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                            builder: (context) => const FarmerLoginScreen()),
                        (Route<dynamic> route) => false,
                      );
                    }
                  },
                  child: const _TranslatedText('Logout',
                      style: TextStyle(color: Colors.red, fontSize: 16)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildInfoField(
      TextEditingController controller, String label, IconData icon,
      {required bool isEditable}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: isEditable
          ? TextFormField(
              controller: controller,
              decoration: InputDecoration(
                  labelText: label,
                  prefixIcon: Icon(icon),
                  border: const OutlineInputBorder()),
            )
          : ListTile(
              leading: Icon(icon, color: Colors.grey.shade600),
              title: _TranslatedText(label, style: const TextStyle(color: Colors.grey)),
              subtitle: _TranslatedText(
                  controller.text.isEmpty ? 'Not Provided' : controller.text,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black)),
            ),
    );
  }
}