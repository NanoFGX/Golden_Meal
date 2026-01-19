// delete_account_button.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class DeleteAccountButton extends StatefulWidget {
  const DeleteAccountButton({super.key});

  @override
  State<DeleteAccountButton> createState() => _DeleteAccountButtonState();
}

class _DeleteAccountButtonState extends State<DeleteAccountButton> {
  bool _loading = false;

  // Golden Meal palette
  static const Color gmGreen = Color(0xFF2E5C31);
  static const Color gmGold = Color(0xFFD4A373);
  static const Color gmBorder = Color(0xFFFCECC9);
  static const Color gmCream = Color(0xFFFDF8EC);

  Future<void> _deleteAccount() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text("Delete Account"),
          content: const Text(
            "This will permanently delete your account.\n\n"
                "After deletion, you can register again using the same email.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text("Delete"),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    setState(() => _loading = true);

    try {
      final uid = user.uid;

      // ✅ Read username_key BEFORE deleting user doc
      String usernameKey = "";
      try {
        final snap =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
        final data = snap.data();
        usernameKey = (data?['username_key'] ?? "").toString().trim();
      } catch (_) {
        // ignore
      }

      // ✅ Delete user profile doc
      await FirebaseFirestore.instance.collection('users').doc(uid).delete();

      // ✅ Delete usernames mapping too (so username can be reused)
      if (usernameKey.isNotEmpty) {
        try {
          await FirebaseFirestore.instance
              .collection('usernames')
              .doc(usernameKey)
              .delete();
        } catch (_) {
          // ignore
        }
      }

      // ✅ Delete FirebaseAuth user (this frees the email)
      await user.delete();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Account deleted ✅ Email can be reused now."),
          backgroundColor: gmGreen,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
    } on FirebaseAuthException catch (e) {
      // Common: requires-recent-login
      if (!mounted) return;

      final msg = (e.code == "requires-recent-login")
          ? "Please logout and login again, then try delete."
          : "Failed: ${e.code} — ${e.message ?? ""}";

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Failed: $e"),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // ✅ Profile-friendly “Danger Card” style (not a loud red primary button)
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: gmCream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: gmBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.delete_forever_rounded, color: Colors.red),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Delete Account",
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: Colors.red,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  "Permanently remove your account",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _loading ? null : _deleteAccount,
              child: _loading
                  ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.4,
                ),
              )
                  : const Text(
                "Delete",
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
