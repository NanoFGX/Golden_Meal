import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/open_food_facts_service.dart';

class AddMealScreen extends StatefulWidget {
  const AddMealScreen({super.key});

  @override
  State<AddMealScreen> createState() => _AddMealScreenState();
}

class _AddMealScreenState extends State<AddMealScreen> {
  final _service = OpenFoodFactsService();
  final _searchController = TextEditingController();
  final _portionController = TextEditingController(text: "100");

  bool _loading = false;
  String _mealType = "breakfast";
  OFFFood? _selectedFood;
  List<OFFFood> _results = [];

  Future<void> _searchFood() async {
    final q = _searchController.text.trim();
    if (q.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Type something to search (e.g. Milo).")),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final list = await _service.search(q);

      if (!mounted) return;
      setState(() {
        _results = list;      // ✅ must be inside setState
        _selectedFood = null; // optional: clear old selection
        _loading = false;
      });

      if (list.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("No results found.")),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Search failed: $e")),
      );
    }
  }

  Future<void> _saveMeal() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("You must login before saving meals.")),
        );
        return;
      }

      if (_selectedFood == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Select a food first.")),
        );
        return;
      }

      final portion = double.tryParse(_portionController.text.trim()) ?? 100;
      if (portion <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Portion must be more than 0.")),
        );
        return;
      }

      final factor = portion / 100;

      await FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .collection("meal_logs")
          .add({
        "foodName": _selectedFood!.name,
        "mealType": _mealType,
        "portionGram": portion,
        "computed": {
          "calories": _selectedFood!.calories * factor,
          "protein": _selectedFood!.protein * factor,
          "carbs": _selectedFood!.carbs * factor,
          "fat": _selectedFood!.fat * factor,
          "sugar": _selectedFood!.sugar * factor,
          "sodium": _selectedFood!.sodiumMg * factor,
        },
        "consumedAt": Timestamp.now(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Meal saved!")),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Save failed: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Add Meal")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              value: _mealType,
              items: const [
                DropdownMenuItem(value: "breakfast", child: Text("Breakfast")),
                DropdownMenuItem(value: "lunch", child: Text("Lunch")),
                DropdownMenuItem(value: "dinner", child: Text("Dinner")),
                DropdownMenuItem(value: "snack", child: Text("Snack")),
              ],
              onChanged: (v) => setState(() => _mealType = v!),
              decoration: const InputDecoration(
                labelText: "Meal Type",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      hintText: "Search food (Milo, Maggi, Gardenia...)",
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _searchFood(),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _loading ? null : _searchFood,
                  child: const Text("Search"),
                ),
              ],
            ),

            const SizedBox(height: 10),
            if (_loading) const LinearProgressIndicator(),
            const SizedBox(height: 10),

            Expanded(
              child: _results.isEmpty
                  ? const Center(child: Text("Search to see results."))
                  : ListView.separated(
                itemCount: _results.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final f = _results[i];
                  final selected = _selectedFood?.id == f.id;

                  return Card(
                    child: ListTile(
                      title: Text(
                        f.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        "per 100g: ${f.calories.toStringAsFixed(0)} kcal | "
                            "P ${f.protein.toStringAsFixed(1)}g | "
                            "C ${f.carbs.toStringAsFixed(1)}g | "
                            "F ${f.fat.toStringAsFixed(1)}g",
                      ),
                      trailing: selected
                          ? const Icon(Icons.check_circle, color: Colors.green)
                          : const Icon(Icons.circle_outlined),
                      onTap: () => setState(() => _selectedFood = f),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 10),

            TextField(
              controller: _portionController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Portion (grams)",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _saveMeal,
                icon: const Icon(Icons.save),
                label: const Text("Save Meal"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _portionController.dispose();
    super.dispose();
  }
}
