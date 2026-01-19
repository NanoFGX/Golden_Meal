import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../routes.dart';

class MealLogScreen extends StatelessWidget {
  const MealLogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text("Please login first.")),
      );
    }

    final logsRef = FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .collection("meal_logs")
        .orderBy("consumedAt", descending: true);

    return Scaffold(
      appBar: AppBar(title: const Text("Meal Log")),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.addMeal),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: logsRef.snapshots(),
        builder: (context, snap) {
          if (snap.hasError) return const Center(child: Text("Error loading meal logs"));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());

          final docs = snap.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text("No meals logged yet. Tap + to add."));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final doc = docs[i];
              final data = doc.data() as Map<String, dynamic>;

              final name = (data["foodName"] ?? "Unknown Food").toString();
              final mealType = (data["mealType"] ?? "meal").toString();
              final portion = (data["portionGram"] ?? 0).toString();

              final computed = (data["computed"] ?? {}) as Map<String, dynamic>;
              final calories = (computed["calories"] ?? 0);

              return Card(
                color: Colors.green.shade50,
                child: ListTile(
                  title: Text(
                    name,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text("${mealType.toUpperCase()} • ${portion}g • ${calories.toString()} kcal"),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pushNamed(
                      context,
                      AppRoutes.nutrition,
                      arguments: {
                        "foodName": name,
                        "mealType": mealType,
                        "portionGram": data["portionGram"],
                        "computed": computed,
                        "consumedAt": data["consumedAt"],
                      },
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
