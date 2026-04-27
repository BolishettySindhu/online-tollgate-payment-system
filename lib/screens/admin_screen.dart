import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  Future<int> getTotalEarnings() async {
    var snapshot = await FirebaseFirestore.instance.collection('transactions').get();

    int total = 0;
    for (var doc in snapshot.docs) {
      total += doc['amount'] as int;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(title: Text("Admin Dashboard")),
      body: Column(
        children: [

          FutureBuilder(
            future: getTotalEarnings(),
            builder: (context, snapshot) {

              if (!snapshot.hasData) {
                return const Center(child:  CircularProgressIndicator());
              }

              return Text(
                "Total Earnings: ₹${snapshot.data}",
                style: TextStyle(fontSize: 20),
              );
            },
          ),

          Expanded(
            child: StreamBuilder(
              stream: FirebaseFirestore.instance.collection('transactions').snapshots(),
              builder: (context, snapshot) {

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                var transactions = snapshot.data!.docs;

                return ListView.builder(
                  itemCount: transactions.length,
                  itemBuilder: (context, index) {

                    var t = transactions[index];

                    return ListTile(
                      title: Text(t['tollName']),
                      subtitle: Text("₹${t['amount']}"),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}