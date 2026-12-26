import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../Theme/app_theme.dart';

class MissedHistoryScreen extends StatefulWidget {
  const MissedHistoryScreen({super.key});

  @override
  State<MissedHistoryScreen> createState() => _MissedHistoryScreenState();
}

class _MissedHistoryScreenState extends State<MissedHistoryScreen> {
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.red.shade700,
        title: const Text(
          'Missed Appointments',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('missed_appointments')
            .where('doctorId', isEqualTo: uid)
            .orderBy('missedDate', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.phone_missed, size: 64, color: AppColors.muted),
                  SizedBox(height: 16),
                  Text(
                    'No missed appointments',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      'Missed appointments will appear here',
                      style: TextStyle(color: AppColors.muted),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            );
          }

          final missedAppointments = snapshot.data!.docs;
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: missedAppointments.length,
            itemBuilder: (context, index) {
              final doc = missedAppointments[index];
              final data = doc.data() as Map<String, dynamic>;
              final missedDate = (data['missedDate'] as Timestamp).toDate();
              final originalDate = (data['originalDate'] as Timestamp).toDate();
              final isRescheduled = data['rescheduled'] ?? false;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    // Status Header
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: isRescheduled
                            ? Colors.green.shade50
                            : Colors.red.shade50,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(12),
                          topRight: Radius.circular(12),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isRescheduled
                                ? Icons.check_circle
                                : Icons.missed_video_call,
                            color: isRescheduled ? Colors.green : Colors.red,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isRescheduled ? 'Rescheduled' : 'Missed',
                            style: TextStyle(
                              color:
                              isRescheduled ? Colors.green : Colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const Spacer(),
                          // FIX: date split into 2 lines to avoid overflow
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                DateFormat('dd MMM yyyy').format(missedDate),
                                style: TextStyle(
                                    fontSize: 11, color: AppColors.muted),
                              ),
                              Text(
                                DateFormat('hh:mm a').format(missedDate),
                                style: TextStyle(
                                    fontSize: 11, color: AppColors.muted),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Card Body
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                backgroundColor: AppColors.softPrimary,
                                radius: 22,
                                child: Text(
                                  (data['patientName'] as String)[0]
                                      .toUpperCase(),
                                  style: TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      data['patientName'] ?? 'Unknown',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    // FIX: original date split into 2 lines
                                    Text(
                                      'Original: ${DateFormat('dd MMM yyyy').format(originalDate)}',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.muted),
                                    ),
                                    Text(
                                      DateFormat('hh:mm a')
                                          .format(originalDate),
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.muted),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          // Reason
                          if (data['reason'] != null &&
                              data['reason'].toString().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(
                                'Reason: ${data['reason']}',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.ink),
                              ),
                            ),

                          // Rescheduled to
                          if (isRescheduled && data['rescheduledTo'] != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(Icons.event_available,
                                        size: 16, color: Colors.green),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          // FIX: rescheduled date split into 2 lines
                                          Text(
                                            'Rescheduled to:',
                                            style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.green.shade700,
                                                fontWeight: FontWeight.bold),
                                          ),
                                          Text(
                                            DateFormat('dd MMM yyyy, hh:mm a')
                                                .format(
                                              (data['rescheduledTo']
                                              as Timestamp)
                                                  .toDate(),
                                            ),
                                            style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.green.shade700),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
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
      ),
    );
  }
}