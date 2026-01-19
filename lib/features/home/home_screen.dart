import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../routes.dart';
import '../auth/home/widgets/today_totals_stream.dart';


class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // Golden Meal palette
  static const Color gmCream = Color(0xFFFDF8EC);
  static const Color gmGreen = Color(0xFF2E5C31);
  static const Color gmGold = Color(0xFFD4A373);
  static const Color gmGoldDark = Color(0xFFC29363);
  static const Color gmInput = Color(0xFFFFF9F0);
  static const Color gmBorder = Color(0xFFFCECC9);

  Future<Map<String, dynamic>?> _loadUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    if (!doc.exists) return null;
    return doc.data();
  }

  Future<void> _addWater(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    int selectedMl = 250;

    await showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text("Add Water"),
          content: StatefulBuilder(
            builder: (ctx, setLocal) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("Select amount (ml)"),
                  const SizedBox(height: 10),
                  DropdownButton<int>(
                    value: selectedMl,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(value: 150, child: Text("150 ml")),
                      DropdownMenuItem(value: 250, child: Text("250 ml")),
                      DropdownMenuItem(value: 350, child: Text("350 ml")),
                      DropdownMenuItem(value: 500, child: Text("500 ml")),
                    ],
                    onChanged: (v) => setLocal(() => selectedMl = v ?? 250),
                  ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: gmGreen),
              onPressed: () async {
                await FirebaseFirestore.instance
                    .collection("users")
                    .doc(user.uid)
                    .collection("water_logs")
                    .add({
                  "ml": selectedMl,
                  "createdAt": FieldValue.serverTimestamp(),
                });

                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text("Add"),
            ),
          ],
        );
      },
    );
  }

  String _formatWater(int waterMl) {
    if (waterMl >= 1000) {
      final liters = (waterMl / 1000);
      return "${liters.toStringAsFixed(1)} L";
    }
    return "$waterMl ml";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: gmCream,
      appBar: AppBar(
        backgroundColor: gmCream,
        elevation: 0,
        centerTitle: false,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Golden Meal",
              style: TextStyle(
                color: gmGreen,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
            SizedBox(height: 2),
            Text(
              "Berilmu Berbakti",
              style: TextStyle(
                color: Colors.black54,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _loadUser(),
        builder: (context, snap) {
          final data = snap.data;
          final username = (data?['username'] ?? data?['user_name'] ?? "User").toString();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            children: [
              _welcomeHeader(username),
              const SizedBox(height: 14),

              _highlightCard(
                title: "Workout Suggestions",
                subtitle: "Low impact exercises tailored for your mobility.",
                buttonText: "View Workout Plans",
                icon: Icons.directions_walk_rounded,
                onPressed: () => Navigator.pushNamed(context, AppRoutes.workout),
              ),

              const SizedBox(height: 18),

              _sectionTitle("Health Summary"),
              const SizedBox(height: 10),

              // ✅ dynamic Calories + Water (from TodayTotalsStream)
              TodayTotalsStream(
                builder: (context, calories, waterMl) {
                  return Row(
                    children: [
                      _Stat(
                        "Calories",
                        calories.round().toString(),
                        Icons.local_fire_department_rounded,
                        subtitle: "kcal",
                        onTap: () => Navigator.pushNamed(context, AppRoutes.meals),
                      ),
                      const SizedBox(width: 10),
                      _Stat(
                        "Water",
                        _formatWater(waterMl),
                        Icons.water_drop_rounded,
                        subtitle: "today",
                        onTap: () => _addWater(context),
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 18),

              _sectionTitle("Meal Recommendations"),
              const SizedBox(height: 10),
              _mealRow(),

              const SizedBox(height: 18),

              _sectionTitle("Quick Actions"),
              const SizedBox(height: 10),
              _quickActions(context),

              const SizedBox(height: 18),

              _sectionTitle("Community"),
              const SizedBox(height: 10),
              _communityCard(
                onTap: () => Navigator.pushNamed(context, AppRoutes.forum),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _welcomeHeader(String username) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: gmBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: gmGreen.withOpacity(0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: gmGreen.withOpacity(0.12)),
            ),
            child: const Icon(Icons.waving_hand_rounded, color: gmGreen),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Hello, $username 👋",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Let's stay healthy today!",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black.withOpacity(0.55),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _highlightCard({
    required String title,
    required String subtitle,
    required String buttonText,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: gmGreen,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.10),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            top: -20,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.10),
                borderRadius: BorderRadius.circular(45),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: gmGold, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.85),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: gmGold,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: onPressed,
                  child: Text(
                    buttonText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w900,
        color: gmGreen,
      ),
    );
  }

  Widget _mealRow() {
    return SizedBox(
      height: 175,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _mealCard("Healthy Rice", "350 kcal", Icons.rice_bowl_rounded),
          _mealCard("Veg Soup", "220 kcal", Icons.soup_kitchen_rounded),
          _mealCard("Fruit Bowl", "180 kcal", Icons.apple_rounded),
        ],
      ),
    );
  }

  Widget _mealCard(String name, String calories, IconData icon) {
    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: gmBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 78,
            width: double.infinity,
            decoration: BoxDecoration(
              color: gmInput,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: gmBorder),
            ),
            child: Center(
              child: Icon(icon, size: 38, color: gmGoldDark),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            calories,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              color: gmGreen,
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickActions(BuildContext context) {
    return Column(
      children: [
        _actionButton(
          icon: Icons.restaurant_rounded,
          text: "Log Meal",
          onTap: () => Navigator.pushNamed(context, AppRoutes.meals),
          // or AppRoutes.addMeal if you want direct add
        ),
        const SizedBox(height: 10),
        _actionButton(
          icon: Icons.schedule_rounded,
          text: "View Schedule",
          onTap: () => Navigator.pushNamed(context, AppRoutes.schedule),
        ),
        const SizedBox(height: 10),
        _actionButton(
          icon: Icons.smart_toy_rounded,
          text: "Chat with AI Assistant",
          onTap: () => Navigator.pushNamed(context, AppRoutes.chat),
        ),
      ],
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String text,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: gmGold,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 14,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _communityCard({required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: gmBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 14,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: gmGreen.withOpacity(0.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.forum_rounded, color: gmGreen),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                "Join today’s community discussion and stay connected.",
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.black.withOpacity(0.70),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: Colors.black.withOpacity(0.35)),
          ],
        ),
      ),
    );
  }
}

// ✅ updated Stat card to support onTap + subtitle
class _Stat extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final String subtitle;
  final VoidCallback? onTap;

  const _Stat(
      this.title,
      this.value,
      this.icon, {
        this.subtitle = "",
        this.onTap,
      });

  static const Color gmGreen = Color(0xFF2E5C31);
  static const Color gmBorder = Color(0xFFFCECC9);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: gmBorder),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 14,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: gmGreen.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 18, color: gmGreen),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 10,
                  color: Colors.black45,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 9,
                    color: Colors.black38,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ]
            ],
          ),
        ),
      ),
    );
  }
}
