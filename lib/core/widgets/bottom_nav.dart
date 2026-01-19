import 'package:flutter/material.dart';

import '../../features/home/home_screen.dart';
import '../../features/meals/meal_log_screen.dart';
import '../../features/schedule/schedule_screen.dart';
import '../../features/forum/forum_screen.dart';
import '../../features/chatbot/chatbot_screen.dart';
import '../../features/profile/profile_screen.dart';

class BottomNav extends StatefulWidget {
  const BottomNav({super.key});

  @override
  State<BottomNav> createState() => _BottomNavState();
}

class _BottomNavState extends State<BottomNav> {
  int index = 0;

  // Keeps page states (scroll position + widget state) when switching tabs.
  final PageStorageBucket _bucket = PageStorageBucket();

  late final List<Widget> pages = [
    const HomeScreen(key: PageStorageKey<String>('home')),
    const MealLogScreen(key: PageStorageKey<String>('meals')),
    const ScheduleScreen(key: PageStorageKey<String>('schedule')),
    const ForumScreen(key: PageStorageKey<String>('forum')),
    const ChatbotScreen(key: PageStorageKey<String>('chatbot')),
    const ProfileScreen(key: PageStorageKey<String>('profile')),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageStorage(
        bucket: _bucket,
        child: IndexedStack(
          index: index,
          children: pages,
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: index,
        type: BottomNavigationBarType.fixed, // required for >3 tabs
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
        onTap: (i) => setState(() => index = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.restaurant), label: 'Meals'),
          BottomNavigationBarItem(icon: Icon(Icons.schedule), label: 'Schedule'),
          BottomNavigationBarItem(icon: Icon(Icons.forum), label: 'Forum'),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'AI'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}
