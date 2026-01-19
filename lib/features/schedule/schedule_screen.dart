import 'package:flutter/material.dart';
import '../../services/notification_service.dart';


class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  // Golden Meal palette
  static const Color gmCream = Color(0xFFFDF8EC);
  static const Color gmGreen = Color(0xFF2E5C31);
  static const Color gmGold = Color(0xFFD4A373);
  static const Color gmBorder = Color(0xFFFCECC9);
  static const Color gmInput = Color(0xFFFFF9F0);

  // reminder toggle state (can later save to Firestore if you want)
  bool breakfastOn = true;
  bool lunchOn = true;
  bool dinnerOn = true;

  @override
  void initState() {
    super.initState();
    // You can also auto-schedule defaults here if you want:
    // _applyDefaults();
  }

  Future<void> _toggleMeal({
    required int notifId,
    required bool enable,
    required String meal,
    required int hour,
    required int minute,
  }) async {
    if (enable) {
      await NotificationService.instance.scheduleDaily(
        id: notifId,
        title: "Golden Meal Reminder",
        body: "Time for $meal 🍽️",
        hour: hour,
        minute: minute,
      );

      if (!mounted) return;
      _snack("Reminder ON for $meal");
    } else {
      await NotificationService.instance.cancel(notifId);

      if (!mounted) return;
      _snack("Reminder OFF for $meal");
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: gmGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: gmCream,
      appBar: AppBar(
        backgroundColor: gmCream,
        elevation: 0,
        iconTheme: const IconThemeData(color: gmGreen),
        title: const Text(
          "Meal Schedule",
          style: TextStyle(color: gmGreen, fontWeight: FontWeight.w900),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
        children: [
          _headerCard(),
          const SizedBox(height: 14),

          _sectionTitle("Today’s Meals"),
          const SizedBox(height: 10),

          _scheduleTile(
            notifId: 1001,
            timeText: "08:00 AM",
            meal: "Breakfast",
            description: "Start your day with balanced energy.",
            icon: Icons.free_breakfast_rounded,
            enabled: breakfastOn,
            onChanged: (v) async {
              setState(() => breakfastOn = v);
              await _toggleMeal(
                notifId: 1001,
                enable: v,
                meal: "Breakfast",
                hour: 8,
                minute: 0,
              );
            },
          ),

          const SizedBox(height: 10),

          _scheduleTile(
            notifId: 1002,
            timeText: "01:00 PM",
            meal: "Lunch",
            description: "A healthy plate helps sustain strength.",
            icon: Icons.lunch_dining_rounded,
            enabled: lunchOn,
            onChanged: (v) async {
              setState(() => lunchOn = v);
              await _toggleMeal(
                notifId: 1002,
                enable: v,
                meal: "Lunch",
                hour: 13,
                minute: 0,
              );
            },
          ),

          const SizedBox(height: 10),

          _scheduleTile(
            notifId: 1003,
            timeText: "07:00 PM",
            meal: "Dinner",
            description: "Keep dinner light for better rest.",
            icon: Icons.dinner_dining_rounded,
            enabled: dinnerOn,
            onChanged: (v) async {
              setState(() => dinnerOn = v);
              await _toggleMeal(
                notifId: 1003,
                enable: v,
                meal: "Dinner",
                hour: 19,
                minute: 0,
              );
            },
          ),

          const SizedBox(height: 16),

          _sectionTitle("Tips"),
          const SizedBox(height: 10),
          _tipCard(),
        ],
      ),
    );
  }

  Widget _headerCard() {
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
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.alarm_rounded, color: gmGold),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              "Turn on reminders so you don’t miss meal times. This supports consistent nutrition habits.",
              style: TextStyle(
                color: Colors.white.withOpacity(0.88),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return const Text(
      "",
    ).toString().isEmpty
        ? Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w900,
        color: gmGreen,
      ),
    )
        : const SizedBox.shrink();
  }

  Widget _scheduleTile({
    required int notifId,
    required String timeText,
    required String meal,
    required String description,
    required IconData icon,
    required bool enabled,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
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
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: gmInput,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: gmBorder),
            ),
            child: Icon(icon, color: gmGreen),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meal,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  timeText,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: gmGreen,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black.withOpacity(0.55),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: enabled,
            activeColor: gmGreen,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _tipCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: gmBorder),
      ),
      child: Text(
        "• Eat regularly to maintain energy\n"
            "• Drink water throughout the day\n"
            "• Avoid heavy meals late at night",
        style: TextStyle(
          fontSize: 12,
          height: 1.5,
          color: Colors.black.withOpacity(0.70),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
