import 'dart:async';
import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'signup_screen.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen>
    with SingleTickerProviderStateMixin {

  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool showArrow = true;

  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<String> images = [
    "assets/images/toll_bg1.jpg",
    "assets/images/toll_bg2.jpg",
    "assets/images/toll_bg3.jpg",
    "assets/images/toll_bg4.jpg",
    "assets/images/toll_bg.jpg",
    "assets/images/toll_bg5.jpg",
  ];

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(_controller);

    _slideAnimation = Tween<Offset>(
      begin: const Offset(-1, 0),
      end: Offset.zero,
    ).animate(_controller);

    _controller.forward();

    /// 🔥 Blinking Arrow
    Timer.periodic(const Duration(milliseconds: 600), (timer) {
      if (!mounted) return;
      setState(() {
        showArrow = !showArrow;
      });
    });

    /// 🔥 AUTO SLIDER
    Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted) return;

      if (_currentPage < images.length - 1) {
        _currentPage++;
      } else {
        _currentPage = 0;
      }

      _pageController.animateToPage(
        _currentPage,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeIn,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(

      /// 🔶 APPBAR
      appBar: AppBar(
        backgroundColor: Colors.orange,
        title: const Text(
          "Online TollGate Payment System",
          style: TextStyle(fontSize: 22),
        ),
        actions: [

          TextButton(
            onPressed: () {},
            child: const Text("About",
                style: TextStyle(color: Colors.white)),
          ),

          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
            child: const Text("Login",
                style: TextStyle(color: Colors.white)),
          ),

          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SignupScreen()),
              );
            },
            child: const Text("Signup",
                style: TextStyle(color: Colors.white)),
          ),

          /// ❌ REMOVED PROFILE BUTTON (MAIN FIX)
        ],
      ),

      body: Row(
        children: [

          /// 🔹 LEFT SIDE
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.all(40),
              color: Colors.white,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        const Text(
                          "Online TollGate\nPayment System 🚗",
                          style: TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.bold),
                        ),

                        const SizedBox(height: 20),

                        const Text(
                          "Welcome to Smart Toll System!\n\n"
                          "✔ Fast & Secure Payments\n"
                          "✔ Skip Long Queues\n"
                          "✔ UPI & Wallet Support\n"
                          "✔ Instant Digital Receipts\n"
                          "✔ Track Toll History",
                          style: TextStyle(fontSize: 16),
                        ),

                        const SizedBox(height: 25),

                        const Text(
                          "How It Works:",
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold),
                        ),

                        const SizedBox(height: 10),

                        buildStep("Enter Vehicle Number"),
                        buildStep("Detect Toll Location"),
                        buildStep("Pay via Wallet / UPI"),
                        buildStep("Get Receipt"),

                        const SizedBox(height: 30),

                        Row(
                          children: [
                            AnimatedOpacity(
                              opacity: showArrow ? 1 : 0,
                              duration: const Duration(milliseconds: 500),
                              child: const Icon(Icons.arrow_forward,
                                  color: Colors.orange),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orange,
                              ),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const LoginScreen()),
                                );
                              },
                              child: const Text("Start Live Detection"),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        Row(
                          children: [
                            ElevatedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const LoginScreen()),
                                );
                              },
                              child: const Text("Login"),
                            ),
                            const SizedBox(width: 15),
                            OutlinedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const SignupScreen()),
                                );
                              },
                              child: const Text("Signup"),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          /// 🔹 RIGHT SIDE
          Expanded(
            flex: 3,
            child: Container(
              color: Colors.grey[200],
              child: Column(
                children: [
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: images.length,
                      onPageChanged: (index) {
                        setState(() {
                          _currentPage = index;
                        });
                      },
                      itemBuilder: (context, index) {
                        return Image.asset(
                          images[index],
                          fit: BoxFit.cover,
                          width: double.infinity,
                        );
                      },
                    ),
                  ),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(images.length, (index) {
                      return Container(
                        margin: const EdgeInsets.all(4),
                        width: _currentPage == index ? 12 : 8,
                        height: _currentPage == index ? 12 : 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? Colors.orange
                              : Colors.grey,
                          shape: BoxShape.circle,
                        ),
                      );
                    }),
                  ),

                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildStep(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          AnimatedOpacity(
            opacity: showArrow ? 1 : 0,
            duration: const Duration(milliseconds: 500),
            child: const Icon(Icons.arrow_forward,
                color: Colors.orange),
          ),
          const SizedBox(width: 10),
          Text(text),
        ],
      ),
    );
  }
}