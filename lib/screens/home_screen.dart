import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:vector_math/vector_math_64.dart' show Vector3;

import 'map_screen.dart';
import 'profile_screen.dart';
import 'login_screen.dart';
import 'wallet_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool showArrow = true;
  double glowSize = 1.0;

  final TextEditingController aiController = TextEditingController();
  String aiResponse = "";
  bool isLoading = false;

  // 🔑 YOUR API KEY (replace with new one if needed)
  static const String apiKey = "AIzaSyCHUq3ugs9hGY3RLqrctN9ktMpLxNZ_BIs";

  @override
  void initState() {
    super.initState();

    Timer.periodic(const Duration(milliseconds: 600), (timer) {
      if (!mounted) return;
      setState(() => showArrow = !showArrow);
    });

    Timer.periodic(const Duration(milliseconds: 800), (timer) {
      if (!mounted) return;
      setState(() => glowSize = glowSize == 1.0 ? 1.2 : 1.0);
    });
  }

  // 🤖 FIXED GEMINI FUNCTION
  Future<void> askAI() async {
    if (aiController.text.trim().isEmpty) return;

    setState(() {
      isLoading = true;
      aiResponse = "";
    });

    try {
      final url = Uri.parse(
        "https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$apiKey",
      );

      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "contents": [
            {
              "parts": [
                {"text": aiController.text}
              ]
            }
          ]
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        setState(() {
          aiResponse =
              data["candidates"][0]["content"]["parts"][0]["text"] ??
                  "No response";
        });
      } else {
        setState(() {
          aiResponse =
              "Error ${response.statusCode}: ${data.toString()}";
        });
      }
    } catch (e) {
      setState(() {
        aiResponse = "Exception: $e";
      });
    }

    setState(() {
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final username = user?.email?.split('@')[0] ?? "User";

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.orange,
        title: const Text("Home"),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_balance_wallet),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WalletScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logoutUser,
          ),
        ],
      ),

      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage("assets/toll_bg.jpg"),
                fit: BoxFit.cover,
              ),
            ),
          ),

          Container(color: Colors.black.withValues(alpha: 0.5)),

          SingleChildScrollView(
            child: Center(
              child: Column(
                children: [
                  const SizedBox(height: 60),

                  Text(
                    "Welcome, $username 👋",
                    style: const TextStyle(
                      fontSize: 26,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    "Online TollGate Payment System",
                    style: TextStyle(
                      fontSize: 22,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 40),

                  // 🚀 BUTTON
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedOpacity(
                        opacity: showArrow ? 1 : 0,
                        duration: const Duration(milliseconds: 500),
                        child: const Icon(Icons.arrow_forward,
                            color: Colors.orange, size: 28),
                      ),
                      const SizedBox(width: 10),

                      AnimatedContainer(
                        duration: const Duration(milliseconds: 800),
                        transform: Matrix4.diagonal3(
                            Vector3(glowSize, glowSize, 1.0)),
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 30, vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const MapScreen()),
                            );
                          },
                          icon: const Icon(Icons.navigation),
                          label: const Text("Start Live Detection"),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 40),

                  // 🤖 AI SECTION
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Text(
                          "Ask AI (Smart Toll Assistant)",
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold),
                        ),

                        const SizedBox(height: 10),

                        TextField(
                          controller: aiController,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            hintText: "Ask about toll routes, cost...",
                            hintStyle: TextStyle(color: Colors.white70),
                            filled: true,
                            fillColor: Colors.black54,
                            border: OutlineInputBorder(),
                          ),
                        ),

                        const SizedBox(height: 10),

                        ElevatedButton(
                          onPressed: askAI,
                          child: const Text("Ask AI"),
                        ),

                        const SizedBox(height: 10),

                        isLoading
                            ? const CircularProgressIndicator()
                            : Text(
                                aiResponse,
                                style: const TextStyle(color: Colors.white),
                              ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _logoutUser() async {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }
}