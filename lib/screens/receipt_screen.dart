import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ReceiptScreen extends StatelessWidget {
  final String tollName;
  final int amount;
  final double distance;
  final String vehicleNumber;
  final String userName;
  final DateTime date;

  const ReceiptScreen({
    super.key,
    required this.tollName,
    required this.amount,
    required this.distance,
    required this.vehicleNumber,
    required this.userName,
    required this.date,
  });

  /// 📄 GENERATE PDF
  Future<void> generatePDF() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text("Toll Payment Receipt",
                  style: pw.TextStyle(fontSize: 24)),
              pw.SizedBox(height: 20),

              pw.Text("Name: $userName"),
              pw.Text("Vehicle: $vehicleNumber"),
              pw.Text("Toll: $tollName"),
              pw.Text("Amount: ₹$amount"),
              pw.Text("Distance: ${distance.toStringAsFixed(2)} km"),
              pw.Text("Date: $date"),
            ],
          );
        },
      ),
    );

    /// 📥 OPEN DOWNLOAD / SHARE
    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.green.shade50,
      appBar: AppBar(
        title: const Text("Receipt"),
        backgroundColor: Colors.green,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Icon(Icons.check_circle,
                    color: Colors.green, size: 80),
                const SizedBox(height: 10),
                const Text(
                  "Payment Successful",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),

                const Divider(),

                row("Name", userName),
                row("Vehicle", vehicleNumber),
                row("Toll", tollName),
                row("Amount", "₹$amount"),
                row("Distance", "${distance.toStringAsFixed(2)} km"),
                row("Date", date.toString()),

                const Spacer(),

                /// 📥 DOWNLOAD BUTTON
                ElevatedButton.icon(
                  onPressed: generatePDF,
                  icon: const Icon(Icons.download),
                  label: const Text("Download Receipt"),
                ),

                const SizedBox(height: 10),

                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Done"),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget row(String t, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(t),
          Text(v, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}