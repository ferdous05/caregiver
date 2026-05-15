import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'AutismAssessmentPage.dart';
import 'FirstTimeProfilePage.dart';
import 'HomePage.dart';

//logic cheek not for 2 nd time

class CheckUserFlowPage extends StatefulWidget {
  const CheckUserFlowPage({super.key});

  @override
  State<CheckUserFlowPage> createState() => _CheckUserFlowPageState();
}

class _CheckUserFlowPageState extends State<CheckUserFlowPage> {

  @override
  void initState() {
    super.initState();
    checkUserFlow();
  }

  Future<void> checkUserFlow() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .get();

    if (!mounted) return;

    /// 🆕 NEW USER
    if (!doc.exists) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AutismAssessmentPage()),
      );
      return;
    }

    final data = doc.data();

    bool assessmentDone = data?["assessmentCompleted"] == true;
    bool profileDone = data?["profileCreated"] == true;

    if (!assessmentDone) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AutismAssessmentPage()),
      );
    }
    else if (!profileDone) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => FirstTimeProfilePage(
            level: data?["level"] ?? "Unknown",
          ),
        ),
      );
    }
    else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}