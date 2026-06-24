import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'missed_history_screen.dart';
import 'prescription_screen.dart';

class AppointmentScreen extends StatefulWidget {
  const AppointmentScreen({super.key});

  @override
  State<AppointmentScreen> createState() => _AppointmentScreenState();
}

class _AppointmentScreenState extends State<AppointmentScreen> {
  final _patientNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  bool _isLoading = false;
  int _selectedTab = 0;

  final List<String> _tabs = ['Today', 'Upcoming', 'Missed', 'Completed'];

  @override
  void dispose() {
    _patientNameController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      final isSunday = picked.weekday == DateTime.sunday;

      if (isSunday && mounted) {
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(Icons.warning_amber, color: Colors.orange.shade700),
                const SizedBox(width: 8),
                const Text('Clinic Closed on Sunday',
                    style: TextStyle(fontSize: 16)),
              ],
            ),
            content: const Text(
              'The clinic is closed on Sundays.\nPlease select a different day.',
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  Navigator.pop(context);
                  final repicked = await showDatePicker(
                    context: context,
                    initialDate: picked.add(const Duration(days: 1)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (repicked != null && mounted) {
                    setState(() => _selectedDate = repicked);
                  }
                },
                child: const Text('Pick Another Day',
                    style: TextStyle(color: Colors.blue)),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() => _selectedDate = picked);
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange.shade700),
                child: const Text('Continue Anyway',
                    style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      } else {
        setState(() => _selectedDate = picked);
      }
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      final isOutsideClinicHours = picked.hour < 9 || picked.hour >= 22;
      if (isOutsideClinicHours && mounted) {
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(Icons.warning_amber, color: Colors.orange.shade700),
                const SizedBox(width: 8),
                const Text('Outside Clinic Hours',
                    style: TextStyle(fontSize: 16)),
              ],
            ),
            content: const Text(
              'Clinic hours are 9:00 AM to 10:00 PM.\nThe selected time is outside clinic hours.',
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  Navigator.pop(context);
                  final repicked = await showTimePicker(
                    context: context,
                    initialTime: _selectedTime,
                  );
                  if (repicked != null && mounted) {
                    setState(() => _selectedTime = repicked);
                  }
                },
                child: const Text('Reschedule Time',
                    style: TextStyle(color: Colors.blue)),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() => _selectedTime = picked);
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange.shade700),
                child: const Text('Continue Anyway',
                    style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      } else {
        setState(() => _selectedTime = picked);
      }
    }
  }

  Future<void> _saveAppointment() async {
    if (_patientNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter patient name')),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final patientName = _patientNameController.text.trim();

      final existingPatients = await FirebaseFirestore.instance
          .collection('patients')
          .where('doctorId', isEqualTo: uid)
          .where('name', isEqualTo: patientName)
          .get();

      String patientId = '';

      if (existingPatients.docs.isEmpty) {
        final newPatient = await FirebaseFirestore.instance
            .collection('patients')
            .add({
          'name': patientName,
          'age': '',
          'phone': _phoneController.text.trim(),
          'address': '',
          'allergies': '',
          'medicalHistory': '',
          'gender': 'Not specified',
          'patientType': 'New',
          'doctorId': uid,
          'createdAt': Timestamp.now(),
        });
        patientId = newPatient.id;
      } else {
        patientId = existingPatients.docs.first.id;
      }

      final appointmentDateTime = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      await FirebaseFirestore.instance.collection('appointments').add({
        'patientName': patientName,
        'patientId': patientId,
        'notes': _notesController.text.trim(),
        'reason': _notesController.text.trim(),
        'doctorId': uid,
        'appointmentDate': Timestamp.fromDate(appointmentDateTime),
        'createdAt': Timestamp.now(),
        'status': 'scheduled',
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Appointment added & patient saved!'),
            backgroundColor: Colors.green,
          ),
        );
      }

      _patientNameController.clear();
      _phoneController.clear();
      _notesController.clear();
      setState(() {
        _selectedDate = DateTime.now();
        _selectedTime = TimeOfDay.now();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
    setState(() => _isLoading = false);
  }

  Future<void> _markAsCompleted(String docId) async {
    await FirebaseFirestore.instance
        .collection('appointments')
        .doc(docId)
        .update({'status': 'completed', 'completedAt': Timestamp.now()});
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Marked as completed!')),
      );
    }
  }

  Future<void> _markAsMissed(
      String docId, Map<String, dynamic> appointmentData) async {
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;

      await FirebaseFirestore.instance
          .collection('missed_appointments')
          .add({
        'originalAppointmentId': docId,
        'patientId': appointmentData['patientId'] ?? '',
        'patientName': appointmentData['patientName'] ?? '',
        'originalDate': appointmentData['appointmentDate'],
        'missedDate': Timestamp.now(),
        'reason': appointmentData['reason'] ?? '',
        'notes': appointmentData['notes'] ?? '',
        'rescheduled': false,
        'rescheduledTo': null,
        'doctorId': uid,
        'missedAt': Timestamp.now(),
      });

      await FirebaseFirestore.instance
          .collection('appointments')
          .doc(docId)
          .update({'status': 'missed', 'missedAt': Timestamp.now()});

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Appointment marked as missed')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _rescheduleAppointment(
      String docId, Map<String, dynamic> appointmentData) async {
    DateTime rescheduleDate = DateTime.now().add(const Duration(days: 1));
    TimeOfDay rescheduleTime = TimeOfDay.now();
    TextEditingController reasonController =
    TextEditingController(text: appointmentData['reason'] ?? '');

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.event_repeat, color: Colors.orange.shade700),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Reschedule - ${appointmentData['patientName']}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: rescheduleDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) {
                    if (picked.weekday == DateTime.sunday && mounted) {
                      await showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          title: Row(
                            children: [
                              Icon(Icons.warning_amber,
                                  color: Colors.orange.shade700),
                              const SizedBox(width: 8),
                              const Text('Clinic Closed on Sunday',
                                  style: TextStyle(fontSize: 16)),
                            ],
                          ),
                          content: const Text(
                            'The clinic is closed on Sundays.\nPlease select a different day.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('OK',
                                  style: TextStyle(color: Colors.blue)),
                            ),
                          ],
                        ),
                      );
                    } else {
                      setDialogState(() => rescheduleDate = picked);
                    }
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today,
                          color: Colors.blue.shade700, size: 20),
                      const SizedBox(width: 10),
                      Text(DateFormat('dd MMM yyyy').format(rescheduleDate),
                          style: const TextStyle(fontSize: 15)),
                      const Spacer(),
                      Icon(Icons.arrow_drop_down, color: Colors.grey.shade600),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: rescheduleTime,
                  );
                  if (picked != null) {
                    setDialogState(() => rescheduleTime = picked);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.access_time,
                          color: Colors.blue.shade700, size: 20),
                      const SizedBox(width: 10),
                      Text(rescheduleTime.format(context),
                          style: const TextStyle(fontSize: 15)),
                      const Spacer(),
                      Icon(Icons.arrow_drop_down, color: Colors.grey.shade600),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                decoration: const InputDecoration(
                  labelText: 'Reason for visit',
                  hintText: 'e.g., Follow-up, Root canal, Cleaning',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final newDateTime = DateTime(
                  rescheduleDate.year,
                  rescheduleDate.month,
                  rescheduleDate.day,
                  rescheduleTime.hour,
                  rescheduleTime.minute,
                );
                await FirebaseFirestore.instance
                    .collection('appointments')
                    .doc(docId)
                    .update({
                  'appointmentDate': Timestamp.fromDate(newDateTime),
                  'reason': reasonController.text.trim(),
                  'status': 'scheduled',
                  'rescheduledAt': Timestamp.now(),
                });
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Appointment rescheduled!')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange.shade700,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Reschedule',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _goToPrescription(String patientName, String patientId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PrescriptionScreen(
          patientId: patientId,
          patientName: patientName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.blue.shade700,
        title: const Text(
          'Appointments',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => const MissedHistoryScreen()),
              );
            },
            tooltip: 'Missed History',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tab bar
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: List.generate(_tabs.length, (index) {
                  final isSelected = _selectedTab == index;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedTab = index),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.blue.shade700
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _tabs[index],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : Colors.grey.shade600,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),

            const SizedBox(height: 16),

            // Appointment list
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('appointments')
                  .where('doctorId', isEqualTo: uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData) {
                  return const Center(child: Text('No appointments'));
                }

                final allDocs = snapshot.data!.docs;
                List<QueryDocumentSnapshot> filtered = [];

                if (_selectedTab == 0) {
                  filtered = allDocs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final date =
                    (data['appointmentDate'] as Timestamp).toDate();
                    final status = data['status'] ?? 'scheduled';
                    return date.isAfter(
                        todayStart.subtract(const Duration(seconds: 1))) &&
                        date.isBefore(
                            todayEnd.add(const Duration(seconds: 1))) &&
                        status == 'scheduled';
                  }).toList();
                  filtered.sort((a, b) {
                    final da =
                    ((a.data() as Map)['appointmentDate'] as Timestamp)
                        .toDate();
                    final db =
                    ((b.data() as Map)['appointmentDate'] as Timestamp)
                        .toDate();
                    return da.compareTo(db);
                  });
                } else if (_selectedTab == 1) {
                  filtered = allDocs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final date =
                    (data['appointmentDate'] as Timestamp).toDate();
                    final status = data['status'] ?? 'scheduled';
                    return date.isAfter(todayEnd) && status == 'scheduled';
                  }).toList();
                  filtered.sort((a, b) {
                    final da =
                    ((a.data() as Map)['appointmentDate'] as Timestamp)
                        .toDate();
                    final db =
                    ((b.data() as Map)['appointmentDate'] as Timestamp)
                        .toDate();
                    return da.compareTo(db);
                  });
                } else if (_selectedTab == 2) {
                  filtered = allDocs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return (data['status'] ?? '') == 'missed';
                  }).toList();
                  filtered.sort((a, b) {
                    final da =
                    ((a.data() as Map)['missedAt'] as Timestamp?);
                    final db =
                    ((b.data() as Map)['missedAt'] as Timestamp?);
                    if (da == null && db == null) return 0;
                    if (da == null) return 1;
                    if (db == null) return -1;
                    return db.toDate().compareTo(da.toDate());
                  });
                } else {
                  filtered = allDocs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return data['status'] == 'completed';
                  }).toList();
                  filtered.sort((a, b) {
                    final da =
                    ((a.data() as Map)['completedAt'] as Timestamp?);
                    final db =
                    ((b.data() as Map)['completedAt'] as Timestamp?);
                    if (da == null && db == null) return 0;
                    if (da == null) return 1;
                    if (db == null) return -1;
                    return db.toDate().compareTo(da.toDate());
                  });
                }

                if (filtered.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(30),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          _selectedTab == 0
                              ? Icons.calendar_today
                              : _selectedTab == 1
                              ? Icons.event_available
                              : _selectedTab == 2
                              ? Icons.event_busy
                              : Icons.check_circle,
                          size: 48,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No ${_tabs[_selectedTab].toLowerCase()} appointments',
                          style: TextStyle(color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final doc = filtered[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final date =
                    (data['appointmentDate'] as Timestamp).toDate();
                    final dateStr =
                    DateFormat('dd MMM yyyy, hh:mm a').format(date);
                    final status = data['status'] ?? 'scheduled';
                    final isMissed = status == 'missed';
                    final patientId = data['patientId'] ?? doc.id;

                    // COMPLETED tab
                    if (_selectedTab == 3) {
                      return GestureDetector(
                        onTap: () => _goToPrescription(
                            data['patientName'] ?? '', patientId),
                        child: Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: Colors.green.shade100,
                                  child: const Icon(Icons.check_circle,
                                      color: Colors.green),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(data['patientName'] ?? '',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16)),
                                      const SizedBox(height: 4),
                                      Text(dateStr,
                                          style: TextStyle(
                                              color: Colors.grey.shade600,
                                              fontSize: 13)),
                                      if ((data['reason'] ?? '')
                                          .toString()
                                          .isNotEmpty)
                                        Padding(
                                          padding:
                                          const EdgeInsets.only(top: 4),
                                          child: Text(
                                            'Reason: ${data['reason']}',
                                            style: TextStyle(
                                                color: Colors.grey.shade500,
                                                fontSize: 12),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.green.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text('Completed',
                                      style: TextStyle(
                                          color: Colors.green,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }

                    // MISSED
                    if (isMissed) {
                      return GestureDetector(
                        onTap: () => _goToPrescription(
                            data['patientName'] ?? '', patientId),
                        child: Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(12),
                                    topRight: Radius.circular(12),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.missed_video_call,
                                        size: 16, color: Colors.red),
                                    const SizedBox(width: 8),
                                    const Text('Missed',
                                        style: TextStyle(
                                            color: Colors.red, fontSize: 12)),
                                    const Spacer(),
                                    Text(
                                      DateFormat('dd MMM, hh:mm a')
                                          .format(date),
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: Colors.red.shade100,
                                      child: Icon(Icons.person,
                                          color: Colors.red.shade700),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Text(data['patientName'] ?? '',
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16)),
                                          if ((data['reason'] ?? '')
                                              .toString()
                                              .isNotEmpty)
                                            Text(
                                              'Reason: ${data['reason']}',
                                              style: TextStyle(
                                                  color: Colors.grey.shade600,
                                                  fontSize: 12),
                                            ),
                                        ],
                                      ),
                                    ),
                                    ElevatedButton(
                                      onPressed: () =>
                                          _rescheduleAppointment(doc.id, data),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.orange,
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                            BorderRadius.circular(20)),
                                      ),
                                      child: const Text('Reschedule',
                                          style:
                                          TextStyle(color: Colors.white)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    // TODAY & UPCOMING
                    return GestureDetector(
                      onTap: () => _goToPrescription(
                          data['patientName'] ?? '', patientId),
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: Colors.blue.shade100,
                                child: Icon(Icons.person,
                                    color: Colors.blue.shade700),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(data['patientName'] ?? '',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16)),
                                    const SizedBox(height: 4),
                                    Text(dateStr,
                                        style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 13)),
                                    if ((data['reason'] ?? '')
                                        .toString()
                                        .isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          'Reason: ${data['reason']}',
                                          style: TextStyle(
                                              color: Colors.grey.shade500,
                                              fontSize: 12),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.shade50,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'Scheduled',
                                      style: TextStyle(
                                          color: Colors.blue.shade700,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      GestureDetector(
                                        onTap: () =>
                                            _markAsCompleted(doc.id),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.green.shade50,
                                            borderRadius:
                                            BorderRadius.circular(8),
                                            border: Border.all(
                                                color: Colors.green),
                                          ),
                                          child: const Text('✓ Done',
                                              style: TextStyle(
                                                  color: Colors.green,
                                                  fontSize: 11,
                                                  fontWeight:
                                                  FontWeight.bold)),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      GestureDetector(
                                        onTap: () =>
                                            _markAsMissed(doc.id, data),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.red.shade50,
                                            borderRadius:
                                            BorderRadius.circular(8),
                                            border:
                                            Border.all(color: Colors.red),
                                          ),
                                          child: const Text('Missed',
                                              style: TextStyle(
                                                  color: Colors.red,
                                                  fontSize: 11,
                                                  fontWeight:
                                                  FontWeight.bold)),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      GestureDetector(
                                        onTap: () => _rescheduleAppointment(
                                            doc.id, data),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.orange.shade50,
                                            borderRadius:
                                            BorderRadius.circular(8),
                                            border: Border.all(
                                                color: Colors.orange),
                                          ),
                                          child: const Text('↺ Reschedule',
                                              style: TextStyle(
                                                  color: Colors.orange,
                                                  fontSize: 11,
                                                  fontWeight:
                                                  FontWeight.bold)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),

            const SizedBox(height: 24),

            // Add appointment form
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add New Appointment',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade700,
                    ),
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _patientNameController,
                    decoration: InputDecoration(
                      labelText: 'Patient Name *',
                      prefixIcon: const Icon(Icons.person),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Phone Number (optional)',
                      prefixIcon: const Icon(Icons.phone),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => _selectDate(context),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today,
                              color: Colors.blue.shade700),
                          const SizedBox(width: 12),
                          Text(
                            DateFormat('dd MMM yyyy').format(_selectedDate),
                            style: const TextStyle(fontSize: 16),
                          ),
                          const Spacer(),
                          Icon(Icons.arrow_drop_down,
                              color: Colors.grey.shade600),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => _selectTime(context),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.access_time,
                              color: Colors.blue.shade700),
                          const SizedBox(width: 12),
                          Text(
                            _selectedTime.format(context),
                            style: const TextStyle(fontSize: 16),
                          ),
                          const Spacer(),
                          Icon(Icons.arrow_drop_down,
                              color: Colors.grey.shade600),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _notesController,
                    decoration: InputDecoration(
                      labelText: 'Reason / Notes',
                      prefixIcon: const Icon(Icons.notes),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _saveAppointment,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade700,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isLoading
                          ? const CircularProgressIndicator(
                          color: Colors.white)
                          : const Text(
                        'Save Appointment',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}