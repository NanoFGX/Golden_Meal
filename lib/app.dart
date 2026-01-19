import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'core/theme.dart';
import 'core/widgets/bottom_nav.dart';
import 'features/auth/login_screen.dart';
import 'routes.dart';

class GoldenMealApp extends StatelessWidget {
  const GoldenMealApp({super.key});

  Route<dynamic> _fallbackRoute(RouteSettings settings) {
    // If a route name is not found, avoid crashing
    return MaterialPageRoute(
      builder: (_) => const Scaffold(
        body: Center(
          child: Text("Route not found"),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,

      // ✅ Keep your routes map
      routes: AppRoutes.routes,

      // ✅ Important: prevent "unknown route" issues
      onUnknownRoute: (settings) => _fallbackRoute(settings),

      // ✅ KEEP your auth logic exactly the same
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // While checking auth state (first load / reconnect)
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          // If user is signed in -> go to main app (bottom nav)
          if (snapshot.hasData && snapshot.data != null) {
            return const BottomNav();
          }

          // If user is not signed in -> go to login
          return const LoginScreen();
        },
      ),
    );
  }
}
