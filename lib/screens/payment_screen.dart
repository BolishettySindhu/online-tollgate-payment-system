import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:toll_app/screens/receipt_screen.dart';

class PaymentScreen extends StatefulWidget {
  final String tollName;
  final int amount;
  final double distance;

  const PaymentScreen({
    super.key,
    required this.tollName,
    required this.amount,
    required this.distance,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final FlutterLocalNotificationsPlugin notifications =
      FlutterLocalNotificationsPlugin();

  final AudioPlayer player = AudioPlayer();

  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    initNotification();
  }

  /// 🔔 INIT NOTIFICATION
  Future<void> initNotification() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);
    await notifications.initialize(settings);
  }

  /// 🔔 SHOW NOTIFICATION
  Future<void> showNotification(String title, String body) async {
    const androidDetails = AndroidNotificationDetails(
      'toll_channel',
      'Toll Payments',
      importance: Importance.max,
      priority: Priority.high,
    );

    const details = NotificationDetails(android: androidDetails);

    await notifications.show(0, title, body, details);
  }

  /// 🔊 PLAY SOUND
  Future<void> playBeep() async {
    try {
      await player.play(AssetSource('sounds/beep.wav'));
    } catch (e) {
      debugPrint("Sound error: $e");
    }
  }

  /// ❌ LOW BALANCE DIALOG
  void showLowBalanceDialog() {
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Insufficient Balance ❌"),
        content: const Text("You don't have enough balance to pay toll."),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text("OK"),
          )
        ],
      ),
    );
  }

  /// ✅ SUCCESS DIALOG
  void showSuccessDialog(Map<String, dynamic> data) {
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Success ✅"),
        content: const Text("Auto Payment Done Successfully"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();

              if (!mounted) return;

              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ReceiptScreen(
                    tollName: widget.tollName,
                    amount: widget.amount,
                    distance: widget.distance,
                    vehicleNumber: data['vehicleNumber'] ?? "N/A",
                    userName: data['name'] ?? "User",
                    date: DateTime.now(),
                  ),
                ),
              );
            },
            child: const Text("OK"),
          )
        ],
      ),
    );
  }

  /// 💳 PAYMENT FUNCTION
  Future<void> payToll() async {
    setState(() => isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() => isLoading = false);
        return;
      }

      final uid = user.uid;

      final userRef =
          FirebaseFirestore.instance.collection("users").doc(uid);

      final userDoc = await userRef.get();

      if (!mounted) return;

      if (!userDoc.exists) {
        throw Exception("User not found");
      }

      final data = userDoc.data() as Map<String, dynamic>;
      int wallet = data['wallet'] ?? 0;

      /// ❌ LOW BALANCE
      if (wallet < widget.amount) {
        setState(() => isLoading = false);
        showLowBalanceDialog();
        return;
      }

      /// 💰 DEDUCT WALLET
      await userRef.update({
        "wallet": FieldValue.increment(-widget.amount),
      });

      /// 📄 SAVE TRANSACTION
      await FirebaseFirestore.instance.collection("transactions").add({
        "uid": uid,
        "name": data['name'] ?? "User",
        "vehicleNumber": data['vehicleNumber'] ?? "N/A",
        "tollName": widget.tollName,
        "amount": widget.amount,
        "distance": widget.distance,
        "date": Timestamp.now(),
      });

      /// 🔊 SOUND (non-blocking)
      playBeep();

      /// 🔔 NOTIFICATION
      await showNotification(
        "Auto Payment Done ✅",
        "₹${widget.amount} paid at ${widget.tollName}",
      );

      if (!mounted) return;

      setState(() => isLoading = false);

      /// ✅ SUCCESS DIALOG
      showSuccessDialog(data);

    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  /// 🎨 UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Pay Toll")),
      body: Center(
        child: isLoading
            ? const CircularProgressIndicator()
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    widget.tollName,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),

                  Text("Amount: ₹${widget.amount}",
                      style: const TextStyle(fontSize: 20)),
                  const SizedBox(height: 10),

                  Text(
                    "Distance: ${widget.distance.toStringAsFixed(2)} km",
                    style: const TextStyle(fontSize: 18),
                  ),
                  const SizedBox(height: 30),

                  ElevatedButton(
                    onPressed: payToll,
                    child: const Text("Pay Now"),
                  ),
                ],
              ),
      ),
    );
  }
}