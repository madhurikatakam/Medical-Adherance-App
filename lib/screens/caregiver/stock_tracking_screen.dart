import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:percent_indicator/percent_indicator.dart';
import '../../services/firestore_service.dart';
import '../../models/medicine_model.dart';
import '../elder/add_medicine_screen.dart';

class StockTrackingScreen extends StatelessWidget {
  final String elderId;
  const StockTrackingScreen({super.key, required this.elderId});

  @override
  Widget build(BuildContext context) {
    final fs = Provider.of<FirestoreService>(context, listen: false);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Medicine Inventory', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle, size: 32),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddMedicineScreen())),
          )
        ],
      ),
      body: StreamBuilder<List<Medicine>>(
        stream: fs.getMedicines(elderId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No medicines found.'));
          }

          final medicines = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: medicines.length,
            itemBuilder: (context, index) {
              final med = medicines[index];
              // Assuming a standard full stock is 30 for the progress bar calculation
              double percent = med.stock / 30.0;
              if (percent > 1.0) percent = 1.0;
              
              Color progressColor = Colors.green;
              if (med.stock < 10) progressColor = Colors.orange;
              if (med.stock < 5) progressColor = Colors.red;

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(med.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: progressColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${med.stock} left',
                              style: TextStyle(color: progressColor, fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                          )
                        ],
                      ),
                      const SizedBox(height: 16),
                      LinearPercentIndicator(
                        lineHeight: 14.0,
                        percent: percent,
                        backgroundColor: Colors.grey.shade200,
                        progressColor: progressColor,
                        barRadius: const Radius.circular(10),
                        animation: true,
                      ),
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () {
                            _showUpdateStockDialog(context, fs, med);
                          },
                          icon: const Icon(Icons.add_shopping_cart, color: Colors.teal),
                          label: const Text('Refill Stock', style: TextStyle(color: Colors.teal)),
                        ),
                      )
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showUpdateStockDialog(BuildContext context, FirestoreService fs, Medicine med) {
    final controller = TextEditingController(text: med.stock.toString());
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Refill ${med.name}'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'New Stock Quantity',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                int? newStock = int.tryParse(controller.text);
                if (newStock != null) {
                  await fs.updateMedicineStock(med.id, newStock);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Updated ${med.name} stock.')));
                  }
                }
              },
              child: const Text('Update'),
            )
          ],
        );
      }
    );
  }
}
