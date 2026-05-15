import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'HomePage.dart';
//Send Data to fire base

class FirstTimeProfilePage extends StatefulWidget {
  final String level;

  const FirstTimeProfilePage({
    super.key,
    required this.level,
  });

  @override
  State<FirstTimeProfilePage> createState() => _FirstTimeProfilePageState();
}

class _FirstTimeProfilePageState extends State<FirstTimeProfilePage> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController ageController = TextEditingController();

  File? _imageFile;
  bool loading = false;

  final ImagePicker _picker = ImagePicker();

  /// 📸 PICK IMAGE
  Future<void> pickImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);

    if (picked != null) {
      setState(() {
        _imageFile = File(picked.path);
      });
    }
  }

  /// ☁️ UPLOAD IMAGE
  Future<String?> uploadImage(File file) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return null;

      final fileName = DateTime.now().millisecondsSinceEpoch.toString();

      final ref = FirebaseStorage.instance
          .ref()
          .child("profile_images/${user.uid}/$fileName.jpg");

      UploadTask uploadTask = ref.putFile(file);

      TaskSnapshot snapshot = await uploadTask;

      if (snapshot.state == TaskState.success) {
        return await snapshot.ref.getDownloadURL();
      }

      return null;
    } catch (e) {
      debugPrint("UPLOAD ERROR: $e");
      return null;
    }
  }

  /// 🔥 SAVE PROFILE
  Future<void> saveProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final name = nameController.text.trim();
    final age = ageController.text.trim();

    if (name.isEmpty || age.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Name and Age required")),
      );
      return;
    }

    setState(() => loading = true);

    try {
      String imageUrl = "";

      /// 🔥 UPLOAD IMAGE
      if (_imageFile != null) {
        final result = await uploadImage(_imageFile!);

        if (result != null) {
          imageUrl = result;
        }
      }

      /// 🔥 SAVE TO FIRESTORE
      await FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .set({
        "uid": user.uid,
        "email": user.email,
        "name": name,
        "age": age,
        "level": widget.level,
        "profileImage": imageUrl,
        "profileCreated": true,
        "timestamp": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      setState(() => loading = false);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Profile Saved Successfully")),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );

    } catch (e) {
      setState(() => loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  /// INPUT FIELD
  Widget buildInput({
    required String label,
    required TextEditingController controller,
    TextInputType? type,
    IconData? icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        keyboardType: type,
        decoration: InputDecoration(
          prefixIcon: icon != null ? Icon(icon, color: Colors.blue) : null,
          labelText: label,
          border: InputBorder.none,
          contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),

      appBar: AppBar(
        title: const Text("Create Profile"),
        backgroundColor: Colors.blue,
      ),

      body: SingleChildScrollView(
        child: Column(
          children: [

            const SizedBox(height: 20),

            /// 📸 IMAGE PICKER
            GestureDetector(
              onTap: pickImage,
              child: CircleAvatar(
                radius: 55,
                backgroundColor: Colors.blue.shade100,
                backgroundImage:
                _imageFile != null ? FileImage(_imageFile!) : null,
                child: _imageFile == null
                    ? const Icon(Icons.camera_alt,
                    size: 40, color: Colors.blue)
                    : null,
              ),
            ),

            const SizedBox(height: 20),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [

                  buildInput(
                    label: "Full Name",
                    controller: nameController,
                    icon: Icons.person,
                  ),

                  buildInput(
                    label: "Age",
                    controller: ageController,
                    type: TextInputType.number,
                    icon: Icons.cake,
                  ),

                  const SizedBox(height: 10),

                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      "Level: ${widget.level}",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),

                  const SizedBox(height: 25),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: loading ? null : saveProfile,
                      child: loading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text("Save Profile"),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}