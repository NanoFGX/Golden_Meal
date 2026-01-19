import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/widgets/bottom_nav.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _resetEmailController = TextEditingController();

  bool _isLoading = false;
  bool _showReset = false;
  bool _obscurePass = true;

  // Golden Meal palette (match GoldenMeal.html)
  static const Color gmCream = Color(0xFFFDF8EC);
  static const Color gmGreen = Color(0xFF2E5C31);
  static const Color gmGold = Color(0xFFD4A373);
  static const Color gmGoldDark = Color(0xFFC29363);
  static const Color gmInput = Color(0xFFFFF9F0);
  static const Color gmBorder = Color(0xFFFCECC9);

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _resetEmailController.dispose();
    super.dispose();
  }

  // ✅ username → email lookup using "usernames" collection (works BEFORE login)
  Future<String?> _emailFromUsername(String username) async {
    final uname = username.trim().toLowerCase();
    if (uname.isEmpty) return null;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('usernames')
          .doc(uname)
          .get();

      if (!doc.exists) return null;

      final data = doc.data();
      if (data == null) return null;

      final email = data['email'];
      if (email is String && email.trim().isNotEmpty) return email.trim();
      return null;
    } catch (e) {
      // If rules block it, you'll see it here
      // ignore: avoid_print
      print("Username lookup failed: $e");
      return null;
    }
  }

  Future<void> _login(BuildContext context) async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    if (username.isEmpty || password.isEmpty) {
      _showSnack("Please enter username and password.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final email = await _emailFromUsername(username);
      if (email == null) {
        _showSnack("Username not found. Please register first.");
        return;
      }

      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (!context.mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const BottomNav()),
      );
    } on FirebaseAuthException catch (e) {
      _showSnack(e.message ?? "Login failed.");
    } catch (_) {
      _showSnack("Something went wrong. Please try again.");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Forgot password — EMAIL ONLY
  Future<void> _forgotPassword() async {
    final email = _resetEmailController.text.trim();

    if (email.isEmpty) {
      _showSnack("Please enter your email to reset password.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      _showSnack("Password reset email sent. Check your inbox.");
      if (mounted) setState(() => _showReset = false);
    } on FirebaseAuthException catch (e) {
      _showSnack(e.message ?? "Failed to send reset email.");
    } catch (_) {
      _showSnack("Something went wrong. Please try again.");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnack(String msg) {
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

  Widget _gmInput({
    required String label,
    required TextEditingController controller,
    IconData? icon,
    bool obscure = false,
    TextInputType keyboardType = TextInputType.text,
    Widget? trailing,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: gmInput,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: gmBorder),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: Colors.black45, size: 18),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: TextField(
              controller: controller,
              obscureText: obscure,
              keyboardType: keyboardType,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              decoration: InputDecoration(
                labelText: label,
                labelStyle: const TextStyle(
                  color: gmGreen,
                  fontWeight: FontWeight.w800,
                ),
                border: InputBorder.none,
              ),
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _primaryButton({
    required String text,
    required VoidCallback? onPressed,
    bool loading = false,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: gmGold,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: onPressed,
        child: loading
            ? const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: Colors.white,
          ),
        )
            : Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            color: Colors.white,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  Widget _outlineButton({
    required String text,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: gmGold, width: 2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: onPressed,
        child: const Text(
          "Register",
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: gmGold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: gmCream,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
            child: Column(
              children: [
                const SizedBox(height: 14),

                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: gmGreen,
                    borderRadius: BorderRadius.circular(40),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.12),
                        blurRadius: 18,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.restaurant_rounded,
                    size: 38,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 14),

                const Text(
                  "Golden Meal",
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Delicious & Nutritious Meals for Seniors",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black.withOpacity(0.55),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 22),

                Container(
                  width: double.infinity,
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
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: _showReset ? _resetView() : _loginView(context),
                  ),
                ),

                const SizedBox(height: 14),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.info_outline, size: 14, color: Colors.black.withOpacity(0.45)),
                    const SizedBox(width: 6),
                    Text(
                      "Tip: Use large text in Settings if needed.",
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.black.withOpacity(0.50),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _loginView(BuildContext context) {
    return Column(
      key: const ValueKey("login_view"),
      children: [
        Row(
          children: const [
            Icon(Icons.lock_rounded, color: gmGreen, size: 18),
            SizedBox(width: 8),
            Text(
              "Login",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: gmGreen,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        _gmInput(
          label: "Username",
          controller: _usernameController,
          icon: Icons.person_rounded,
        ),
        const SizedBox(height: 12),

        _gmInput(
          label: "Password",
          controller: _passwordController,
          icon: Icons.lock_rounded,
          obscure: _obscurePass,
          trailing: IconButton(
            onPressed: _isLoading ? null : () => setState(() => _obscurePass = !_obscurePass),
            icon: Icon(
              _obscurePass ? Icons.visibility_off_rounded : Icons.visibility_rounded,
              size: 18,
              color: Colors.black45,
            ),
          ),
        ),

        const SizedBox(height: 16),

        _primaryButton(
          text: "Login",
          loading: _isLoading,
          onPressed: _isLoading ? null : () => _login(context),
        ),

        const SizedBox(height: 12),

        _outlineButton(
          text: "Register",
          onPressed: _isLoading
              ? null
              : () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RegisterScreen()),
            );
          },
        ),

        const SizedBox(height: 10),

        TextButton(
          onPressed: _isLoading ? null : () => setState(() => _showReset = true),
          child: Text(
            "Forgot your password?",
            style: TextStyle(
              color: Colors.black.withOpacity(0.60),
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _resetView() {
    return Column(
      key: const ValueKey("reset_view"),
      children: [
        Row(
          children: const [
            Icon(Icons.email_rounded, color: gmGreen, size: 18),
            SizedBox(width: 8),
            Text(
              "Reset Password",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: gmGreen,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          "Enter your email and we’ll send you a reset link.",
          style: TextStyle(
            fontSize: 12,
            color: Colors.black.withOpacity(0.55),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),

        _gmInput(
          label: "Email",
          controller: _resetEmailController,
          icon: Icons.email_rounded,
          keyboardType: TextInputType.emailAddress,
        ),

        const SizedBox(height: 16),

        _primaryButton(
          text: "Send Reset Link",
          loading: _isLoading,
          onPressed: _isLoading ? null : _forgotPassword,
        ),

        const SizedBox(height: 8),

        TextButton(
          onPressed: _isLoading ? null : () => setState(() => _showReset = false),
          child: Text(
            "Back to Login",
            style: TextStyle(
              color: Colors.black.withOpacity(0.60),
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}
