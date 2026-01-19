import 'dart:convert';
import 'package:http/http.dart' as http;

class OFFFood {
  final String id; // use OFF "code" if available, else generated
  final String name;
  final String? imageUrl;

  // per 100g/ml (OFF usually gives _100g)
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double sugar;
  final double sodiumMg;

  OFFFood({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.sugar,
    required this.sodiumMg,
  });

  Map<String, dynamic> toFirestore() => {
    "name": name,
    "imageUrl": imageUrl,
    "per100g": {
      "calories": calories,
      "protein": protein,
      "carbs": carbs,
      "fat": fat,
      "sugar": sugar,
      "sodium": sodiumMg, // store mg
    },
    "source": "OpenFoodFacts",
    "updatedAt": DateTime.now().toIso8601String(),
  };
}

class OpenFoodFactsService {
  // Helpers: safely read numbers
  double _num(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0.0;
  }

  // OFF sodium is usually in g (sodium_100g). Convert to mg.
  double _sodiumMg(Map<String, dynamic> nutr) {
    // prefer sodium_100g if present
    final sodiumG = _num(nutr["sodium_100g"]);
    if (sodiumG > 0) return sodiumG * 1000.0;

    // fallback: salt_100g (salt -> sodium approx = salt * 0.4)
    final saltG = _num(nutr["salt_100g"]);
    if (saltG > 0) return saltG * 0.4 * 1000.0;

    return 0.0;
  }

  Future<List<OFFFood>> search(String query, {int pageSize = 20}) async {
    final q = query.trim();
    if (q.isEmpty) return [];

    final uri = Uri.parse(
      "https://world.openfoodfacts.org/cgi/search.pl"
          "?search_terms=${Uri.encodeComponent(q)}"
          "&search_simple=1&action=process&json=1&page_size=$pageSize",
    );

    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception("OpenFoodFacts error ${res.statusCode}");
    }

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final products = (data["products"] as List?) ?? [];

    final results = <OFFFood>[];

    for (final p in products) {
      final prod = (p as Map).cast<String, dynamic>();

      final name = (prod["product_name"] ??
          prod["generic_name"] ??
          prod["abbreviated_product_name"] ??
          "")
          .toString()
          .trim();

      // skip empty names
      if (name.isEmpty) continue;

      final code = (prod["code"] ?? "").toString();
      final imageUrl = (prod["image_url"] ?? prod["image_front_url"])?.toString();

      final nutr = (prod["nutriments"] as Map?)?.cast<String, dynamic>() ?? {};

      // calories: OFF sometimes uses energy-kcal_100g or energy_100g (kJ)
      final kcal = _num(nutr["energy-kcal_100g"]);
      final protein = _num(nutr["proteins_100g"]);
      final carbs = _num(nutr["carbohydrates_100g"]);
      final fat = _num(nutr["fat_100g"]);
      final sugar = _num(nutr["sugars_100g"]);
      final sodiumMg = _sodiumMg(nutr);

      results.add(
        OFFFood(
          id: code.isNotEmpty ? "off_$code" : "off_${name.hashCode}",
          name: name,
          imageUrl: imageUrl,
          calories: kcal,
          protein: protein,
          carbs: carbs,
          fat: fat,
          sugar: sugar,
          sodiumMg: sodiumMg,
        ),
      );
    }

    return results;
  }
}
