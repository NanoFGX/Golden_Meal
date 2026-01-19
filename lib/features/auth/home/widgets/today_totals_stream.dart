import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class TodayTotalsStream extends StatelessWidget {
  final Widget Function(BuildContext context, double calories, int waterMl) builder;
  const TodayTotalsStream({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return builder(context, 0, 0);
    }

    final todayStart = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final todayEnd = todayStart.add(const Duration(days: 1));

    final mealsQuery = FirebaseFirestore.instance
        .collection("users").doc(user.uid)
        .collection("meal_logs")
        .where("consumedAt", isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart))
        .where("consumedAt", isLessThan: Timestamp.fromDate(todayEnd));

    final waterQuery = FirebaseFirestore.instance
        .collection("users").doc(user.uid)
        .collection("water_logs")
        .where("createdAt", isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart))
        .where("createdAt", isLessThan: Timestamp.fromDate(todayEnd));

    // Nest streams (simple + works)
    return StreamBuilder<QuerySnapshot>(
      stream: mealsQuery.snapshots(),
      builder: (context, mealSnap) {
        double calories = 0;

        if (mealSnap.hasData) {
          for (final d in mealSnap.data!.docs) {
            final data = d.data() as Map<String, dynamic>;
            final computed = (data["computed"] ?? {}) as Map<String, dynamic>;
            final c = computed["calories"];
            if (c is num) calories += c.toDouble();
          }
        }

        return StreamBuilder<QuerySnapshot>(
          stream: waterQuery.snapshots(),
          builder: (context, waterSnap) {
            int waterMl = 0;

            if (waterSnap.hasData) {
              for (final d in waterSnap.data!.docs) {
                final data = d.data() as Map<String, dynamic>;
                final ml = data["ml"];
                if (ml is num) waterMl += ml.toInt();
              }
            }

            return builder(context, calories, waterMl);
          },
        );
      },
    );
  }
}
