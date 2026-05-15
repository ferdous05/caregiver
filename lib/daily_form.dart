import 'package:caregiver/task.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DailyFormPage extends StatefulWidget {
  const DailyFormPage({super.key});

  @override
  State<DailyFormPage> createState() => _DailyFormPageState();
}

class _DailyFormPageState extends State<DailyFormPage>
    with SingleTickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String userName = "";
  String uid = "";

  int communication = 0;
  int social = 0;
  int behavior = 0;
  int attention = 0;
  int independence = 0;

  bool isLoading = false;
  bool isLoadingUser = true;

  AnimationController? _controller;
  Animation<double>? _fade;
  Animation<Offset>? _slide;

  @override
  void initState() {
    super.initState();
    initAnimation();
    loadUserData();
  }

  /// ANIMATION
  void initAnimation() {
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fade = CurvedAnimation(
      parent: _controller!,
      curve: Curves.easeIn,
    );

    _slide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller!,
        curve: Curves.easeOutCubic,
      ),
    );

    _controller!.forward();
  }

  /// LOAD USER
  Future<void> loadUserData() async {
    final user = _auth.currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        isLoadingUser = false;
      });

      return;
    }

    uid = user.uid;

    final doc =
    await _firestore.collection("users").doc(uid).get();

    if (!mounted) return;

    setState(() {
      userName = doc.data()?["name"] ?? "Unknown";
      isLoadingUser = false;
    });
  }

  /// SAVE DATA
  Future<void> saveData() async {
    setState(() => isLoading = true);

    try {
      final user = _auth.currentUser;

      if (user == null) return;

      await _firestore.collection("autism_daily_report").add({
        "uid": user.uid,
        "name": userName,
        "date": DateTime.now(),
        "communication": communication,
        "social": social,
        "behavior": behavior,
        "attention": attention,
        "independence": independence,
        "total_score": communication +
            social +
            behavior +
            attention +
            independence,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Saved Successfully 🚀"),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
        ),
      );
    }

    if (!mounted) return;

    setState(() => isLoading = false);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoadingUser) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF0D47A1),
              Color(0xFFF5F9FF),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: FadeTransition(
          opacity: _fade ?? const AlwaysStoppedAnimation(1),
          child: SlideTransition(
            position:
            _slide ?? const AlwaysStoppedAnimation(Offset.zero),
            child: SafeArea(
              child: Column(
                children: [
                  /// HEADER
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFF1976D2),
                          Color(0xFF42A5F5),
                        ],
                      ),
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(30),
                        bottomRight: Radius.circular(30),
                      ),
                    ),
                    child: Text(
                      "Daily Tracker - $userName",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.95),
                          borderRadius:
                          BorderRadius.circular(25),
                          boxShadow: [
                            BoxShadow(
                              color:
                              Colors.blue.withOpacity(0.12),
                              blurRadius: 25,
                              offset: const Offset(0, 15),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            buildSlider(
                              "Communication",
                              communication,
                                  (v) => setState(
                                    () => communication = v,
                              ),
                            ),

                            buildSlider(
                              "Social",
                              social,
                                  (v) => setState(
                                    () => social = v,
                              ),
                            ),

                            buildSlider(
                              "Behavior",
                              behavior,
                                  (v) => setState(
                                    () => behavior = v,
                              ),
                            ),

                            buildSlider(
                              "Attention",
                              attention,
                                  (v) => setState(
                                    () => attention = v,
                              ),
                            ),

                            buildSlider(
                              "Independence",
                              independence,
                                  (v) => setState(
                                    () => independence = v,
                              ),
                            ),

                            const SizedBox(height: 20),

                            /// SAVE BUTTON
                            SizedBox(
                              width: double.infinity,
                              height: 55,
                              child: GestureDetector(
                                onTap: isLoading
                                    ? null
                                    : () async {
                                  await saveData();
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(
                                    milliseconds: 300,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius:
                                    BorderRadius.circular(18),
                                    gradient:
                                    const LinearGradient(
                                      colors: [
                                        Color(0xFF90CAF9),
                                        Color(0xFF42A5F5),
                                        Color(0xFF1976D2),
                                        Color(0xFF0D47A1),
                                      ],
                                    ),
                                  ),
                                  child: Center(
                                    child: isLoading
                                        ? const CircularProgressIndicator(
                                      color: Colors.white,
                                    )
                                        : const Text(
                                      "Save Report",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight:
                                        FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 15),

                            SizedBox(
                              width: double.infinity,
                              height: 65,
                              child: Material(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(24),

                                child: InkWell(
                                  borderRadius: BorderRadius.circular(24),
                                  splashColor: Colors.blue.withOpacity(0.15),
                                  highlightColor: Colors.transparent,

                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const alltask(),
                                      ),
                                    );
                                  },

                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(24),

                                      /// PREMIUM HD BLUE-WHITE DESIGN
                                      gradient: const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Color(0xFFFFFFFF),
                                          Color(0xFFE3F2FD),
                                          Color(0xFFBBDEFB),
                                          Color(0xFF64B5F6),
                                        ],
                                      ),

                                      /// BORDER
                                      border: Border.all(
                                        color: const Color(0xFF1976D2),
                                        width: 1.5,
                                      ),

                                      /// PREMIUM SHADOW
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.blue.withOpacity(0.25),
                                          blurRadius: 22,
                                          spreadRadius: 2,
                                          offset: const Offset(0, 10),
                                        ),
                                      ],
                                    ),

                                    child: Stack(
                                      children: [
                                        /// TOP LIGHT EFFECT
                                        Positioned(
                                          top: -15,
                                          left: -10,
                                          child: Container(
                                            width: 220,
                                            height: 80,
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(50),
                                              gradient: LinearGradient(
                                                colors: [
                                                  Colors.white.withOpacity(0.55),
                                                  Colors.transparent,
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),

                                        /// BUTTON CONTENT
                                        Center(
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: const [
                                              Icon(
                                                Icons.task_alt_rounded,
                                                color: Color(0xFF0D47A1),
                                                size: 30,
                                              ),

                                              SizedBox(width: 14),

                                              Text(
                                                "Add Daily Tasks",
                                                style: TextStyle(
                                                  color: Color(0xFF0D47A1),
                                                  fontSize: 19,
                                                  fontWeight: FontWeight.w900,
                                                  letterSpacing: 0.7,
                                                ),
                                              ),

                                              SizedBox(width: 12),

                                              Icon(
                                                Icons.arrow_forward_ios_rounded,
                                                color: Color(0xFF1565C0),
                                                size: 18,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            )
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// SLIDER
  Widget buildSlider(
      String title,
      int value,
      Function(int) onChanged,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "$title (0-3)",
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF0D47A1),
          ),
        ),
        Slider(
          value: value.toDouble(),
          min: 0,
          max: 3,
          divisions: 3,
          label: value.toString(),
          onChanged: (v) => onChanged(v.toInt()),
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}