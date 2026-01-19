import 'package:flutter/material.dart';

import 'features/home/home_screen.dart';
import 'features/meals/meal_log_screen.dart';
import 'features/meals/add_meal_screen.dart';
import 'features/meals/nutrition_detail_screen.dart';
import 'features/schedule/schedule_screen.dart';
import 'features/forum/forum_screen.dart';
import 'features/chatbot/chatbot_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/workout/workout_screen.dart';

class AppRoutes {
  static const home = '/home';
  static const meals = '/meals';
  static const addMeal = '/addMeal';
  static const nutrition = '/nutrition';
  static const schedule = '/schedule';
  static const forum = '/forum';
  static const chat = '/chat';
  static const profile = '/profile';
  static const workout = '/workout';

  static Map<String, WidgetBuilder> routes = {
    home: (_) => const HomeScreen(),
    meals: (_) => const MealLogScreen(),
    addMeal: (_) => const AddMealScreen(),

    // ✅ add this too (even if onGenerateRoute handles it)
    nutrition: (_) => const NutritionDetailScreen(),

    schedule: (_) => const ScheduleScreen(),
    forum: (_) => const ForumScreen(),
    chat: (_) => const ChatbotScreen(),
    profile: (_) => const ProfileScreen(),
    workout: (_) => const WorkoutScreen(),
  };

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case nutrition:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const NutritionDetailScreen(),
        );

      default:
        final builder = routes[settings.name];
        if (builder != null) {
          return MaterialPageRoute(settings: settings, builder: builder);
        }

        // ✅ If unknown route happens, show Home instead of "Route not found"
        return MaterialPageRoute(builder: (_) => const HomeScreen());
    }
  }

  static void go(BuildContext context, String route, {Object? args}) {
    Navigator.pushNamed(context, route, arguments: args);
  }
}
