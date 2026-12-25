import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'add_patient_screen.dart';
import 'patient_list_screen.dart';
import 'appointment_screen.dart';
import 'patient_detail_screen.dart';
import 'login_screen.dart';
import 'payment_history_screen.dart';
import 'notification_screen.dart';
import 'profile_screen.dart';
import 'treatment_stats_screen.dart';
import 'prescription_screen.dart';
import 'calendar_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _doctorName = 'Doctor';
  int _totalPatients = 0;
  int _totalAppointments = 0;
  int _totalPrescriptions = 0;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _fetchDoctorData();
  }

  Future<void> _fetchDoctorData() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final doc = await FirebaseFirestore.instance
        .collection('doctors')
        .doc(uid)
        .get();
    if (doc.exists) {
      setState(() => _doctorName = doc.data()!['name'] ?? 'Doctor');
    }
    final patients = await FirebaseFirestore.instance
        .collection('patients')
        .where('doctorId', isEqualTo: uid)
        .get();
    final appointments = await FirebaseFirestore.instance
        .collection('appointments')
        .where('doctorId', isEqualTo: uid)
        .get();
    final prescriptions = await FirebaseFirestore.instance
        .collection('prescriptions')
        .where('doctorId', isEqualTo: uid)
        .get();
    setState(() {
      _totalPatients = patients.docs.length;
      _totalAppointments = appointments.docs.length;
      _totalPrescriptions = prescriptions.docs.length;
    });
  }

  // ── TODAY'S STATS METHODS ──

  Future<int> _getTodaysPatients() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final patients = await FirebaseFirestore.instance
        .collection('patients')
        .where('doctorId', isEqualTo: uid)
        .get();

    // Manual date filtering on client side
    int count = 0;
    for (var doc in patients.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['createdAt'] != null) {
        final createdAt = (data['createdAt'] as Timestamp).toDate();
        final createdDay = DateTime(createdAt.year, createdAt.month, createdAt.day);
        if (createdDay == today) {
          count++;
        }
      }
    }
    return count;
  }

  Future<int> _getTodaysAppointments() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final appointments = await FirebaseFirestore.instance
        .collection('appointments')
        .where('doctorId', isEqualTo: uid)
        .where('status', isEqualTo: 'scheduled')
        .get();

    // Manual date filtering on client side
    int count = 0;
    for (var doc in appointments.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final appointmentDate = (data['appointmentDate'] as Timestamp).toDate();
      final appointmentDay = DateTime(appointmentDate.year, appointmentDate.month, appointmentDate.day);
      if (appointmentDay == today) {
        count++;
      }
    }
    return count;
  }

  Future<int> _getTodaysPrescriptions() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final prescriptions = await FirebaseFirestore.instance
        .collection('prescriptions')
        .where('doctorId', isEqualTo: uid)
        .get();

    // Manual date filtering on client side
    int count = 0;
    for (var doc in prescriptions.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['createdAt'] != null) {
        final createdAt = (data['createdAt'] as Timestamp).toDate();
        final createdDay = DateTime(createdAt.year, createdAt.month, createdAt.day);
        if (createdDay == today) {
          count++;
        }
      }
    }
    return count;
  }

  Future<int> _getTodaysMissedAppointments() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final appointments = await FirebaseFirestore.instance
        .collection('appointments')
        .where('doctorId', isEqualTo: uid)
        .get();

    int missedCount = 0;
    for (var doc in appointments.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final status = data['status'] ?? 'scheduled';
      if (status == 'missed') {
        final appointmentDate = (data['appointmentDate'] as Timestamp).toDate();
        final appointmentDay = DateTime(appointmentDate.year, appointmentDate.month, appointmentDate.day);
        if (appointmentDay == today) {
          missedCount++;
        }
      }
    }
    return missedCount;
  }

  Future<double> _getTodaysPayments() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final payments = await FirebaseFirestore.instance
        .collection('payments')
        .where('doctorId', isEqualTo: uid)
        .get();

    double total = 0;
    for (var doc in payments.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['createdAt'] != null) {
        final createdAt = (data['createdAt'] as Timestamp).toDate();
        final createdDay = DateTime(createdAt.year, createdAt.month, createdAt.day);
        if (createdDay == today) {
          total += (data['amount'] ?? 0).toDouble();
        }
      }
    }
    return total;
  }

  // ── OLD ALL-TIME METHODS (kept for reference/future use) ──

  Future<int> _getMissedAppointmentsCount() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final now = DateTime.now();
    final appointments = await FirebaseFirestore.instance
        .collection('appointments')
        .where('doctorId', isEqualTo: uid)
        .get();
    int missedCount = 0;
    for (var doc in appointments.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final status = data['status'] ?? 'scheduled';
      final appointmentDate = (data['appointmentDate'] as Timestamp).toDate();
      if (status == 'missed') {
        missedCount++;
      } else if (status == 'scheduled' && appointmentDate.isBefore(now)) {
        missedCount++;
      }
    }
    return missedCount;
  }

  Future<double> _getTotalPayments() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final payments = await FirebaseFirestore.instance
        .collection('payments')
        .where('doctorId', isEqualTo: uid)
        .get();
    double total = 0;
    for (var doc in payments.docs) {
      final data = doc.data() as Map<String, dynamic>;
      total += (data['amount'] ?? 0).toDouble();
    }
    return total;
  }

  Future<void> _rescheduleAppointment(
      Map<String, dynamic> appointment, String docId) async {
    DateTime currentDateTime =
    (appointment['appointmentDate'] as Timestamp).toDate();
    String currentReason = appointment['reason'] ?? '';
    TextEditingController reasonController =
    TextEditingController(text: currentReason);
    DateTime selectedDate = currentDateTime;
    TimeOfDay selectedTime = TimeOfDay.fromDateTime(currentDateTime);

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Reschedule Appointment'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.calendar_today),
                      title: Text(
                          'Date: ${DateFormat('dd MMM yyyy').format(selectedDate)}'),
                      onTap: () async {
                        DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime.now(),
                          lastDate:
                          DateTime.now().add(const Duration(days: 365)),
                        );
                        if (picked != null) {
                          setDialogState(() => selectedDate = picked);
                        }
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.access_time),
                      title: Text('Time: ${selectedTime.format(context)}'),
                      onTap: () async {
                        TimeOfDay? picked = await showTimePicker(
                          context: context,
                          initialTime: selectedTime,
                        );
                        if (picked != null) {
                          setDialogState(() => selectedTime = picked);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: reasonController,
                      decoration: const InputDecoration(
                        labelText: 'Reason for visit',
                        hintText: 'e.g., Root canal, Follow-up, Cleaning',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final newDateTime = DateTime(
                      selectedDate.year,
                      selectedDate.month,
                      selectedDate.day,
                      selectedTime.hour,
                      selectedTime.minute,
                    );
                    await FirebaseFirestore.instance
                        .collection('appointments')
                        .doc(docId)
                        .update({
                      'appointmentDate': Timestamp.fromDate(newDateTime),
                      'reason': reasonController.text.trim(),
                    });
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Appointment rescheduled!')),
                      );
                      setState(() {});
                    }
                  },
                  child: const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().toLocal().hour;
    if (hour < 12) return 'Good Morning,';
    if (hour < 17) return 'Good Afternoon,';
    return 'Good Evening,';
  }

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
        final normalized = _normalizeTreatmentName(raw);
        stats[normalized] = (stats[normalized] ?? 0) + 1;
      }
    }
    return stats;
  }

  void _goToPatients() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PatientListScreen()),
    ).then((_) => _fetchDoctorData());
  }

  void _goToAppointments({bool todayOnly = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AppointmentScreen(showTodayOnly: todayOnly),
      ),
    ).then((_) => _fetchDoctorData());
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final isWeb = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints:
            BoxConstraints(maxWidth: isWeb ? 700 : double.infinity),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header ──────────────────────────────────────────────
                Container(
                  padding: EdgeInsets.only(
                    top: isWeb ? 40 : 60,
                    left: 20,
                    right: 20,
                    bottom: 24,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade700,
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(30),
                      bottomRight: Radius.circular(30),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _getGreeting(),
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 16),
                                ),
                                Text(
                                  'Dr. $_doctorName',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.notifications,
                                    color: Colors.white),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) =>
                                        const NotificationScreen()),
                                  );
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.logout,
                                    color: Colors.white),
                                onPressed: () async {
                                  await FirebaseAuth.instance.signOut();
                                  if (mounted) {
                                    Navigator.pushAndRemoveUntil(
                                      context,
                                      MaterialPageRoute(
                                          builder: (context) =>
                                          const LoginScreen()),
                                          (route) => false,
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      // ── TODAY'S STATS (Updated) ──
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              FutureBuilder<int>(
                                future: _getTodaysPatients(),
                                builder: (context, snapshot) {
                                  final count = snapshot.data ?? 0;
                                  return _buildStat('Patients',
                                      count.toString(), Colors.white);
                                },
                              ),
                              _buildDivider(),
                              FutureBuilder<int>(
                                future: _getTodaysAppointments(),
                                builder: (context, snapshot) {
                                  final count = snapshot.data ?? 0;
                                  return _buildStat('Appointments',
                                      count.toString(), Colors.white);
                                },
                              ),
                              _buildDivider(),
                              FutureBuilder<int>(
                                future: _getTodaysPrescriptions(),
                                builder: (context, snapshot) {
                                  final count = snapshot.data ?? 0;
                                  return _buildStat('Prescriptions',
                                      count.toString(), Colors.white);
                                },
                              ),
                              _buildDivider(),
                              FutureBuilder<int>(
                                future: _getTodaysMissedAppointments(),
                                builder: (context, snapshot) {
                                  final missedCount = snapshot.data ?? 0;
                                  return _buildStat('Missed',
                                      missedCount.toString(),
                                      Colors.red.shade300);
                                },
                              ),
                              _buildDivider(),
                              FutureBuilder<double>(
                                future: _getTodaysPayments(),
                                builder: (context, snapshot) {
                                  final total = snapshot.data ?? 0;
                                  return _buildStat(
                                      'Payments',
                                      '₹${total.toStringAsFixed(0)}',
                                      Colors.greenAccent.shade100);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ── Quick Actions ────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Quick Actions',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildQuickAction(
                              icon: Icons.person_add,
                              label: 'Add Patient',
                              color: Colors.blue,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                    const AddPatientScreen(),
                                  ),
                                ).then((_) => _fetchDoctorData());
                              },
                            ),
                            const SizedBox(width: 10),
                            _buildQuickAction(
                              icon: Icons.calendar_today,
                              label: 'Appointment',
                              color: Colors.green,
                              onTap: () => _goToAppointments(todayOnly: true),
                            ),
                            const SizedBox(width: 10),
                            _buildQuickAction(
                              icon: Icons.medical_services,
                              label: 'Prescribe',
                              color: Colors.orange,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                    const PrescriptionScreen(),
                                  ),
                                ).then((_) => _fetchDoctorData());
                              },
                            ),
                            const SizedBox(width: 10),
                            _buildQuickAction(
                              icon: Icons.history,
                              label: 'History',
                              color: Colors.purple,
                              onTap: _goToPatients,
                            ),
                            const SizedBox(width: 10),
                            _buildQuickAction(
                              icon: Icons.payment,
                              label: 'Payments',
                              color: Colors.teal,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                    const PaymentHistoryScreen(),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ── Upcoming Appointments ────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Upcoming Appointments',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          TextButton(
                            onPressed: _goToAppointments,
                            child: Text('See All',
                                style:
                                TextStyle(color: Colors.blue.shade700)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('appointments')
                            .where('doctorId', isEqualTo: uid)
                            .where('status', isEqualTo: 'scheduled')
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }

                          final now = DateTime.now();
                          final upcoming =
                          (snapshot.data?.docs ?? []).where((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            final date =
                            (data['appointmentDate'] as Timestamp).toDate();
                            return date.isAfter(now);
                          }).toList();
                          upcoming.sort((a, b) {
                            final dateA =
                            ((a.data() as Map<String, dynamic>)[
                            'appointmentDate'] as Timestamp)
                                .toDate();
                            final dateB =
                            ((b.data() as Map<String, dynamic>)[
                            'appointmentDate'] as Timestamp)
                                .toDate();
                            return dateA.compareTo(dateB);
                          });

                          if (upcoming.isEmpty) {
                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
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
                                children: [
                                  Icon(Icons.calendar_today,
                                      size: 48, color: Colors.blue.shade200),
                                  const SizedBox(height: 12),
                                  Text(
                                    'No upcoming appointments',
                                    style: TextStyle(
                                        color: Colors.grey.shade500,
                                        fontSize: 16),
                                  ),
                                  const SizedBox(height: 8),
                                  ElevatedButton(
                                    onPressed: _goToAppointments,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blue.shade700,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: const Text('Add Appointment',
                                        style: TextStyle(color: Colors.white)),
                                  ),
                                ],
                              ),
                            );
                          }

                          final display = upcoming.length > 3
                              ? upcoming.sublist(0, 3)
                              : upcoming;

                          return ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: display.length,
                            itemBuilder: (context, index) {
                              final doc = display[index];
                              final data = doc.data() as Map<String, dynamic>;
                              final appointmentDate =
                              (data['appointmentDate'] as Timestamp)
                                  .toDate();
                              final dateStr =
                              DateFormat('dd MMM').format(appointmentDate);
                              final timeStr =
                              DateFormat('hh:mm a').format(appointmentDate);

                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: Colors.blue.shade100,
                                    child: Icon(Icons.person,
                                        color: Colors.blue.shade700),
                                  ),
                                  title: Text(
                                    data['patientName'] ?? '',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text('$dateStr, $timeStr'),
                                  trailing: const Icon(Icons.edit,
                                      color: Colors.orange),
                                  onTap: () =>
                                      _rescheduleAppointment(data, doc.id),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ── Treatment Stats ──────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Overall Treatments',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                  const TreatmentStatsScreen(),
                                ),
                              );
                            },
                            child: Text('See All',
                                style:
                                TextStyle(color: Colors.blue.shade700)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      FutureBuilder<Map<String, int>>(
                        future: _getTreatmentStats(uid),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }
                          final stats = snapshot.data!;
                          if (stats.isEmpty) {
                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                'No treatments yet',
                                textAlign: TextAlign.center,
                                style:
                                TextStyle(color: Colors.grey.shade500),
                              ),
                            );
                          }
                          final sorted = stats.entries.toList()
                            ..sort((a, b) => b.value.compareTo(a.value));
                          final top = sorted.take(4).toList();

                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: isWeb ? 3.2 : 2.8,
                            ),
                            itemCount: top.length,
                            itemBuilder: (context, index) {
                              final entry = top[index];
                              final colors = [
                                Colors.blue,
                                Colors.purple,
                                Colors.orange,
                                Colors.teal,
                                Colors.green,
                                Colors.red,
                              ];
                              final color = colors[index % colors.length];
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: color.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: color.withOpacity(0.3)),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      entry.key,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: color.shade700,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Row(
                                      children: [
                                        Text(
                                          '${entry.value}',
                                          style: TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.bold,
                                            color: color.shade700,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'patient${entry.value != 1 ? 's' : ''}',
                                          style: TextStyle(
                                              fontSize: 11,
                                              color: color.shade400),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ── Recent Patients ──────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Recent Patients',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          TextButton(
                            onPressed: _goToPatients,
                            child: Text('See All',
                                style:
                                TextStyle(color: Colors.blue.shade700)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('patients')
                            .where('doctorId', isEqualTo: uid)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }
                          if (!snapshot.hasData ||
                              snapshot.data!.docs.isEmpty) {
                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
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
                                children: [
                                  Icon(Icons.people,
                                      size: 48,
                                      color: Colors.green.shade200),
                                  const SizedBox(height: 12),
                                  Text(
                                    'No patients yet',
                                    style: TextStyle(
                                        color: Colors.grey.shade500,
                                        fontSize: 16),
                                  ),
                                  const SizedBox(height: 8),
                                  ElevatedButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                          const AddPatientScreen(),
                                        ),
                                      ).then((_) => _fetchDoctorData());
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: const Text('Add Patient',
                                        style: TextStyle(color: Colors.white)),
                                  ),
                                ],
                              ),
                            );
                          }

                          final patients = snapshot.data!.docs;
                          return ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount:
                            patients.length > 3 ? 3 : patients.length,
                            itemBuilder: (context, index) {
                              final doc = patients[index];
                              final data = doc.data() as Map<String, dynamic>;

                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: Colors.green.shade100,
                                    child: Text(
                                      (data['name'] as String)
                                          .substring(0, 1)
                                          .toUpperCase(),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green.shade700,
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    data['name'] ?? '',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(
                                    '${data['age'] ?? ''} • ${data['gender'] ?? ''}',
                                  ),
                                  trailing: Icon(
                                    Icons.arrow_forward_ios,
                                    size: 16,
                                    color: Colors.grey.shade400,
                                  ),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            PatientDetailScreen(
                                              patientId: doc.id,
                                              patientData: data,
                                            ),
                                      ),
                                    ).then((_) => _fetchDoctorData());
                                  },
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
      ),

      // ── Bottom Navigation ────────────────────────────────────────────
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() => _selectedIndex = index);
          if (index == 1) {
            _goToPatients();
          } else if (index == 2) {
            _goToPatients();
          } else if (index == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const CalendarScreen()),
            );
          } else if (index == 4) {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const ProfileScreen()),
            );
          }
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.blue.shade700,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.people), label: 'Patients'),
          BottomNavigationBarItem(
              icon: Icon(Icons.medical_services), label: 'Prescribe'),
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today), label: 'Calendar'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildStat(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
                color: color, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(height: 40, width: 1, color: Colors.white30);
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.15),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 5),
            Text(
              label,
              style:
              const TextStyle(fontSize: 10, fontWeight: FontWeight.w500),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}