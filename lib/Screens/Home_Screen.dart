import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../Theme/app_theme.dart';
import 'add_patient_screen.dart';
import 'patient_list_screen.dart';
import 'appointment_screen.dart';
import 'patient_detail_screen.dart';
import 'login_screen.dart';
import 'notification_screen.dart';
import 'profile_screen.dart';
import 'treatment_stats_screen.dart';
import 'calendar_screen.dart';

const TextStyle _boardHeaderStyle = TextStyle(
  color: AppColors.boardHeader,
  fontSize: 10,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.2,
);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _doctorName = 'Doctor';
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
    if (doc.exists && mounted) {
      setState(() => _doctorName = doc.data()!['name'] ?? 'Doctor');
    }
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
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18)),
              title: const Text('Reschedule Appointment'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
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
                      contentPadding: EdgeInsets.zero,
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
      backgroundColor: AppColors.background,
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
                    top: isWeb ? 36 : 58,
                    left: 22,
                    right: 16,
                    bottom: 26,
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primaryDark, AppColors.primary],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(30),
                      bottomRight: Radius.circular(30),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _getGreeting(),
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 14),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Dr. $_doctorName',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 23,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Notifications',
                        icon: const Icon(Icons.notifications_none_rounded,
                            color: Colors.white, size: 21),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withOpacity(0.14),
                          minimumSize: const Size(42, 42),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) =>
                                    const NotificationScreen()),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Log out',
                        icon: const Icon(Icons.logout_rounded,
                            color: Colors.white, size: 19),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withOpacity(0.14),
                          minimumSize: const Size(42, 42),
                        ),
                        onPressed: () async {
                          await FirebaseAuth.instance.signOut();
                          if (mounted) {
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => const LoginScreen()),
                              (route) => false,
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),

                // ── Today's Appointments (board) ─────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeader("Today's Appointments", 'See All',
                          () => _goToAppointments(todayOnly: true)),
                      const SizedBox(height: 10),
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('appointments')
                            .where('doctorId', isEqualTo: uid)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }

                          final now = DateTime.now();
                          final todayStart =
                              DateTime(now.year, now.month, now.day);
                          final todayEnd =
                              DateTime(now.year, now.month, now.day, 23, 59, 59);
                          final todays =
                              (snapshot.data?.docs ?? []).where((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            final date =
                                (data['appointmentDate'] as Timestamp).toDate();
                            return !date.isBefore(todayStart) &&
                                date.isBefore(todayEnd);
                          }).toList();
                          todays.sort((a, b) {
                            final dateA = ((a.data()
                                    as Map<String, dynamic>)['appointmentDate']
                                as Timestamp).toDate();
                            final dateB = ((b.data()
                                    as Map<String, dynamic>)['appointmentDate']
                                as Timestamp).toDate();
                            return dateA.compareTo(dateB);
                          });

                          if (todays.isEmpty) {
                            return _emptyCard(
                              icon: Icons.event_available_rounded,
                              message: 'No appointments today',
                              action: ElevatedButton(
                                onPressed: () => _goToAppointments(),
                                style: _primaryButtonStyle(),
                                child: const Text('Add Appointment',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w600)),
                              ),
                            );
                          }

                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                            decoration: BoxDecoration(
                              color: AppColors.board,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      AppColors.primaryDark.withOpacity(0.25),
                                  blurRadius: 16,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    SizedBox(
                                      width: 72,
                                      child: Text('TIME',
                                          style: _boardHeaderStyle),
                                    ),
                                    Expanded(
                                      child: Text('PATIENT',
                                          style: _boardHeaderStyle),
                                    ),
                                    Text('BOOKED BY',
                                        style: _boardHeaderStyle),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Container(height: 1, color: Colors.white12),
                                ...todays.asMap().entries.map((entry) {
                                  final index = entry.key;
                                  final doc = entry.value;
                                  final data =
                                      doc.data() as Map<String, dynamic>;
                                  final appointmentDate =
                                      (data['appointmentDate'] as Timestamp)
                                          .toDate();
                                  final timeStr = DateFormat('hh:mm a')
                                      .format(appointmentDate);
                                  final status =
                                      (data['status'] ?? 'scheduled').toString();
                                  final isCompleted = status == 'completed';
                                  final isMissed = status == 'missed';
                                  final bookedBy =
                                      (data['bookedBy'] ?? 'doctor').toString();
                                  final isReceptionist =
                                      bookedBy == 'receptionist';
                                  final statusLabel = isCompleted
                                      ? 'Completed'
                                      : isMissed
                                          ? 'Missed'
                                          : 'Scheduled';
                                  final statusColor = isCompleted
                                      ? AppColors.boardDone
                                      : isMissed
                                          ? AppColors.boardMissed
                                          : Colors.white38;

                                  return Column(
                                    children: [
                                      InkWell(
                                        onTap: isCompleted || isMissed
                                            ? null
                                            : () => _rescheduleAppointment(
                                                data, doc.id),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 9),
                                          child: Row(
                                            children: [
                                              SizedBox(
                                                width: 72,
                                                child: Text(
                                                  timeStr,
                                                  style: const TextStyle(
                                                    color: AppColors.boardTime,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      data['patientName'] ?? '',
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 14,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      statusLabel,
                                                      style: TextStyle(
                                                        color: statusColor,
                                                        fontSize: 10,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: isReceptionist
                                                      ? AppColors.accent
                                                          .withOpacity(0.20)
                                                      : const Color(0xFF5FC7BC)
                                                          .withOpacity(0.18),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color: isReceptionist
                                                        ? AppColors.accent
                                                            .withOpacity(0.65)
                                                        : const Color(0xFF5FC7BC)
                                                            .withOpacity(0.6),
                                                  ),
                                                ),
                                                child: Text(
                                                  isReceptionist
                                                      ? 'Receptionist'
                                                      : 'Doctor',
                                                  style: TextStyle(
                                                    color: isReceptionist
                                                        ? const Color(
                                                            0xFFFFD9A0)
                                                        : const Color(
                                                            0xFFBFEDE6),
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (index < todays.length - 1)
                                        Container(
                                            height: 1, color: Colors.white10),
                                    ],
                                  );
                                }).toList(),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                // ── Treatment Stats ──────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeader('Overall Treatments', 'See All', () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const TreatmentStatsScreen(),
                          ),
                        );
                      }),
                      const SizedBox(height: 10),
                      FutureBuilder<Map<String, int>>(
                        future: _getTreatmentStats(uid),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }
                          final stats = snapshot.data!;
                          if (stats.isEmpty) {
                            return _emptyCard(
                              icon: Icons.medical_services_outlined,
                              message: 'No treatments yet',
                            );
                          }
                          final sorted = stats.entries.toList()
                            ..sort((a, b) => b.value.compareTo(a.value));
                          final top = sorted.take(4).toList();

                          return GridView.builder(
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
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
                              final dotColor = index.isEven
                                  ? AppColors.primary
                                  : AppColors.accent;
                              return Container(
                                padding: const EdgeInsets.fromLTRB(
                                    14, 12, 14, 12),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.line),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: dotColor,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            entry.key,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.muted,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '${entry.value}',
                                          style: const TextStyle(
                                            fontSize: 24,
                                            height: 1.0,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.ink,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 2),
                                          child: Text(
                                            'patient${entry.value != 1 ? 's' : ''}',
                                            style: const TextStyle(
                                                fontSize: 11,
                                                color: AppColors.muted),
                                          ),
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

                // ── Recent Patients ──────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeader(
                          'Recent Patients', 'See All', _goToPatients),
                      const SizedBox(height: 10),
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
                            return _emptyCard(
                              icon: Icons.people_outline_rounded,
                              message: 'No patients yet',
                              action: ElevatedButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const AddPatientScreen(),
                                    ),
                                  ).then((_) => _fetchDoctorData());
                                },
                                style: _primaryButtonStyle(),
                                child: const Text('Add Patient',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w600)),
                              ),
                            );
                          }

                          final patients = snapshot.data!.docs
                              .take(3)
                              .toList();
                          return Container(
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.line),
                            ),
                            child: Column(
                              children: [
                                for (var i = 0; i < patients.length; i++) ...[
                                  _patientTile(patients[i]),
                                  if (i < patients.length - 1)
                                    const Divider(
                                      height: 1,
                                      color: AppColors.line,
                                      indent: 68,
                                      endIndent: 16,
                                    ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),

      // ── Bottom Navigation ────────────────────────────────────────────
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) {
            setState(() => _selectedIndex = index);
            if (index == 1 || index == 2) {
              _goToPatients();
            } else if (index == 3) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CalendarScreen()),
              );
            } else if (index == 4) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
            }
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.surface,
          elevation: 0,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.muted,
          selectedFontSize: 12,
          unselectedFontSize: 11,
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.home_rounded), label: 'Home'),
            BottomNavigationBarItem(
                icon: Icon(Icons.people_rounded), label: 'Patients'),
            BottomNavigationBarItem(
                icon: Icon(Icons.medical_services_rounded), label: 'Prescribe'),
            BottomNavigationBarItem(
                icon: Icon(Icons.calendar_month_rounded), label: 'Calendar'),
            BottomNavigationBarItem(
                icon: Icon(Icons.person_rounded), label: 'Profile'),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, String actionLabel, VoidCallback onTap) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
            letterSpacing: -0.2,
          ),
        ),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            minimumSize: const Size(0, 32),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            actionLabel,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ),
      ],
    );
  }

  ButtonStyle _primaryButtonStyle() {
    return ElevatedButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  Widget _emptyCard({
    required IconData icon,
    required String message,
    Widget? action,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: AppColors.softPrimary,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary, size: 25),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: const TextStyle(color: AppColors.muted, fontSize: 15),
          ),
          if (action != null) ...[
            const SizedBox(height: 12),
            action,
          ],
        ],
      ),
    );
  }

  Widget _patientTile(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final name = (data['name'] ?? '').toString().trim();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final meta = [
      if ((data['age'] ?? '').toString().isNotEmpty) '${data['age']}',
      if ((data['gender'] ?? '').toString().isNotEmpty) '${data['gender']}',
    ].join(' • ');

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PatientDetailScreen(
              patientId: doc.id,
              patientData: data,
            ),
          ),
        ).then((_) => _fetchDoctorData());
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.softPrimary,
              child: Text(
                initial,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: AppColors.ink,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (meta.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        meta,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.muted),
                      ),
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.muted, size: 22),
          ],
        ),
      ),
    );
  }
}
