import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'patient_detail_screen.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final tomorrow = DateTime(now.year, now.month, now.day + 1);
      final nextWeek = now.add(const Duration(days: 7));

      // Get all appointments
      final appointments = await FirebaseFirestore.instance
          .collection('appointments')
          .where('doctorId', isEqualTo: uid)
          .where('status', isEqualTo: 'scheduled')
          .get();

      _notifications.clear();

      for (var doc in appointments.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final appointmentDate = (data['appointmentDate'] as Timestamp).toDate();
        final appointmentDay = DateTime(appointmentDate.year, appointmentDate.month, appointmentDate.day);

        if (appointmentDay.isAtSameMomentAs(today)) {
          // Today's appointment
          _notifications.add({
            'id': doc.id,
            'title': 'Appointment Today',
            'message': 'You have an appointment with ${data['patientName']} at ${DateFormat('hh:mm a').format(appointmentDate)}',
            'time': appointmentDate,
            'type': 'appointment',
            'read': false,
            'patientId': data['patientId'] ?? '',
            'patientName': data['patientName'] ?? '',
          });
        } else if (appointmentDay.isAtSameMomentAs(tomorrow)) {
          // Tomorrow's appointment
          _notifications.add({
            'id': doc.id,
            'title': 'Appointment Tomorrow',
            'message': 'You have an appointment with ${data['patientName']} tomorrow at ${DateFormat('hh:mm a').format(appointmentDate)}',
            'time': appointmentDate,
            'type': 'appointment',
            'read': false,
            'patientId': data['patientId'] ?? '',
            'patientName': data['patientName'] ?? '',
          });
        } else if (appointmentDate.isAfter(now) && appointmentDate.isBefore(nextWeek)) {
          // Upcoming this week
          final daysDiff = appointmentDate.difference(now).inDays;
          _notifications.add({
            'id': doc.id,
            'title': 'Upcoming Appointment',
            'message': 'Appointment with ${data['patientName']} on ${DateFormat('dd MMM').format(appointmentDate)} at ${DateFormat('hh:mm a').format(appointmentDate)}',
            'time': appointmentDate,
            'type': 'appointment',
            'read': false,
            'patientId': data['patientId'] ?? '',
            'patientName': data['patientName'] ?? '',
          });
        }
      }

      // Sort by time (newest first)
      _notifications.sort((a, b) => (b['time'] as DateTime).compareTo(a['time'] as DateTime));

    } catch (e) {
      print('Error loading notifications: $e');
    }
    setState(() => _isLoading = false);
  }

  void _onNotificationTap(Map<String, dynamic> notification) {
    if (notification['patientId'].isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PatientDetailScreen(
            patientId: notification['patientId'],
            patientData: {'name': notification['patientName']},
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.blue.shade700,
        title: const Text(
          'Notifications',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: RefreshIndicator(
        onRefresh: _loadNotifications,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _notifications.isEmpty
            ? Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.notifications_none, size: 80, color: Colors.grey.shade300),
              const SizedBox(height: 16),
              Text(
                'No notifications',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                'Appointment reminders will appear here',
                style: TextStyle(color: Colors.grey.shade400),
              ),
            ],
          ),
        )
            : ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: _notifications.length,
          itemBuilder: (context, index) {
            final notification = _notifications[index];
            final appointmentDate = notification['time'] as DateTime;

            return GestureDetector(
              onTap: () => _onNotificationTap(notification),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.calendar_today, color: Colors.blue.shade700, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            notification['title'],
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            notification['message'],
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('dd MMM yyyy, hh:mm a').format(appointmentDate),
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey.shade400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: Colors.grey),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}