import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ForumScreen extends StatefulWidget {
  const ForumScreen({super.key});

  @override
  State<ForumScreen> createState() => _ForumScreenState();
}

class _ForumScreenState extends State<ForumScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ✅ Golden Meal palette (same style as your other screens)
  static const Color gmCream = Color(0xFFFDF8EC);
  static const Color gmGreen = Color(0xFF2E5C31);
  static const Color gmGold = Color(0xFFD4A373);
  static const Color gmBorder = Color(0xFFFCECC9);
  static const Color gmInput = Color(0xFFFFF9F0);

  // ✅ small cache to avoid querying username repeatedly
  String? _cachedUsername;

  InputDecoration _gmInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: gmInput,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: gmBorder, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: gmBorder, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: gmGold, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }

  Future<String> _getUsername() async {
    if (_cachedUsername != null && _cachedUsername!.trim().isNotEmpty) {
      return _cachedUsername!;
    }

    final user = _auth.currentUser;
    if (user == null) return "Anonymous";

    try {
      final snap = await _db.collection("users").doc(user.uid).get();
      if (!snap.exists) return "Anonymous";
      final data = snap.data() as Map<String, dynamic>;
      final username = (data["username"] ?? "").toString().trim();
      _cachedUsername = username.isNotEmpty ? username : "Anonymous";
      return _cachedUsername!;
    } catch (_) {
      return "Anonymous";
    }
  }

  Future<bool> _isCurrentUserAdmin() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    try {
      final snap = await _db.collection("users").doc(user.uid).get();
      if (!snap.exists) return false;
      final data = snap.data() as Map<String, dynamic>;
      return (data["isAdmin"] == true);
    } catch (_) {
      return false;
    }
  }

  Future<void> _createPostDialog() async {
    final controller = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            "Create Post",
            style: TextStyle(fontWeight: FontWeight.w900, color: gmGreen),
          ),
          content: TextField(
            controller: controller,
            maxLines: 5,
            decoration: _gmInputDecoration(
              "Share an update, ask a question, or motivate others...",
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel", style: TextStyle(color: gmGreen)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: gmGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () async {
                final text = controller.text.trim();
                if (text.isEmpty) return;

                final user = _auth.currentUser;
                if (user == null) return;

                final uid = user.uid;

                // ✅ Use Firestore username instead of email/displayName
                final username = await _getUsername();

                try {
                  final docRef = _db.collection("forum_posts").doc();

                  await docRef.set({
                    "post_id": docRef.id,
                    "content": text,
                    "post_date": FieldValue.serverTimestamp(),
                    "user_id": uid,

                    // ✅ show username in UI
                    "user_name": username,

                    "liked_by": <String>[],
                    "reactions": 0,
                    "status": "active",
                  });

                  if (mounted) Navigator.pop(ctx);
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Failed to post: $e")),
                  );
                }
              },
              child: const Text("Post", style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        );
      },
    );
  }

  // =========================
  // ✅ REPORT (POST + COMMENT)
  // =========================
  Future<void> _reportDialog({
    required String targetType, // "post" | "comment"
    required String postDocId,
    String? commentDocId,
    required String targetOwnerId,
    required String targetOwnerName,
    required String targetPreview,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please login first.")),
      );
      return;
    }

    String selectedReason = "Spam";
    final reasons = ["Spam", "Inappropriate", "Offensive"];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            "Report",
            style: TextStyle(fontWeight: FontWeight.w900, color: gmGreen),
          ),
          content: StatefulBuilder(
            builder: (context, setState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Select a reason:"),
                  const SizedBox(height: 10),
                  for (final r in reasons)
                    RadioListTile<String>(
                      value: r,
                      groupValue: selectedReason,
                      onChanged: (v) => setState(() => selectedReason = v ?? "Spam"),
                      title: Text(r),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      activeColor: gmGreen,
                    ),
                  const SizedBox(height: 6),
                  Text(
                    "Preview: ${targetPreview.length > 120 ? "${targetPreview.substring(0, 120)}..." : targetPreview}",
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                  ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("Cancel", style: TextStyle(color: gmGreen)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: gmGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text("Submit", style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await _db.collection("reports").add({
        "report_type": targetType, // post/comment
        "reason": selectedReason,
        "post_doc_id": postDocId,
        "comment_doc_id": commentDocId ?? "",
        "target_owner_id": targetOwnerId,
        "target_owner_name": targetOwnerName,
        "target_preview": targetPreview,
        "reported_by": user.uid,
        "reported_by_email": user.email ?? "",
        "reported_at": FieldValue.serverTimestamp(),
        "status": "open", // open/closed
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Report submitted ✅")),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to report: $e")),
      );
    }
  }

  Future<void> _toggleLike({
    required String postDocId,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please login first.")),
      );
      return;
    }

    final uid = user.uid;
    final postRef = _db.collection("forum_posts").doc(postDocId);

    try {
      await _db.runTransaction((txn) async {
        final snap = await txn.get(postRef);
        if (!snap.exists) return;

        final data = snap.data() as Map<String, dynamic>;
        final status = (data["status"] ?? "active").toString();
        if (status != "active") return;

        final List<dynamic> lb = (data["liked_by"] is List) ? (data["liked_by"] as List) : [];
        final cleaned = lb.where((x) => x is String && x.trim().isNotEmpty).toList();

        if (cleaned.contains(uid)) {
          cleaned.remove(uid);
        } else {
          cleaned.add(uid);
        }

        txn.update(postRef, {
          "liked_by": cleaned,
          "reactions": cleaned.length,
        });
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Like failed: $e")),
      );
    }
  }

  Future<void> _deletePostSoft({
    required String postDocId,
    required Map<String, dynamic> postData,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final uid = user.uid;
    final ownerId = (postData["user_id"] ?? "").toString();
    final isOwner = ownerId == uid;
    final isAdmin = await _isCurrentUserAdmin();

    if (!isOwner && !isAdmin) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("You can only delete your own post.")),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            "Delete Post",
            style: TextStyle(fontWeight: FontWeight.w900, color: gmGreen),
          ),
          content: const Text("Are you sure you want to delete this post?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("Cancel", style: TextStyle(color: gmGreen)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: gmGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text("Delete", style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await _db.collection("forum_posts").doc(postDocId).update({
        "status": "deleted",
        "content": "[Deleted]",
        "deleted_at": FieldValue.serverTimestamp(),
        "deleted_by": uid,
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to delete post: $e")),
      );
    }
  }

  String _formatTimestamp(dynamic ts) {
    if (ts == null) return "Just now";
    if (ts is Timestamp) {
      final dt = ts.toDate();
      final now = DateTime.now();
      final diff = now.difference(dt);

      if (diff.inSeconds < 30) return "Just now";
      if (diff.inMinutes < 1) return "${diff.inSeconds}s ago";
      if (diff.inHours < 1) return "${diff.inMinutes}m ago";
      if (diff.inDays < 1) return "${diff.inHours}h ago";
      if (diff.inDays < 7) return "${diff.inDays}d ago";
      return "${dt.day}/${dt.month}/${dt.year}";
    }
    return "Just now";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: gmCream,
      appBar: AppBar(
        backgroundColor: gmCream,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: gmGreen),
        title: const Text(
          "Community Forum",
          style: TextStyle(color: gmGreen, fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            onPressed: _createPostDialog,
            icon: const Icon(Icons.add_comment, color: gmGreen),
            tooltip: "Create Post",
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: gmGreen,
        foregroundColor: Colors.white,
        onPressed: _createPostDialog,
        icon: const Icon(Icons.edit),
        label: const Text("Post", style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _db.collection("forum_posts").orderBy("post_date", descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return const Center(child: Text("No posts yet. Be the first!"));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final d = docs[index];
              final data = d.data() as Map<String, dynamic>;

              final status = (data["status"] ?? "active").toString();
              if (status == "hidden") return const SizedBox.shrink();

              final content = (data["content"] ?? "").toString();
              final userName = (data["user_name"] ?? "Anonymous").toString();
              final ts = data["post_date"];
              final likedBy = (data["liked_by"] is List) ? (data["liked_by"] as List) : <dynamic>[];
              final reactions = (data["reactions"] is int) ? data["reactions"] as int : likedBy.length;

              final currentUid = _auth.currentUser?.uid ?? "";
              final isLiked = currentUid.isNotEmpty && likedBy.contains(currentUid);

              return _ForumPostCard(
                userName: userName,
                content: content,
                timeLabel: _formatTimestamp(ts),
                reactions: reactions,
                isLiked: isLiked,
                onLike: status == "active" ? () => _toggleLike(postDocId: d.id) : () {},
                onOpen: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PostDetailScreen(
                        postDocId: d.id,
                        postData: data,
                      ),
                    ),
                  );
                },
                postDocId: d.id,
                status: status,
                onDelete: () => _deletePostSoft(postDocId: d.id, postData: data),
                onReport: () => _reportDialog(
                  targetType: "post",
                  postDocId: d.id,
                  commentDocId: null,
                  targetOwnerId: (data["user_id"] ?? "").toString(),
                  targetOwnerName: userName,
                  targetPreview: content,
                ),
                auth: _auth,
                isAdminFuture: _isCurrentUserAdmin,
                postOwnerId: (data["user_id"] ?? "").toString(),
              );
            },
          );
        },
      ),
    );
  }
}

