import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class NutritionDetailScreen extends StatelessWidget {
  const NutritionDetailScreen({super.key});

  // ✅ Your provided image (Roti Canai)
  static const String rotiCanaiImageUrl =
      "https://dww3ueizok6z0.cloudfront.net/food/banner/15047-03e06b46a40aafed1000089413856719df607797";

  String _fmt(dynamic v) {
    if (v == null) return "0";
    if (v is num) return v.toStringAsFixed(1);
    return v.toString();
  }

  // ✅ If args has no imageUrl, we use this:
  // - roti canai gets your URL
  // - otherwise use a generic food fallback
  String _fallbackImageForFood(String name) {
    final n = name.toLowerCase().trim();

    if (n.contains("roti canai") || n.contains("roti prata")) {
      return rotiCanaiImageUrl;
    }

    // generic fallback (still safe)
    return "https://source.unsplash.com/featured/?food";
  }

  @override
  Widget build(BuildContext context) {
    final rawArgs = ModalRoute.of(context)?.settings.arguments;
    final args = (rawArgs is Map<String, dynamic>) ? rawArgs : null;

    if (args == null) {
      return const Scaffold(
        body: Center(child: Text("No meal selected.")),
      );
    }

    final name = (args["foodName"] ?? "Meal").toString();
    final mealType = (args["mealType"] ?? "").toString();
    final portion = args["portionGram"] ?? 0;

    final computed = (args["computed"] ?? {}) as Map<String, dynamic>;

    final consumedAt = args["consumedAt"];
    String timeText = "";
    if (consumedAt is Timestamp) {
      final dt = consumedAt.toDate();
      timeText =
      "${dt.day}/${dt.month}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
    }

    // ✅ image url priority:
    // 1) args["imageUrl"]
    // 2) fallback by food name (roti canai -> your image)
    final imageUrlFromArgs = (args["imageUrl"] ?? "").toString().trim();
    final imageUrl =
    imageUrlFromArgs.isNotEmpty ? imageUrlFromArgs : _fallbackImageForFood(name);

    return Scaffold(
      appBar: AppBar(title: const Text("Nutrition Details")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ✅ Image header
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) {
                  return Container(
                    color: Colors.grey.shade200,
                    child: const Center(child: Icon(Icons.broken_image, size: 40)),
                  );
                },
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return Container(
                    color: Colors.grey.shade100,
                    child: const Center(child: CircularProgressIndicator()),
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 12),

          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text("${mealType.toUpperCase()} • ${portion}g"),
                  if (timeText.isNotEmpty)
                    Text(timeText, style: TextStyle(color: Colors.grey.shade700)),
                  const Divider(height: 26),
                  _row("Calories (kcal)", _fmt(computed["calories"])),
                  _row("Protein (g)", _fmt(computed["protein"])),
                  _row("Carbs (g)", _fmt(computed["carbs"])),
                  _row("Fat (g)", _fmt(computed["fat"])),
                  _row("Sugar (g)", _fmt(computed["sugar"])),
                  _row("Sodium (mg)", _fmt(computed["sodium"])),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16)),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
