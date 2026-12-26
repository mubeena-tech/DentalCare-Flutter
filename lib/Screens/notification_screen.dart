import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'patient_detail_screen.dart';
import '../Theme/app_theme.dart';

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

      final appointments = await FirebaseFirestore.instance
          .collection('appointments')
          .where('doctorId', isEqualTo: uid)
          .where('status', isEqualTo: 'scheduled')
          .get();

      _notifications.clear();

      for (var doc in appointments.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final appointmentDate =
        (data['appointmentDate'] as Timestamp).toDate();
        final appointmentDay = DateTime(
            appointmentDate.year, appointmentDate.month, appointmentDate.day);

        if (appointmentDay.isAtSameMomentAs(today)) {
          _notifications.add({
            'id': doc.id,
            'title': 'Appointment Today',
            'message':
            '${data['patientName']} at ${DateFormat('hh:mm a').format(appointmentDate)}',
            'time': appointmentDate,
            'type': 'today',
            'read': false,
            'patientId': data['patientId'] ?? '',
            'patientName': data['patientName'] ?? '',
          });
        } else if (appointmentDay.isAtSameMomentAs(tomorrow)) {
          _notifications.add({
            'id': doc.id,
            'title': 'Appointment Tomorrow',
            'message':
            '${data['patientName']} at ${DateFormat('hh:mm a').format(appointmentDate)}',
            'time': appointmentDate,
            'type': 'tomorrow',
            'read': false,
            'patientId': data['patientId'] ?? '',
            'patientName': data['patientName'] ?? '',
          });
        } else if (appointmentDate.isAfter(now) &&
            appointmentDate.isBefore(nextWeek)) {
          _notifications.add({
            'id': doc.id,
            'title': 'Upcoming Appointment',
            'message':
            '${data['patientName']} on ${DateFormat('dd MMM').format(appointmentDate)} at ${DateFormat('hh:mm a').format(appointmentDate)}',
            'time': appointmentDate,
            'type': 'upcoming',
            'read': false,
            'patientId': data['patientId'] ?? '',
            'patientName': data['patientName'] ?? '',
          });
        }
      }

      _notifications.sort((a, b) =>
          (b['time'] as DateTime).compareTo(a['time'] as DateTime));
    } catch (e) {
      debugPrint('Error loading notifications: $e');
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

  Color _getTypeColor(String type) {
    switch (type) {
      case 'today':
        return Colors.red.shade700;
      case 'tomorrow':
        return Colors.orange.shade700;
      default:
        return AppColors.primary;
    }
  }

  Color _getTypeBgColor(String type) {
    switch (type) {
      case 'today':
        return Colors.red.shade50;
      case 'tomorrow':
        return Colors.orange.shade50;
      default:
        return AppColors.softPrimary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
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
              Icon(Icons.notifications_none,
                  size: 80, color: AppColors.line),
              const SizedBox(height: 16),
              Text(
                'No notifications',
                style: TextStyle(
                    color: AppColors.background0, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  'Appointment reminders will appear here',
                  style: TextStyle(color: AppColors.muted),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        )
            : ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: _notifications.length,
          itemBuilder: (context, index) {
            final notification = _notifications[index];
            final appointmentDate =
            notification['time'] as DateTime;
            final type = notification['type'] as String;

            return GestureDetector(
              onTap: () => _onNotificationTap(notification),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.muted.withOpacity(0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Icon
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _getTypeBgColor(type),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.calendar_today,
                        color: _getTypeColor(type),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),

                    // FIX: Expanded to prevent text overflow
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Title
                          Text(
                            notification['title'],
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: _getTypeColor(type),
                            ),
                          ),
                          const SizedBox(height: 4),

                          // FIX: message wraps properly
                          Text(
                            notification['message'],
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.ink,
                            ),
                            softWrap: true,
                          ),
                          const SizedBox(height: 6),

                          // FIX: date and time on separate lines
                          Text(
                            DateFormat('dd MMM yyyy')
                                .format(appointmentDate),
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                            ),
                          ),
                          Text(
                            DateFormat('hh:mm a')
                                .format(appointmentDate),
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right,
                        color: AppColors.muted),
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