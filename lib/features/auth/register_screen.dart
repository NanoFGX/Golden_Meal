import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _medicalHistoryController = TextEditingController();

  bool _isLoading = false;

  int _age = 65;
  int _heightCm = 165;
  int _weightKg = 65;

  String? _gender;

  static const Color gmCream = Color(0xFFFDF8EC);
  static const Color gmGreen = Color(0xFF2E5C31);
  static const Color gmGold = Color(0xFFD4A373);
  static const Color gmGoldDark = Color(0xFFC29363);
  static const Color gmBorder = Color(0xFFFCECC9);
  static const Color gmInput = Color(0xFFFFF9F0);

  String normalizeUsername(String input) {
    return input
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll(RegExp(r'[^a-z0-9_]'), '');
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _usernameController.dispose();
    _medicalHistoryController.dispose();
    super.dispose();
  }

  Future<void> _register(BuildContext context) async {
    final rawUsername = _usernameController.text.trim();
    final usernameKey = normalizeUsername(rawUsername);

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;
    final medicalHistory = _medicalHistoryController.text.trim();

    if (rawUsername.isEmpty ||
        usernameKey.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty ||
        medicalHistory.isEmpty) {
      _showSnack(context, "Please fill in all fields.");
      return;
    }

    if (_gender == null || (_gender != "Male" && _gender != "Female")) {
      _showSnack(context, "Please select your gender (Male/Female).");
      return;
    }

    if (password != confirmPassword) {
      _showSnack(context, "Passwords do not match.");
      return;
    }

    if (password.length < 6) {
      _showSnack(context, "Password must be at least 6 characters.");
      return;
    }

    if (_age < 1 || _age > 120) {
      _showSnack(context, "Please choose a valid age.");
      return;
    }
    if (_heightCm < 80 || _heightCm > 250) {
      _showSnack(context, "Please choose a valid height (cm).");
      return;
    }
    if (_weightKg < 20 || _weightKg > 300) {
      _showSnack(context, "Please choose a valid weight (kg).");
      return;
    }

    setState(() => _isLoading = true);

    try {
      // ✅ check existing username doc (but allow re-claim if it points to dead uid)
      final usernameRef =
      FirebaseFirestore.instance.collection('usernames').doc(usernameKey);
      final unameDoc = await usernameRef.get();

      if (unameDoc.exists) {
        final data = unameDoc.data() ?? {};
        final existingUid = data['uid'];

        bool uidStillExists = false;
        if (existingUid is String && existingUid.isNotEmpty) {
          final userDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(existingUid)
              .get();
          uidStillExists = userDoc.exists;
        }

        // ✅ If username is still owned by an active profile, block it
        if (uidStillExists) {
          _showSnack(context, "Username already taken. Choose another one.");
          return;
        }

        // ✅ Otherwise allow re-claiming the usernameKey (stale mapping)
        // (we continue registration flow)
      }

      UserCredential credential;

      try {
        // ✅ Try create auth user normally
        credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      } on FirebaseAuthException catch (e) {
        // ✅ KEY FIX:
        // If email already exists, DO NOT try to create a new auth user.
        // Instead: ask user to login, but still make sure username mapping exists.
        if (e.code == 'email-already-in-use') {
          // Ensure username -> email mapping exists for login flow
          await usernameRef.set({
            'email': email,
            'uid': null, // we don't know uid without login
            'username': rawUsername,
            'updated_at': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

          _showSnack(
            context,
            "Email already registered. Please login instead (username mapping fixed).",
          );
          return;
        }
        rethrow;
      }

      final user = credential.user;
      final uid = user?.uid;
      if (uid == null) {
        _showSnack(context, "Registration failed. Please try again.");
        return;
      }

      await user!.updateDisplayName(rawUsername);

      // ✅ store main profile
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'user_name': rawUsername,
        'username': rawUsername,
        'username_key': usernameKey,
        'email': email,
        'gender': _gender,
        'age': _age,
        'height_cm': _heightCm,
        'weight_kg': _weightKg,
        'medical_history': medicalHistory,
        'health_information': 'None',
        'user_accessibility': 'Normal',
        'isAdmin': false,
      }, SetOptions(merge: true));

      // ✅ IMPORTANT: create mapping for login (always write/repair it)
      await usernameRef.set({
        'email': email,
        'uid': uid,
        'username': rawUsername,
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!context.mounted) return;
      _showSnack(context, "Account created successfully!");
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      final message = _mapAuthError(e);
      if (context.mounted) _showSnack(context, message);
    } catch (e) {
      if (context.mounted) _showSnack(context, "Something went wrong: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Invalid email address.';
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'weak-password':
        return 'Password is too weak. Try a stronger one.';
      case 'operation-not-allowed':
        return 'Email/password accounts are not enabled in Firebase.';
      case 'network-request-failed':
        return 'Network error. Check your connection.';
      default:
        return e.message ?? 'Registration failed. Please try again.';
    }
  }

  void _showSnack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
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
          "Register",
          style: TextStyle(color: gmGreen, fontWeight: FontWeight.w800),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            _headerCard(),
            const SizedBox(height: 14),
            Container(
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
              child: Column(
                children: [
                  _input("Username", controller: _usernameController),
                  _input("Email",
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress),
                  const SizedBox(height: 4),
                  _genderCard(),
                  const SizedBox(height: 10),
                  _pickerCard(
                    title: "Age",
                    subtitle: "Select your age (years)",
                    valueText: "$_age",
                    icon: Icons.cake_rounded,
                    onTap: () => _pickNumberSheet(
                      context: context,
                      title: "Select Age",
                      unit: "years",
                      min: 1,
                      max: 120,
                      initial: _age,
                      onChanged: (v) => setState(() => _age = v),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _pickerCard(
                    title: "Height",
                    subtitle: "Select your height (cm)",
                    valueText: "$_heightCm cm",
                    icon: Icons.height_rounded,
                    onTap: () => _pickNumberSheet(
                      context: context,
                      title: "Select Height",
                      unit: "cm",
                      min: 80,
                      max: 250,
                      initial: _heightCm,
                      onChanged: (v) => setState(() => _heightCm = v),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _pickerCard(
                    title: "Weight",
                    subtitle: "Select your weight (kg)",
                    valueText: "$_weightKg kg",
                    icon: Icons.monitor_weight_rounded,
                    onTap: () => _pickNumberSheet(
                      context: context,
                      title: "Select Weight",
                      unit: "kg",
                      min: 20,
                      max: 300,
                      initial: _weightKg,
                      onChanged: (v) => setState(() => _weightKg = v),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _input(
                    "Medical History",
                    controller: _medicalHistoryController,
                    maxLines: 3,
                    hint: "Example: asthma, diabetes, allergies, none",
                  ),
                  _input("Password",
                      controller: _passwordController, isPassword: true),
                  _input("Confirm Password",
                      controller: _confirmPasswordController,
                      isPassword: true),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: gmGreen,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed:
                      _isLoading ? null : () => _register(context),
                      child: _isLoading
                          ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                            strokeWidth: 3, color: gmGold),
                      )
                          : const Text(
                        "Create Account",
                        style: TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                            fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- the rest of your widgets (unchanged) ----

  Widget _headerCard() {
    return Container(
      width: double.infinity,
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
            child: const Icon(Icons.person_add_alt_1_rounded, color: gmGold),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Create Account",
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Colors.white)),
                SizedBox(height: 4),
                Text("Fill your details to start tracking meals & health.",
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white70)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _input(
      String label, {
        bool isPassword = false,
        required TextEditingController controller,
        TextInputType keyboardType = TextInputType.text,
        int maxLines = 1,
        String? hint,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        obscureText: isPassword,
        keyboardType: keyboardType,
        maxLines: maxLines,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          filled: true,
          fillColor: gmCream,
          labelStyle: const TextStyle(color: gmGreen, fontWeight: FontWeight.w800),
          hintStyle: TextStyle(color: Colors.black.withOpacity(0.45)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: gmBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: gmBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: gmGreen, width: 1.4),
          ),
        ),
      ),
    );
  }

  Widget _genderCard() {
    final valueText = _gender ?? "Select";
    return InkWell(
      onTap: _isLoading ? null : () => _pickGenderSheet(context),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: gmInput,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: gmBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: gmGreen.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.wc_rounded, color: gmGreen),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Gender",
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: gmGreen,
                          fontSize: 13)),
                  const SizedBox(height: 2),
                  Text("Male or Female only",
                      style: TextStyle(
                          fontSize: 11,
                          color: Colors.black.withOpacity(0.55),
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Text(valueText,
                style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Colors.black87,
                    fontSize: 13)),
            const SizedBox(width: 8),
            Icon(Icons.expand_more_rounded, color: Colors.black.withOpacity(0.35)),
          ],
        ),
      ),
    );
  }

  Future<void> _pickGenderSheet(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20))),
              const SizedBox(height: 10),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text("Select Gender",
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: gmGreen)),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.male_rounded, color: gmGreen),
                title: const Text("Male", style: TextStyle(fontWeight: FontWeight.w800)),
                onTap: () {
                  setState(() => _gender = "Male");
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                leading: const Icon(Icons.female_rounded, color: gmGreen),
                title: const Text("Female", style: TextStyle(fontWeight: FontWeight.w800)),
                onTap: () {
                  setState(() => _gender = "Female");
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _pickerCard({
    required String title,
    required String subtitle,
    required String valueText,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: _isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: gmInput,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: gmBorder)),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: gmGreen.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: gmGreen),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: gmGreen,
                          fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: TextStyle(
                          fontSize: 11,
                          color: Colors.black.withOpacity(0.55),
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Text(valueText,
                style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Colors.black87,
                    fontSize: 13)),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, color: Colors.black.withOpacity(0.35)),
          ],
        ),
      ),
    );
  }

  Future<void> _pickNumberSheet({
    required BuildContext context,
    required String title,
    required String unit,
    required int min,
    required int max,
    required int initial,
    required ValueChanged<int> onChanged,
  }) async {
    int temp = initial;

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                      width: 42,
                      height: 5,
                      decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20))),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(title,
                            style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                color: gmGreen)),
                      ),
                      TextButton(
                        onPressed: () {
                          onChanged(temp);
                          Navigator.pop(ctx);
                        },
                        child: const Text("Done",
                            style: TextStyle(
                                fontWeight: FontWeight.w900, color: gmGoldDark)),
                      ),
                    ],
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                        color: gmInput,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: gmBorder)),
                    child: Center(
                      child: Text("Selected: $temp $unit",
                          style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: gmGreen)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 190,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        IgnorePointer(
                          child: Container(
                            height: 50,
                            decoration: BoxDecoration(
                              border: Border(
                                top: BorderSide(
                                    color: gmGold.withOpacity(0.65), width: 2),
                                bottom: BorderSide(
                                    color: gmGold.withOpacity(0.65), width: 2),
                              ),
                            ),
                          ),
                        ),
                        ListWheelScrollView.useDelegate(
                          itemExtent: 44,
                          physics: const FixedExtentScrollPhysics(),
                          onSelectedItemChanged: (index) {
                            setModalState(() {
                              temp = min + index;
                            });
                          },
                          controller: FixedExtentScrollController(
                              initialItem: (initial - min).clamp(0, max - min)),
                          childDelegate: ListWheelChildBuilderDelegate(
                            childCount: (max - min) + 1,
                            builder: (context, index) {
                              final value = min + index;
                              final isSelected = value == temp;
                              return Center(
                                child: Text(
                                  "$value $unit",
                                  style: TextStyle(
                                    fontSize: isSelected ? 22 : 15,
                                    fontWeight:
                                    isSelected ? FontWeight.w900 : FontWeight.w600,
                                    color: isSelected ? gmGreen : Colors.black45,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
