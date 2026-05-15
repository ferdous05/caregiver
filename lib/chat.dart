import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PatientChat extends StatefulWidget {
  const PatientChat({super.key});

  @override
  State<PatientChat> createState() => _PatientChatState();
}

class _PatientChatState extends State<PatientChat> {
  final user = FirebaseAuth.instance.currentUser;
  final TextEditingController controller = TextEditingController();

  String? roomId;
  String name = "Patient";
  bool loading = true;

  @override
  void initState() {
    super.initState();
    init();
  }

  Future<void> init() async {
    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user!.uid)
        .get();

    name = doc.data()?["name"] ?? "Patient";
    roomId = "room_${user!.uid}_doctor1";

    setState(() {
      loading = false;
    });
  }

  Future<void> sendMessage() async {
    if (controller.text.trim().isEmpty || roomId == null) return;

    final text = controller.text.trim();

    final chatRef =
    FirebaseFirestore.instance.collection("chats").doc(roomId);

    await chatRef.collection("messages").add({
      "message": text,
      "senderId": user!.uid,
      "senderName": name,
      "role": "patient",
      "time": FieldValue.serverTimestamp(),
    });

    await chatRef.set({
      "lastMessage": text,
      "updatedAt": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    if (loading || roomId == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),

      // 🌊 BLUE APP BAR
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.blue.shade600,
        title: const Text(
          "Doctor Chat",
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
      ),

      body: Column(
        children: [

          // 💬 MESSAGES
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("chats")
                  .doc(roomId)
                  .collection("messages")
                  .orderBy("time")
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final msgs = snapshot.data!.docs;

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: msgs.length,
                  itemBuilder: (context, index) {
                    final data =
                    msgs[index].data() as Map<String, dynamic>;

                    final isMe = data["senderId"] == user!.uid;

                    return _messageBubble(
                      message: data["message"] ?? "",
                      name: data["senderName"] ?? "",
                      isMe: isMe,
                    );
                  },
                );
              },
            ),
          ),

          // ⌨️ INPUT BAR
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: Color(0xFFE3EAF3)),
              ),
            ),
            child: Row(
              children: [

                // TEXT FIELD
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F6FF),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFD6E6FF),
                      ),
                    ),
                    child: TextField(
                      controller: controller,
                      decoration: const InputDecoration(
                        hintText: "Write message...",
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                // SEND BUTTON
                GestureDetector(
                  onTap: sendMessage,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.blue.shade600,
                          Colors.blue.shade800
                        ],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withOpacity(0.3),
                          blurRadius: 10,
                        )
                      ],
                    ),
                    child: const Icon(
                      Icons.send,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  // 💎 BLUE + WHITE MESSAGE BUBBLE
  Widget _messageBubble({
    required String message,
    required String name,
    required bool isMe,
  }) {
    return Align(
      alignment:
      isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),

        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),

        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),

        decoration: BoxDecoration(
          color: isMe ? Colors.blue.shade600 : Colors.white,

          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft:
            Radius.circular(isMe ? 16 : 0),
            bottomRight:
            Radius.circular(isMe ? 0 : 16),
          ),

          border: isMe
              ? null
              : Border.all(color: const Color(0xFFD6E6FF)),

          boxShadow: const [
            BoxShadow(
              color: Color(0x10000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            )
          ],
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            Text(
              name,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: isMe ? Colors.white70 : Colors.blueGrey,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              message,
              style: TextStyle(
                fontSize: 15,
                height: 1.3,
                color: isMe ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}