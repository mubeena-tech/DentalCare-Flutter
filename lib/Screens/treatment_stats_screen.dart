import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TreatmentStatsScreen extends StatelessWidget {
  const TreatmentStatsScreen({super.key});

  Future<Map<String, int>> _getTreatmentStats(String uid) async {
    // ✅ Read from 'prescriptions' not 'treatments'
    final prescriptions = await FirebaseFirestore.instance
        .collection('prescriptions')
        .where('doctorId', isEqualTo: uid)
        .get();

    final Map<String, int> stats = {};

    for (var doc in prescriptions.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final List<dynamic> treatmentList = data['treatments'] ?? [];
      for (var t in treatmentList) {
        final name = t.toString().trim();
        if (name.isNotEmpty && name != 'Other') {
          stats[name] = (stats[name] ?? 0) + 1;
        }
      }
    }
    return stats;
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.blue.shade700,
        title: const Text('Treatment Statistics',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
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
                  Icon(Icons.bar_chart, size: 64, color: Colors.grey),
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
            Colors.blue, Colors.purple, Colors.orange, Colors.teal,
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
                  gradient: LinearGradient(
                      colors: [Colors.blue.shade700, Colors.blue.shade400]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Treatments Done',
                        style: TextStyle(color: Colors.white, fontSize: 16)),
                    Text('$total',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold)),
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
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '$count patient${count != 1 ? 's' : ''}',
                              style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: percent,
                          backgroundColor: Colors.grey.shade200,
                          color: color,
                          minHeight: 8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${(percent * 100).toStringAsFixed(1)}% of all treatments',
                        style: TextStyle(
                            fontSize: 11, color: Colors.grey.shade500),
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