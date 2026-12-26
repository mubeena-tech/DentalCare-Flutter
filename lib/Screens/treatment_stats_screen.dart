import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../Theme/app_theme.dart';

class TreatmentStatsScreen extends StatelessWidget {
  const TreatmentStatsScreen({super.key});

  // FIX: Same normalization as home_screen — strips "(RCT)", "(Cleaning)" etc.
  String _normalizeTreatmentName(String name) {
    return name.replaceAll(RegExp(r'\s*\(.*?\)'), '').trim();
  }

  Future<Map<String, int>> _getTreatmentStats(String uid) async {
    final prescriptions = await FirebaseFirestore.instance
        .collection('prescriptions')
        .where('doctorId', isEqualTo: uid)
        .get();

    final Map<String, int> stats = {};

    for (var doc in prescriptions.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final List<dynamic> treatmentList = data['treatments'] ?? [];
      for (var t in treatmentList) {
        final raw = t.toString().trim();
        if (raw.isEmpty || raw == 'Other') continue;

        // FIX: normalize before counting so variants merge into one
        final normalized = _normalizeTreatmentName(raw);
        stats[normalized] = (stats[normalized] ?? 0) + 1;
      }
    }
    return stats;
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text(
          'Treatment Statistics',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: FutureBuilder<Map<String, int>>(
        future: _getTreatmentStats(uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bar_chart, size: 64, color: AppColors.muted),
                  SizedBox(height: 16),
                  Text('No treatment data yet'),
                ],
              ),
            );
          }

          final stats = snapshot.data!;
          final sorted = stats.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          final total = stats.values.fold(0, (a, b) => a + b);

          final colors = [
            AppColors.primary, Colors.purple, Colors.orange, AppColors.primary,
            Colors.green, Colors.red, Colors.pink, Colors.indigo,
          ];

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Total card
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    AppColors.primary,
                    AppColors.midPrimary,
                  ]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Treatments Done',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$total',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              // Treatment cards
              ...sorted.asMap().entries.map((entry) {
                final index = entry.key;
                final name = entry.value.key;
                final count = entry.value.value;
                final color = colors[index % colors.length];
                final percent = total > 0 ? count / total : 0.0;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.muted.withOpacity(0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                              softWrap: true,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '$count pt${count != 1 ? 's' : ''}',
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: percent,
                          backgroundColor: AppColors.line,
                          color: color,
                          minHeight: 8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${(percent * 100).toStringAsFixed(1)}% of all treatments',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.background0),
                      ),
                    ],
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}