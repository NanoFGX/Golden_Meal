import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key});

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  // Selected workout
  String? selectedWorkoutDocId;
  String? selectedWorkoutId;
  String? selectedWorkoutName;
  String? selectedIntensity;
  String? selectedSuitability;

  // Timer state (no flicker)
  Timer? _timer;
  final ValueNotifier<int> _seconds = ValueNotifier<int>(0);
  bool _running = false;

  // Golden Meal palette
  static const Color gmCream = Color(0xFFFDF8EC);
  static const Color gmGreen = Color(0xFF2E5C31);
  static const Color gmGold = Color(0xFFD4A373);
  static const Color gmBorder = Color(0xFFFCECC9);
  static const Color gmInput = Color(0xFFFFF9F0);

  String _formatTime(int sec) {
    final m = sec ~/ 60;
    final s = sec % 60;
    return "${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
  }

  void _start() {
    if (_running) return;
    if (selectedWorkoutId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Select a workout first.")),
      );
      return;
    }

    setState(() => _running = true);

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _seconds.value = _seconds.value + 1;
    });
  }

  void _pause() {
    if (!_running) return;
    setState(() => _running = false);
    _timer?.cancel();
  }

  void _resetTimerOnly() {
    _timer?.cancel();
    setState(() => _running = false);
    _seconds.value = 0;
  }

  Future<void> _finishAndSaveSession() async {
    _timer?.cancel();
    setState(() => _running = false);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please login first.")),
      );
      return;
    }

    if (selectedWorkoutId == null || selectedWorkoutName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a workout first.")),
      );
      return;
    }

    final durationToSave = _seconds.value == 0 ? 1 : _seconds.value;


    try {
      await FirebaseFirestore.instance.collection('workout_sessions').add({
        'user_id': user.uid,
        'user_email': user.email ?? '',
        'workout_id': selectedWorkoutId,
        'workout_name': selectedWorkoutName,
        'intensity_level': selectedIntensity ?? '',
        'health_suitability': selectedSuitability ?? '',
        'duration_seconds': _seconds.value,
        'completed_at': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Workout saved ✅"),
          content: Text(
            "Workout: ${selectedWorkoutName ?? "-"}\n"
                "Time: ${_formatTime(_seconds.value)}",
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _resetTimerOnly();
              },
              child: const Text("Done"),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to save session: $e")),
      );
    }
  }

  void _selectWorkoutFromFirestore({
    required String docId,
    required Map<String, dynamic> data,
  }) {
    // If timer is running, pause when switching (prevents weird state)
    _timer?.cancel();
    _running = false;
    _seconds.value = 0;

    setState(() {
      selectedWorkoutDocId = docId;
      selectedWorkoutId = (data['workout_id'] ?? docId).toString();
      selectedWorkoutName = (data['workout_name'] ?? 'Workout').toString();
      selectedIntensity = (data['intensity_level'] ?? '').toString();
      selectedSuitability = (data['health_suitability'] ?? '').toString();
    });
  }

  Future<void> _seedWorkouts() async {
    final col = FirebaseFirestore.instance.collection('workouts');

    final items = [
      {
        'workout_id': 'W001',
        'workout_name': 'Chair Stretch',
        'intensity_level': 'Low',
        'health_suitability': 'Suitable for elderly, low impact',
      },
      {
        'workout_id': 'W002',
        'workout_name': 'Wall Push-ups',
        'intensity_level': 'Low–Moderate',
        'health_suitability': 'Strengthens arms and chest with low joint stress.',
      },
      {
        'workout_id': 'W003',
        'workout_name': 'Seated Leg Extensions',
        'intensity_level': 'Low',
        'health_suitability': 'Strengthens thigh muscles and supports knee stability.',
      },
      {
        'workout_id': 'W004',
        'workout_name': 'Ankle Circles',
        'intensity_level': 'Low',
        'health_suitability': 'Improves ankle flexibility and reduces stiffness.',
      },
    ];

    try {
      for (final w in items) {
        final wid = w['workout_id'] as String;
        final existing = await col.where('workout_id', isEqualTo: wid).limit(1).get();
        if (existing.docs.isEmpty) {
          await col.add(w);
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Workouts seeded to Firestore ✅")),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Seeding failed: $e")),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final finishEnabled =
    (selectedWorkoutId != null && (_running || _seconds.value > 0));


    return Scaffold(
      backgroundColor: gmCream,
      appBar: AppBar(
        backgroundColor: gmCream,
        elevation: 0,
        iconTheme: const IconThemeData(color: gmGreen),
        title: const Text(
          "Workout",
          style: TextStyle(color: gmGreen, fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
        actions: [
          // Optional helper button (remove later if you want)
          IconButton(
            tooltip: "Seed workouts",
            onPressed: _seedWorkouts,
            icon: const Icon(Icons.cloud_upload_rounded, color: gmGreen),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
        children: [
          _selectedWorkoutCard(),
          const SizedBox(height: 16),

          _sectionTitle("Choose a workout"),
          const SizedBox(height: 10),
          _workoutsFromFirestore(),
          const SizedBox(height: 18),

          _sectionTitle("Timer & Controls"),
          const SizedBox(height: 10),
          _controlsCard(finishEnabled: finishEnabled),
          const SizedBox(height: 10),

          Text(
            "Your completed workouts are saved in the database.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: Colors.black.withOpacity(0.50),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w900,
        color: gmGreen,
      ),
    );
  }

  Widget _selectedWorkoutCard() {
    final name = selectedWorkoutName ?? "No workout selected";
    final intensity = (selectedIntensity == null || selectedIntensity!.isEmpty)
        ? "-"
        : selectedIntensity!;
    final suitable = (selectedSuitability == null || selectedSuitability!.isEmpty)
        ? "Select a workout to see suitability notes."
        : selectedSuitability!;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: gmBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: gmGreen.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.fitness_center_rounded, color: gmGreen),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(child: _pill("Intensity: $intensity", Icons.speed_rounded)),
              const SizedBox(width: 10),
              Expanded(child: _pill("Elderly-friendly", Icons.accessibility_new_rounded)),
            ],
          ),

          const SizedBox(height: 10),
          Text(
            suitable,
            style: TextStyle(
              fontSize: 12,
              color: Colors.black.withOpacity(0.70),
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 12),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: gmInput,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: gmBorder),
            ),
            child: Column(
              children: [
                const Text(
                  "Time",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: gmGreen,
                  ),
                ),
                const SizedBox(height: 6),
                ValueListenableBuilder<int>(
                  valueListenable: _seconds,
                  builder: (_, sec, __) => Text(
                    _formatTime(sec),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: gmInput,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: gmBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: gmGreen),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _workoutsFromFirestore() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('workouts').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text("Failed to load workouts.");
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("No workouts found in Firestore."),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _seedWorkouts,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  label: const Text("Seed sample workouts"),
                ),
              ),
            ],
          );
        }

        // stable ordering
        docs.sort((a, b) {
          final ad = (a.data() as Map<String, dynamic>);
          final bd = (b.data() as Map<String, dynamic>);
          return (ad['workout_id'] ?? '').toString().compareTo((bd['workout_id'] ?? '').toString());
        });

        return Column(
          children: docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final workoutName = (data['workout_name'] ?? doc.id).toString();
            final intensity = (data['intensity_level'] ?? '').toString();
            final suitability = (data['health_suitability'] ?? '').toString();

            final isSelected = (selectedWorkoutDocId == doc.id);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                onTap: () => _selectWorkoutFromFirestore(docId: doc.id, data: data),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isSelected ? gmGold.withOpacity(0.25) : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isSelected ? gmGold : gmBorder,
                      width: isSelected ? 1.6 : 1.0,
                    ),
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
                        child: const Icon(Icons.fitness_center_rounded, color: gmGreen),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              workoutName,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              "Intensity: ${intensity.isEmpty ? "-" : intensity}",
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: gmGreen,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              suitability.isEmpty ? "No suitability notes." : suitability,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.black.withOpacity(0.65),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 28,
                        color: isSelected ? gmGreen : Colors.black.withOpacity(0.35),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _controlsCard({required bool finishEnabled}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: gmBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 54,
                  child: ElevatedButton.icon(
                    icon: Icon(
                      _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: Colors.white,
                    ),
                    label: Text(
                      _running ? "Pause" : "Start",
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: gmGold,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: _running ? _pause : _start,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 54,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.restart_alt_rounded, color: gmGreen),
                    label: const Text(
                      "Reset",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: gmGreen,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: gmBorder, width: 2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      backgroundColor: gmInput,
                    ),
                    onPressed: _resetTimerOnly,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.check_circle_rounded, color: Colors.white),
              label: const Text(
                "Finish & Save",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Colors.white, // ✅ always visible
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: gmGreen,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                disabledBackgroundColor: gmGreen.withOpacity(0.45),
                disabledForegroundColor: Colors.white,
              ),
              onPressed: finishEnabled ? _finishAndSaveSession : null,
            ),
          ),
        ],
      ),
    );
  }
}