class _ForumPostCard extends StatelessWidget {
  final String userName;
  final String content;
  final String timeLabel;
  final int reactions;
  final bool isLiked;
  final VoidCallback onLike;
  final VoidCallback onOpen;
  final String postDocId;
  final String status;

  final VoidCallback onDelete;
  final VoidCallback onReport;

  final FirebaseAuth auth;
  final Future<bool> Function() isAdminFuture;
  final String postOwnerId;

  const _ForumPostCard({
    required this.userName,
    required this.content,
    required this.timeLabel,
    required this.reactions,
    required this.isLiked,
    required this.onLike,
    required this.onOpen,
    required this.postDocId,
    required this.status,
    required this.onDelete,
    required this.onReport,
    required this.auth,
    required this.isAdminFuture,
    required this.postOwnerId,
  });

  // ✅ Golden Meal palette for this widget too
  static const Color gmGreen = Color(0xFF2E5C31);
  static const Color gmBorder = Color(0xFFFCECC9);
  static const Color gmInput = Color(0xFFFFF9F0);

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r"\s+"));
    if (parts.isEmpty) return "?";
    if (parts.length == 1) return parts[0].isNotEmpty ? parts[0][0].toUpperCase() : "?";
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final currentUid = auth.currentUser?.uid ?? "";
    final isOwner = currentUid.isNotEmpty && currentUid == postOwnerId;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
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
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: gmInput,
                    child: Text(
                      _initials(userName),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: gmGreen),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          timeLabel,
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                  FutureBuilder<bool>(
                    future: isAdminFuture(),
                    builder: (context, snap) {
                      final isAdmin = snap.data == true;
                      final canDelete = (isOwner || isAdmin) && status != "deleted";
                      final canReport = status == "active" && currentUid.isNotEmpty && !isOwner;

                      return PopupMenuButton<String>(
                        icon: const Icon(Icons.more_horiz),
                        onSelected: (value) {
                          if (value == "delete") onDelete();
                          if (value == "report") onReport();
                        },
                        itemBuilder: (ctx) => [
                          if (canReport)
                            const PopupMenuItem(
                              value: "report",
                              child: Text("Report"),
                            ),
                          if (canDelete)
                            const PopupMenuItem(
                              value: "delete",
                              child: Text("Delete"),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                status == "deleted" ? "[Deleted]" : content,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.35,
                  color: status == "deleted" ? Colors.grey : Colors.black87,
                  fontStyle: status == "deleted" ? FontStyle.italic : null,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  IconButton(
                    onPressed: status == "active" ? onLike : null,
                    icon: Icon(isLiked ? Icons.favorite : Icons.favorite_border),
                    color: isLiked ? Colors.red : gmGreen,
                    tooltip: "Like",
                  ),
                  Text(
                    "$reactions",
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(width: 16),
                  TextButton.icon(
                    onPressed: onOpen,
                    icon: const Icon(Icons.chat_bubble_outline, color: gmGreen),
                    label: const Text(
                      "Comments",
                      style: TextStyle(color: gmGreen, fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// PostDetailScreen (same UI, username stored in comments)
// ============================================================================

class PostDetailScreen extends StatefulWidget {
  final String postDocId;
  final Map<String, dynamic> postData;

  const PostDetailScreen({
    super.key,
    required this.postDocId,
    required this.postData,
  });

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final TextEditingController _commentController = TextEditingController();

  // ✅ Golden Meal palette
  static const Color gmCream = Color(0xFFFDF8EC);
  static const Color gmGreen = Color(0xFF2E5C31);
  static const Color gmGold = Color(0xFFD4A373);
  static const Color gmBorder = Color(0xFFFCECC9);
  static const Color gmInput = Color(0xFFFFF9F0);

  String? _cachedUsername;

  Future<String> _getUsername() async {
    if (_cachedUsername != null && _cachedUsername!.trim().isNotEmpty) return _cachedUsername!;
    final user = _auth.currentUser;
    if (user == null) return "Anonymous";

    try {
      final snap = await _db.collection("users").doc(user.uid).get();
      if (!snap.exists) return "Anonymous";
      final data = snap.data() as Map<String, dynamic>;
      final username = (data["username"] ?? "").toString().trim();
      _cachedUsername = username.isNotEmpty ? username : "Anonymous";
      return _cachedUsername!;
    } catch (_) {
      return "Anonymous";
    }
  }

  InputDecoration _gmInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: gmInput,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: gmBorder, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: gmBorder, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: gmGold, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }

  Future<bool> _isCurrentUserAdmin() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    try {
      final snap = await _db.collection("users").doc(user.uid).get();
      if (!snap.exists) return false;
      final data = snap.data() as Map<String, dynamic>;
      return (data["isAdmin"] == true);
    } catch (_) {
      return false;
    }
  }

  Future<void> _toggleCommentLike({required String commentDocId}) async {
    final user = _auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please login first.")),
      );
      return;
    }

    final uid = user.uid;
    final ref = _db
        .collection("forum_posts")
        .doc(widget.postDocId)
        .collection("comments")
        .doc(commentDocId);

    try {
      await _db.runTransaction((txn) async {
        final snap = await txn.get(ref);
        if (!snap.exists) return;

        final data = snap.data() as Map<String, dynamic>;
        final status = (data["status"] ?? "active").toString();
        if (status != "active") return;

        final List<dynamic> lb = (data["liked_by"] is List) ? (data["liked_by"] as List) : [];
        final cleaned = lb.where((x) => x is String && x.trim().isNotEmpty).toList();

        if (cleaned.contains(uid)) {
          cleaned.remove(uid);
        } else {
          cleaned.add(uid);
        }

        txn.update(ref, {"liked_by": cleaned, "reactions": cleaned.length});
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to like comment: $e")),
      );
    }
  }

  Future<void> _addComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final user = _auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please login first.")),
      );
      return;
    }

    final uid = user.uid;

    // ✅ username from Firestore
    final username = await _getUsername();

    try {
      await _db
          .collection("forum_posts")
          .doc(widget.postDocId)
          .collection("comments")
          .add({
        "content": text,
        "user_id": uid,
        "user_name": username,
        "comment_date": FieldValue.serverTimestamp(),
        "status": "active",
        "liked_by": <String>[],
        "reactions": 0,
      });

      _commentController.clear();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to comment: $e")),
      );
    }
  }

  Future<void> _deleteCommentSoft({
    required String commentDocId,
    required Map<String, dynamic> commentData,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final uid = user.uid;
    final ownerId = (commentData["user_id"] ?? "").toString();
    final isOwner = ownerId == uid;
    final isAdmin = await _isCurrentUserAdmin();

    if (!isOwner && !isAdmin) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("You can only delete your own comment.")),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            "Delete Comment",
            style: TextStyle(fontWeight: FontWeight.w900, color: gmGreen),
          ),
          content: const Text("Are you sure you want to delete this comment?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("Cancel", style: TextStyle(color: gmGreen)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: gmGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text("Delete", style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await _db
          .collection("forum_posts")
          .doc(widget.postDocId)
          .collection("comments")
          .doc(commentDocId)
          .update({
        "status": "deleted",
        "content": "[Deleted]",
        "deleted_at": FieldValue.serverTimestamp(),
        "deleted_by": uid,
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to delete comment: $e")),
      );
    }
  }

  String _formatTimestamp(dynamic ts) {
    if (ts == null) return "Just now";
    if (ts is Timestamp) {
      final dt = ts.toDate();
      final now = DateTime.now();
      final diff = now.difference(dt);

      if (diff.inSeconds < 30) return "Just now";
      if (diff.inMinutes < 1) return "${diff.inSeconds}s ago";
      if (diff.inHours < 1) return "${diff.inMinutes}m ago";
      if (diff.inDays < 1) return "${diff.inHours}h ago";
      if (diff.inDays < 7) return "${diff.inDays}d ago";
      return "${dt.day}/${dt.month}/${dt.year}";
    }
    return "Just now";
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.postData;
    final userName = (post["user_name"] ?? "Anonymous").toString();
    final content = (post["content"] ?? "").toString();
    final ts = post["post_date"];
    final status = (post["status"] ?? "active").toString();

    return Scaffold(
      backgroundColor: gmCream,
      appBar: AppBar(
        backgroundColor: gmCream,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: gmGreen),
        title: const Text(
          "Post",
          style: TextStyle(color: gmGreen, fontWeight: FontWeight.w900),
        ),
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 10),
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
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    userName,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTimestamp(ts),
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    status == "deleted" ? "[Deleted]" : content,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.35,
                      color: status == "deleted" ? Colors.grey : Colors.black87,
                      fontStyle: status == "deleted" ? FontStyle.italic : null,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Comments",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: gmGreen),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _db
                  .collection("forum_posts")
                  .doc(widget.postDocId)
                  .collection("comments")
                  .orderBy("comment_date", descending: false)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                final docs = snapshot.data!.docs;
                if (docs.isEmpty) {
                  return const Center(child: Text("No comments yet. Start the conversation!"));
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final d = docs[index];
                    final data = d.data() as Map<String, dynamic>;

                    final cUser = (data["user_name"] ?? "Anonymous").toString();
                    final cText = (data["content"] ?? "").toString();
                    final cTs = data["comment_date"];
                    final cStatus = (data["status"] ?? "active").toString();
                    final ownerId = (data["user_id"] ?? "").toString();
                    final currentUid = _auth.currentUser?.uid ?? "";
                    final isOwner = currentUid.isNotEmpty && currentUid == ownerId;

                    final likedBy = (data["liked_by"] is List) ? (data["liked_by"] as List) : <dynamic>[];
                    final reactions = (data["reactions"] is int) ? data["reactions"] as int : likedBy.length;
                    final isLiked = currentUid.isNotEmpty && likedBy.contains(currentUid);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: gmBorder),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    cUser,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                                Text(
                                  _formatTimestamp(cTs),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7),
                                  ),
                                ),
                                FutureBuilder<bool>(
                                  future: _isCurrentUserAdmin(),
                                  builder: (context, snap) {
                                    final isAdmin = snap.data == true;
                                    final canDelete = (isOwner || isAdmin) && cStatus != "deleted";

                                    return PopupMenuButton<String>(
                                      icon: const Icon(Icons.more_horiz),
                                      onSelected: (value) {
                                        if (value == "delete") {
                                          _deleteCommentSoft(commentDocId: d.id, commentData: data);
                                        }
                                      },
                                      itemBuilder: (ctx) => [
                                        if (canDelete)
                                          const PopupMenuItem(
                                            value: "delete",
                                            child: Text("Delete"),
                                          ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              cStatus == "deleted" ? "[Deleted]" : cText,
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.3,
                                color: cStatus == "deleted" ? Colors.grey : Colors.black87,
                                fontStyle: cStatus == "deleted" ? FontStyle.italic : null,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                IconButton(
                                  onPressed: cStatus == "active"
                                      ? () => _toggleCommentLike(commentDocId: d.id)
                                      : null,
                                  icon: Icon(isLiked ? Icons.favorite : Icons.favorite_border),
                                  color: isLiked ? Colors.red : gmGreen,
                                  tooltip: "Like comment",
                                ),
                                Text(
                                  "$reactions",
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _addComment(),
                      decoration: _gmInputDecoration("Write a comment..."),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 50,
                    width: 54,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: gmGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: status == "deleted" ? null : _addComment,
                      child: const Icon(Icons.send),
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
