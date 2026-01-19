import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../routes.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // Golden Meal palette (match your wireframe / html)
  static const Color gmCream = Color(0xFFFDF8EC);
  static const Color gmGreen = Color(0xFF2E5C31);
  static const Color gmGold = Color(0xFFD4A373);
  static const Color gmGoldDark = Color(0xFFC29363);
  static const Color gmBorder = Color(0xFFFCECC9);
  static const Color gmInput = Color(0xFFFFF9F0);

  Future<Map<String, dynamic>?> _loadUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    final doc =
    await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    if (!doc.exists) return null;
    return doc.data();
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

          // ✅ Hello Username (fallback to user_name, then User)
          final username =
          (data?['username'] ?? data?['user_name'] ?? "User").toString();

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
                onPressed: () {
                  Navigator.pushNamed(context, AppRoutes.workout);
                },
              ),

              const SizedBox(height: 18),

              _sectionTitle("Health Summary"),
              const SizedBox(height: 10),
              _healthSummary(), // ✅ Water removed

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
              _communityCard(context),
            ],
          );
        },
      ),
    );
  }

  // ✅ Header: Hello Username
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

  // Highlight card (Workout Suggestions)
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

  // ✅ Health Summary (Water removed)
  Widget _healthSummary() {
    return Row(
      children: const [
        _Stat("Calories", "1,200", Icons.local_fire_department_rounded),
        SizedBox(width: 10),
        _Stat("Steps", "3,200", Icons.directions_walk_rounded),
      ],
    );
  }

  // Meal Recommendations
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

  // Quick Actions (named routes)
  Widget _quickActions(BuildContext context) {
    return Column(
      children: [
        _actionButton(
          icon: Icons.restaurant_rounded,
          text: "Log Meal",
          onTap: () => Navigator.pushNamed(context, AppRoutes.meals),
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

  Widget _communityCard(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, AppRoutes.forum),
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

// Health Summary widget
class _Stat extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _Stat(this.title, this.value, this.icon);

  static const Color gmGreen = Color(0xFF2E5C31);
  static const Color gmBorder = Color(0xFFFCECC9);

  @override
  Widget build(BuildContext context) {
    return Expanded(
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
          ],
        ),
      ),
    );
  }
}
