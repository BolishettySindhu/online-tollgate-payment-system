import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'map_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("User not logged in")),
      );
    }

    final uid = user.uid;

    return Scaffold(
      appBar: AppBar(title: const Text("Profile")),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .snapshots(),
        builder: (context, userSnap) {
          // 🔥 ERROR HANDLING
          if (userSnap.hasError) {
            return Center(child: Text("Error: ${userSnap.error}"));
          }

          if (!userSnap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final userData =
              userSnap.data!.data() as Map<String, dynamic>? ?? {};

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // 👤 PROFILE CARD
              Card(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Icon(Icons.account_circle, size: 80),
                      Text(userData['name'] ?? "User"),
                      Text("Vehicle: ${userData['vehicleNumber'] ?? ''}"),
                      Text("Wallet: ₹${userData['wallet'] ?? 0}"),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // 🗺 MAP
              ListTile(
                leading: const Icon(Icons.map),
                title: const Text("Start Toll Detection"),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MapScreen()),
                  );
                },
              ),

              const Divider(),

              // 📜 TRANSACTIONS
              ExpansionTile(
                title: const Text("Transactions"),
                leading: const Icon(Icons.history),
                children: [
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('transactions')
                        .where('uid', isEqualTo: uid)
                        .snapshots(),
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return const ListTile(
                            title: Text("Error loading transactions"));
                      }

                      if (!snap.hasData) {
                        return const Center(
                            child: CircularProgressIndicator());
                      }

                      final docs = snap.data!.docs;

                      if (docs.isEmpty) {
                        return const ListTile(
                            title: Text("No transactions"));
                      }

                      return Column(
                        children: docs.map((doc) {
                          final data =
                              doc.data() as Map<String, dynamic>;

                          final distance =
                              (data['distance'] ?? 0).toDouble();

                          return ListTile(
                            title: Text(data['tollName'] ?? ''),
                            subtitle: Text(
                                "₹${data['amount']} | ${distance.toStringAsFixed(2)} km"),
                            trailing: IconButton(
                              icon: const Icon(Icons.download),
                              onPressed: () => generateReceipt(data),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  )
                ],
              ),

              // ❤️ FAVORITES
              ExpansionTile(
                title: const Text("Favorites"),
                leading: const Icon(Icons.favorite),
                children: [
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('favorites')
                        .where('uid', isEqualTo: uid)
                        .snapshots(),
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return const ListTile(
                            title: Text("Error loading favorites"));
                      }

                      if (!snap.hasData) {
                        return const Center(
                            child: CircularProgressIndicator());
                      }

                      final docs = snap.data!.docs;

                      if (docs.isEmpty) {
                        return const ListTile(title: Text("No favorites"));
                      }

                      return Column(
                        children: docs.map((doc) {
                          final data =
                              doc.data() as Map<String, dynamic>;

                          return ListTile(
                            title: Text(data['tollName'] ?? ''),
                          );
                        }).toList(),
                      );
                    },
                  )
                ],
              ),

              // 📍 NEARBY (SAFE FALLBACK)
              ExpansionTile(
                title: const Text("Nearby Tolls"),
                leading: const Icon(Icons.location_on),
                children: [
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('nearby_tolls')
                        .where('uid', isEqualTo: uid)
                        .snapshots(),
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return const ListTile(
                            title: Text("Nearby not available"));
                      }

                      if (!snap.hasData) {
                        return const Center(
                            child: CircularProgressIndicator());
                      }

                      final docs = snap.data!.docs;

                      if (docs.isEmpty) {
                        return const ListTile(
                            title: Text("No nearby tolls"));
                      }

                      return Column(
                        children: docs.map((doc) {
                          final data =
                              doc.data() as Map<String, dynamic>;

                          return ListTile(
                            title: Text(data['tollName'] ?? ''),
                          );
                        }).toList(),
                      );
                    },
                  )
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  // 📄 PDF RECEIPT
  Future<void> generateReceipt(Map<String, dynamic> data) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text("Toll Receipt", style: pw.TextStyle(fontSize: 24)),
            pw.SizedBox(height: 10),
            pw.Text("Toll: ${data['tollName']}"),
            pw.Text("Amount: ₹${data['amount']}"),
            pw.Text("Distance: ${data['distance']} km"),
            pw.Text("Vehicle: ${data['vehicleNumber'] ?? ''}"),
            pw.Text("Date: ${data['date']}"),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
    );
  }
}