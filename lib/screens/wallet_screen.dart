import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final User? user = FirebaseAuth.instance.currentUser;

  /// 💰 ADD MONEY (DEMO)
  Future<void> addMoney(int amount) async {
    if (user == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .update({'wallet': FieldValue.increment(amount)});

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Success"),
        content: Text("₹$amount added to wallet"),
      ),
    );
  }

  /// 💳 PAYMENT OPTIONS
  void showPaymentOptions() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Add Money"),
        content: const Text("Select amount"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              addMoney(100);
            },
            child: const Text("₹100"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              addMoney(200);
            },
            child: const Text("₹200"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              addMoney(500);
            },
            child: const Text("₹500"),
          ),
        ],
      ),
    );
  }

  /// 🔥 MAIN UI
  Widget buildMainUI(int wallet) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            "Balance: ₹$wallet",
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: showPaymentOptions,
            child: const Text("Add Money"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("User not logged in")),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Wallet")),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user!.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.data() == null) {
            return const Center(child: Text("No data found"));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final int wallet = (data['wallet'] ?? 0).toInt();

          return buildMainUI(wallet);
        },
      ),
    );
  }
}