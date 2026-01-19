import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'delete_account_button.dart';

import 'package:my_app/core/theme.dart';
import 'package:my_app/features/auth/login_screen.dart';
import 'package:my_app/features/profile/accessibility_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!context.mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Logout failed: $e")),
      );
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text("Log out?"),
        content: const Text("You will need to sign in again to use the app."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Log out"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _logout(context);
    }
  }


  Future<void> _openEditProfile(BuildContext context) async {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EditProfileScreen()),
    );
  }

  Future<void> _openHealthInfo(BuildContext context) async {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const HealthInformationScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    // Fallbacks (UI will load Firestore values inside the card too)
    final displayName =
    (user?.displayName != null && user!.displayName!.trim().isNotEmpty)
        ? user.displayName!.trim()
        : "User";

    final email = user?.email ?? "No email";

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text("My Profile")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // ===== Top Profile Card (Golden Meal style) =====
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFFCECC9)),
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
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(Icons.person, size: 34),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StreamBuilder<DocumentSnapshot>(
                      stream: (user == null)
                          ? const Stream.empty()
                          : FirebaseFirestore.instance
                          .collection("users")
                          .doc(user.uid)
                          .snapshots(),
                      builder: (context, snap) {
                        String nameUI = displayName;
                        String emailUI = email;

                        if (snap.hasData && snap.data!.exists) {
                          final data =
                          snap.data!.data() as Map<String, dynamic>;

                          // ✅ FIX: your register screen stores "user_name", not "name"
                          final n = (data["user_name"] ??
                              data["name"] ??
                              "")
                              .toString()
                              .trim();
                          final e = (data["email"] ?? "").toString().trim();

                          if (n.isNotEmpty) nameUI = n;
                          if (e.isNotEmpty) emailUI = e;
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              nameUI,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              emailUI,
                              style: TextStyle(
                                color: Colors.black.withOpacity(0.60),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  IconButton(
                    tooltip: "Edit",
                    onPressed: () => _openEditProfile(context),
                    icon: const Icon(Icons.edit),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ===== Menu Tiles =====
            _tile(
              context,
              "Edit Profile",
              onTap: () => _openEditProfile(context),
            ),
            _tile(
              context,
              "Health Information",
              onTap: () => _openHealthInfo(context),
            ),
            _tile(
              context,
              "Accessibility Settings",
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AccessibilityScreen()),
                );
              },
            ),
            _tile(
              context,
              "Logout",
              isDanger: true,
              onTap: () => _confirmLogout(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(
      BuildContext context,
      String text, {
        required VoidCallback onTap,
        bool isDanger = false,
      }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFCECC9)),
      ),
      child: ListTile(
        title: Text(
          text,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: isDanger ? Colors.red : Colors.black87,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: isDanger ? Colors.red : Colors.black.withOpacity(0.45),
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

// ============================================================================
// ✅ EditProfileScreen (update Firestore + FirebaseAuth displayName)
// FIXED to use your registration keys:
// - name -> user_name
// - keeps email read-only
// - still allows phone/gender/address (extra fields are okay)
// ============================================================================

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Golden Meal palette (match other screens)
  static const Color gmCream = Color(0xFFFDF8EC);
  static const Color gmGreen = Color(0xFF2E5C31);
  static const Color gmGold = Color(0xFFD4A373);
  static const Color gmBorder = Color(0xFFFCECC9);
  static const Color gmInput = Color(0xFFFFF9F0);

  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _gender = TextEditingController();
  final _age = TextEditingController();
  final _address = TextEditingController();

  bool _loading = true;
  bool _saving = false;

  String _email = "";

  InputDecoration _decor(String hint, {IconData? icon}) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon, color: gmGreen),
      filled: true,
      fillColor: gmInput,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: gmBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: gmBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: gmGold, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = _auth.currentUser;
    if (user == null) {
      if (!mounted) return;
      setState(() => _loading = false);
      return;
    }

    try {
      _email = user.email ?? "";

      final doc = await _db.collection("users").doc(user.uid).get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;

        // ✅ FIX: use user_name (your register uses this)
        _name.text =
            (data["user_name"] ?? data["name"] ?? user.displayName ?? "")
                .toString();

        _phone.text = (data["phone"] ?? "").toString();
        _gender.text = (data["gender"] ?? "").toString();
        _age.text = (data["age"] ?? "").toString();
        _address.text = (data["address"] ?? "").toString();
      } else {
        _name.text = user.displayName ?? "";
      }
    } catch (_) {
      // ignore
    } finally {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final user = _auth.currentUser;
    if (user == null) return;

    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      final payload = {
        // ✅ FIX: store into user_name so it matches registration and login lookup table
        "user_name": _name.text.trim(),

        // keep email stored for easy reads
        "email": _email,

        "phone": _phone.text.trim(),
        "gender": _gender.text.trim(),
        "age": _age.text.trim(),
        "address": _address.text.trim(),
        "updated_at": FieldValue.serverTimestamp(),
      };

      await _db.collection("users").doc(user.uid).set(payload, SetOptions(merge: true));

      final newName = _name.text.trim();
      if (newName.isNotEmpty) {
        await user.updateDisplayName(newName);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Profile updated ✅")),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to update: $e")),
      );
    } finally {
      if (!mounted) return;
      setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _gender.dispose();
    _age.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: gmCream,
      appBar: AppBar(
        backgroundColor: gmCream,
        elevation: 0,
        iconTheme: const IconThemeData(color: gmGreen),
        centerTitle: true,
        title: const Text(
          "Edit Profile",
          style: TextStyle(color: gmGreen, fontWeight: FontWeight.w900),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
        children: [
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
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Personal Details",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: gmGreen,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _name,
                    decoration: _decor("Full Name", icon: Icons.person),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return "Name is required";
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    initialValue: _email,
                    enabled: false,
                    decoration: _decor("Email (cannot change)", icon: Icons.email),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: _decor("Phone Number", icon: Icons.phone),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _gender,
                    decoration: _decor("Gender", icon: Icons.wc),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _age,
                    keyboardType: TextInputType.number,
                    decoration: _decor("Age", icon: Icons.cake),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _address,
                    maxLines: 2,
                    decoration: _decor("Address", icon: Icons.home),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      icon: _saving
                          ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Icon(Icons.save_rounded, color: Colors.white),
                      label: Text(
                        _saving ? "Saving..." : "Save Changes",
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: gmGreen,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _saving ? null : _save,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Note: Password change is not available here.",
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.black.withOpacity(0.55),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// ✅ HealthInformationScreen
// - Loads existing values from registration: medical_history + health_information
// - Lets user UPDATE them
// - Lets user DELETE (clears to empty / "None")
// - Golden Meal UI concept
// ============================================================================

class HealthInformationScreen extends StatefulWidget {
  const HealthInformationScreen({super.key});

  @override
  State<HealthInformationScreen> createState() => _HealthInformationScreenState();
}

class _HealthInformationScreenState extends State<HealthInformationScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const Color gmCream = Color(0xFFFDF8EC);
  static const Color gmGreen = Color(0xFF2E5C31);
  static const Color gmGold = Color(0xFFD4A373);
  static const Color gmBorder = Color(0xFFFCECC9);
  static const Color gmInput = Color(0xFFFFF9F0);

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _medicalHistory = TextEditingController();
  final TextEditingController _healthInfo = TextEditingController();

  bool _loading = true;
  bool _saving = false;

  InputDecoration _decor(String label, {IconData? icon}) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: gmGreen, fontWeight: FontWeight.w800),
      prefixIcon: icon == null ? null : Icon(icon, color: gmGreen),
      filled: true,
      fillColor: gmInput,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: gmBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: gmBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: gmGold, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadHealth();
  }

  Future<void> _loadHealth() async {
    final user = _auth.currentUser;
    if (user == null) {
      if (!mounted) return;
      setState(() => _loading = false);
      return;
    }

    try {
      final doc = await _db.collection("users").doc(user.uid).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;

        // ✅ Pull registration data
        _medicalHistory.text = (data["medical_history"] ?? "").toString();
        _healthInfo.text = (data["health_information"] ?? "").toString();

        // nice fallback if you stored "None"
        if (_medicalHistory.text.trim() == "None") _medicalHistory.clear();
        if (_healthInfo.text.trim() == "None") _healthInfo.clear();
      }
    } catch (_) {
      // ignore
    } finally {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _saveHealth() async {
    final user = _auth.currentUser;
    if (user == null) return;

    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      await _db.collection("users").doc(user.uid).set({
        // ✅ Update the SAME keys your register screen uses
        "medical_history": _medicalHistory.text.trim().isEmpty ? "None" : _medicalHistory.text.trim(),
        "health_information": _healthInfo.text.trim().isEmpty ? "None" : _healthInfo.text.trim(),
        "updated_at": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Health info updated ✅")),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to update: $e")),
      );
    } finally {
      if (!mounted) return;
      setState(() => _saving = false);
    }
  }

  Future<void> _confirmClear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Clear Health Info?"),
        content: const Text("This will remove your saved health information."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Clear"),
          ),
        ],
      ),
    );

    if (ok != true) return;

    final user = _auth.currentUser;
    if (user == null) return;

    setState(() => _saving = true);

    try {
      await _db.collection("users").doc(user.uid).set({
        "medical_history": "None",
        "health_information": "None",
        "updated_at": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      _medicalHistory.clear();
      _healthInfo.clear();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Health info cleared ✅")),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to clear: $e")),
      );
    } finally {
      if (!mounted) return;
      setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _medicalHistory.dispose();
    _healthInfo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: gmCream,
      appBar: AppBar(
        backgroundColor: gmCream,
        elevation: 0,
        iconTheme: const IconThemeData(color: gmGreen),
        centerTitle: true,
        title: const Text(
          "Health Information",
          style: TextStyle(color: gmGreen, fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: "Clear",
            onPressed: _saving ? null : _confirmClear,
            icon: const Icon(Icons.delete_outline_rounded, color: gmGreen),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
        children: [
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
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Update your medical details",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: gmGreen,
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _medicalHistory,
                    maxLines: 3,
                    decoration: _decor(
                      "Medical History (from registration)",
                      icon: Icons.medical_information_rounded,
                    ),
                    validator: (v) {
                      // allow empty = saved as "None"
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),

                  TextFormField(
                    controller: _healthInfo,
                    maxLines: 3,
                    decoration: _decor(
                      "Health Information",
                      icon: Icons.health_and_safety_rounded,
                    ),
                    validator: (v) {
                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      icon: _saving
                          ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Icon(Icons.save_rounded, color: Colors.white),
                      label: Text(
                        _saving ? "Saving..." : "Save Health Info",
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: gmGreen,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _saving ? null : _saveHealth,
                    ),
                  ),

                  const SizedBox(height: 10),
                  Text(
                    "Tip: Leave blank to save as “None”. Use the trash icon to clear.",
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.black.withOpacity(0.55),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
