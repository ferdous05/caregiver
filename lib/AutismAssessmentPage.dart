import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'FirstTimeProfilePage.dart';

//Ask question

class AutismAssessmentPage extends StatefulWidget {
  const AutismAssessmentPage({super.key});

  @override
  State<AutismAssessmentPage> createState() => _AutismAssessmentPageState();
}

class _AutismAssessmentPageState extends State<AutismAssessmentPage> {
  int score = 0;
  List<bool?> answers = List.filled(5, null);

  final List<String> questions = [
    "Does your child avoid eye contact?",
    "Does your child have delayed speech?",
    "Does your child repeat words or actions?",
    "Does your child struggle with social interaction?",
    "Does your child react strongly to small changes?",
  ];

  void calculateResult() {
    score = answers.where((e) => e == true).length;
  }

  String getResultText() {
    if (score <= 1) return "Low (Level 1)";
    if (score <= 3) return "Moderate (Level 2)";
    return "High (Level 3)";
  }

  Future<void> storeAssessment(String level) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .set({
      "uid": user.uid,
      "email": user.email,
      "score": score,
      "level": level,
      "assessmentCompleted": true,
      "timestamp": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Widget buildQuestionCard(int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          /// Question
          Text(
            questions[index],
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0D47A1),
            ),
          ),

          const SizedBox(height: 15),

          /// YES / NO buttons
          Row(
            children: [

              /// YES
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => answers[index] = true),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: answers[index] == true
                          ? Colors.blue
                          : Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: answers[index] == true
                          ? [
                        BoxShadow(
                          color: Colors.blue.withOpacity(0.4),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        )
                      ]
                          : [],
                    ),
                    child: Center(
                      child: Text(
                        "YES",
                        style: TextStyle(
                          color: answers[index] == true
                              ? Colors.white
                              : Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 12),

              /// NO
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => answers[index] = false),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: answers[index] == false
                          ? Colors.redAccent
                          : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: answers[index] == false
                          ? [
                        BoxShadow(
                          color: Colors.red.withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        )
                      ]
                          : [],
                    ),
                    child: Center(
                      child: Text(
                        "NO",
                        style: TextStyle(
                          color: answers[index] == false
                              ? Colors.white
                              : Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),

      /// APP BAR
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.blue,
        title: const Text(
          "Autism Assessment",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      body: Column(
        children: [

          /// HEADER
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2196F3), Color(0xFF64B5F6)],
              ),
            ),
            child: Column(
              children: const [
                Icon(Icons.health_and_safety,
                    color: Colors.white, size: 40),
                SizedBox(height: 10),
                Text(
                  "Answer all questions carefully",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          /// QUESTIONS LIST
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ListView.builder(
                itemCount: questions.length,
                itemBuilder: (context, i) {
                  return buildQuestionCard(i);
                },
              ),
            ),
          ),

          /// BUTTON
          Padding(
            padding: const EdgeInsets.all(16),
            child: GestureDetector(
              onTap: () async {
                calculateResult();
                String level = getResultText();

                await storeAssessment(level);

                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => FirstTimeProfilePage(
                      level: level,
                    ),
                  ),
                );
              },
              child: Container(
                height: 55,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2196F3), Color(0xFF0D47A1)],
                  ),
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.withOpacity(0.4),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    )
                  ],
                ),
                child: const Center(
                  child: Text(
                    "Continue",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}