import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'login_screen.dart';
import 'appointment_screen.dart';
import 'payment_history_screen.dart';

class ReceptionistHomeScreen extends StatefulWidget {
  const ReceptionistHomeScreen({super.key});

  @override
  State<ReceptionistHomeScreen> createState() => _ReceptionistHomeScreenState();
}

class _ReceptionistHomeScreenState extends State<ReceptionistHomeScreen> {
  String _receptionistName = 'Receptionist';
  String _doctorId = '';
  int _selectedIndex = 0;
  bool _isLoaded = false; // FIX: gate build until doctorId is loaded

  @override
  void initState() {
    super.initState();
    _loadReceptionistData();
  }

  Future<void> _loadReceptionistData() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final doc = await FirebaseFirestore.instance
        .collection('receptionists')
        .doc(uid)
        .get();
    if (doc.exists && mounted) {
      setState(() {
        _receptionistName = doc.data()!['name'] ?? 'Receptionist';
        _doctorId = doc.data()!['doctorId'] ?? '';
        _isLoaded = true; // FIX: mark loaded only after doctorId is set
      });
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().toLocal().hour;
    if (hour < 12) return 'Good Morning,';
    if (hour < 17) return 'Good Afternoon,';
    return 'Good Evening,';
  }

  @override
  Widget build(BuildContext context) {
    // FIX: wait for doctorId before building any Firestore streams
    if (!_isLoaded) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.only(
                      top: 60, left: 20, right: 20, bottom: 24),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade700,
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
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_getGreeting(),
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 16)),
                              Text(_receptionistName,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold)),
                              const Text('Receptionist',
                                  style: TextStyle(
                                      color: Colors.white60, fontSize: 13)),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.logout, color: Colors.white),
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
                      const SizedBox(height: 20),
                      // FIX: both streams now filter by _doctorId
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('receptionist_tasks')
                            .where('doctorId', isEqualTo: _doctorId)
                            .where('status', isEqualTo: 'pending')
                            .snapshots(),
                        builder: (context, taskSnap) {
                          return StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('appointments')
                                .where('doctorId', isEqualTo: _doctorId)
                                .where('status', isEqualTo: 'scheduled')
                                .snapshots(),
                            builder: (context, apptSnap) {
                              final now = DateTime.now();
                              final todayStart =
                              DateTime(now.year, now.month, now.day);
                              final todayEnd = DateTime(
                                  now.year, now.month, now.day, 23, 59, 59);
                              final todayAppts =
                                  (apptSnap.data?.docs ?? []).where((doc) {
                                    final data =
                                    doc.data() as Map<String, dynamic>;
                                    final date =
                                    (data['appointmentDate'] as Timestamp)
                                        .toDate();
                                    return date.isAfter(todayStart) &&
                                        date.isBefore(todayEnd);
                                  }).length;

                              return Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.spaceAround,
                                  children: [
                                    _buildStat("Today's Appts",
                                        todayAppts.toString()),
                                    _buildDivider(),
                                    _buildStat(
                                        'Payment Tasks',
                                        (taskSnap.data?.docs.length ?? 0)
                                            .toString()),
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

                // Quick Actions
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Quick Actions',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildQuickAction(
                              icon: Icons.calendar_today,
                              label: 'Appointments',
                              color: Colors.blue,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) =>
                                    AppointmentScreen(doctorId: _doctorId, bookedBy: 'receptionist')),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildQuickAction(
                              icon: Icons.pending_actions,
                              label: 'Pay Tasks',
                              color: Colors.orange,
                              // FIX: pass _doctorId
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) =>
                                        ReceptionistTasksScreen(
                                            doctorId: _doctorId)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildQuickAction(
                              icon: Icons.payment,
                              label: 'Payments',
                              color: Colors.green,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) =>
                                        PaymentHistoryScreen(doctorId: _doctorId)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Payment Tasks
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Payment Tasks',
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold)),
                          TextButton(
                            // FIX: pass _doctorId
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) =>
                                      ReceptionistTasksScreen(
                                          doctorId: _doctorId)),
                            ),
                            child: Text('See All',
                                style:
                                TextStyle(color: Colors.teal.shade700)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // FIX: filter by doctorId
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('receptionist_tasks')
                            .where('doctorId', isEqualTo: _doctorId)
                            .where('status', isEqualTo: 'pending')
                            .orderBy('createdAt', descending: true)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            // Check if it's an index error
                            final err = snapshot.error.toString();
                            if (err.contains('index')) {
                              return Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                    color: Colors.orange.shade50,
                                    borderRadius: BorderRadius.circular(12)),
                                child: const Text(
                                  'Building database index, please wait a minute and refresh...',
                                  style: TextStyle(color: Colors.orange),
                                ),
                              );
                            }
                          }
                          final tasks = snapshot.data?.docs ?? [];
                          if (tasks.isEmpty) {
                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16)),
                              child: const Column(
                                children: [
                                  Icon(Icons.check_circle,
                                      size: 48, color: Colors.green),
                                  SizedBox(height: 8),
                                  Text('No pending payment tasks! 🎉'),
                                ],
                              ),
                            );
                          }
                          final display =
                          tasks.length > 3 ? tasks.sublist(0, 3) : tasks;
                          return ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: display.length,
                            itemBuilder: (context, index) {
                              final data =
                              display[index].data() as Map<String, dynamic>;
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: Colors.orange.shade100,
                                    child: Text(
                                        (data['patientName'] ?? 'P')[0]
                                            .toUpperCase(),
                                        style: TextStyle(
                                            color: Colors.orange.shade700,
                                            fontWeight: FontWeight.bold)),
                                  ),
                                  title: Text(data['patientName'] ?? '',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  subtitle: Text(
                                      'Dr. ${data['doctorName'] ?? ''}',
                                      style: TextStyle(
                                          color: Colors.grey.shade600,
                                          fontSize: 12)),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                        color: Colors.orange.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                        border:
                                        Border.all(color: Colors.orange)),
                                    child: const Text('Pending',
                                        style: TextStyle(
                                            color: Colors.orange,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold)),
                                  ),
                                  // FIX: pass _doctorId
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) =>
                                            ReceptionistTasksScreen(
                                                doctorId: _doctorId)),
                                  ),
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

                // Payment Reminders
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('receptionist_tasks')
                      .where('doctorId', isEqualTo: _doctorId)
                      .where('status', isEqualTo: 'pending')
                      .where('pendingReminderDate', isLessThanOrEqualTo: Timestamp.now())
                      .snapshots(),
                  builder: (context, snapshot) {
                    final due = (snapshot.data?.docs ?? [])
                        .where((d) => (d.data() as Map)['pendingReminderDate'] != null)
                        .toList();
                    if (due.isEmpty) return const SizedBox.shrink();

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Payment Reminders',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red)),
                          const SizedBox(height: 8),
                          ...due.map((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            return Card(
                              color: Colors.red.shade50,
                              child: ListTile(
                                title: Text(data['patientName'] ?? ''),
                                subtitle: Text(data['pendingNote'] ?? 'Payment due'),
                                trailing: ElevatedButton(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => ReceptionistTasksScreen(doctorId: _doctorId)),
                                  ),
                                  child: const Text('Collect'),
                                ),
                              ),
                            );
                          }),
                          const SizedBox(height: 24),
                        ],
                      ),
                    );
                  },
                ),

                // Today's Appointments
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Today's Appointments",
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('appointments')
                            .where('doctorId', isEqualTo: _doctorId)
                            .where('status', isEqualTo: 'scheduled')
                            .snapshots(),
                        builder: (context, snapshot) {
                          final now = DateTime.now();
                          final todayStart =
                          DateTime(now.year, now.month, now.day);
                          final todayEnd = DateTime(
                              now.year, now.month, now.day, 23, 59, 59);
                          final todayAppts =
                          (snapshot.data?.docs ?? []).where((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            final date =
                            (data['appointmentDate'] as Timestamp).toDate();
                            return date.isAfter(todayStart) &&
                                date.isBefore(todayEnd);
                          }).toList();

                          todayAppts.sort((a, b) {
                            final da =
                            ((a.data() as Map)['appointmentDate'] as Timestamp)
                                .toDate();
                            final db =
                            ((b.data() as Map)['appointmentDate'] as Timestamp)
                                .toDate();
                            return da.compareTo(db);
                          });

                          if (todayAppts.isEmpty) {
                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16)),
                              child: const Column(
                                children: [
                                  Icon(Icons.calendar_today,
                                      size: 48, color: Colors.grey),
                                  SizedBox(height: 8),
                                  Text("No appointments today"),
                                ],
                              ),
                            );
                          }

                          return ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: todayAppts.length,
                            itemBuilder: (context, index) {
                              final data =
                              todayAppts[index].data() as Map<String, dynamic>;
                              final date =
                              (data['appointmentDate'] as Timestamp).toDate();
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: Colors.teal.shade100,
                                    child: Text(
                                        (data['patientName'] ?? 'P')[0]
                                            .toUpperCase(),
                                        style: TextStyle(
                                            color: Colors.teal.shade700,
                                            fontWeight: FontWeight.bold)),
                                  ),
                                  title: Text(data['patientName'] ?? '',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  subtitle: Text(
                                      DateFormat('hh:mm a').format(date)),
                                  trailing: GestureDetector(
                                    onTap: () async {
                                      await FirebaseFirestore.instance
                                          .collection('appointments')
                                          .doc(todayAppts[index].id)
                                          .update({
                                        'status': 'completed',
                                        'completedAt': Timestamp.now(),
                                        'completedBy': 'receptionist'
                                      });
                                      if (mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(const SnackBar(
                                            content: Text('Marked done!'),
                                            backgroundColor: Colors.green));
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                          color: Colors.green.shade50,
                                          borderRadius:
                                          BorderRadius.circular(8),
                                          border:
                                          Border.all(color: Colors.green)),
                                      child: const Text('✓ Done',
                                          style: TextStyle(
                                              color: Colors.green,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12)),
                                    ),
                                  ),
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
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() => _selectedIndex = index);
          if (index == 1) {
            Navigator.push(context,
                MaterialPageRoute(builder: (context) => AppointmentScreen(doctorId: _doctorId, bookedBy: 'receptionist')));
          } else if (index == 2) {
            // FIX: pass _doctorId
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) =>
                      ReceptionistTasksScreen(doctorId: _doctorId)),
            );
          } else if (index == 3) {
            Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) =>
                        PaymentHistoryScreen(doctorId: _doctorId)));
          }
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.teal.shade700,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today), label: 'Appointments'),
          BottomNavigationBarItem(
              icon: Icon(Icons.pending_actions), label: 'Tasks'),
          BottomNavigationBarItem(
              icon: Icon(Icons.payment), label: 'Payments'),
        ],
      ),
    );
  }

  Widget _buildStat(String label, String value) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold)),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
            textAlign: TextAlign.center),
      ],
    );
  }

  Widget _buildDivider() =>
      Container(height: 40, width: 1, color: Colors.white30);

  Widget _buildQuickAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: color.withOpacity(0.15),
                blurRadius: 8,
                offset: const Offset(0, 4))
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 6),
            Text(label,
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w500),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

// ========== RECEPTIONIST TASKS SCREEN ==========
class ReceptionistTasksScreen extends StatelessWidget {
  // FIX: now requires doctorId to filter tasks correctly
  final String doctorId;
  const ReceptionistTasksScreen({super.key, required this.doctorId});

  Future<void> _collectPayment(
      BuildContext context, String taskId, Map<String, dynamic> data) async {
    final bill = data['bill'] as Map<String, dynamic>? ?? {};
    final assignedAmount = (bill['totalAmount'] ?? 0).toDouble();

    final amountController =
        TextEditingController(text: assignedAmount.toStringAsFixed(0));
    final pendingNoteController = TextEditingController();
    String paymentMethod = 'Cash';
    bool markPending = false;
    DateTime? pendingDate;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.payment, color: Colors.green),
              const SizedBox(width: 8),
              Expanded(
                  child: Text('Collect Payment — ${data['patientName']}',
                      style: const TextStyle(fontSize: 15))),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Doctor info
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    children: [
                      Icon(Icons.person,
                          color: Colors.blue.shade700, size: 16),
                      const SizedBox(width: 6),
                      Text('Dr. ${data['doctorName'] ?? ''}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Prescription info
                if ((data['treatments'] as List?)?.isNotEmpty == true ||
                    (data['diagnosis'] as List?)?.isNotEmpty == true)
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if ((data['diagnosis'] as List?)?.isNotEmpty == true)
                          Text(
                              'Diagnosis: ${(data['diagnosis'] as List).join(', ')}',
                              style: const TextStyle(fontSize: 12)),
                        if ((data['treatments'] as List?)?.isNotEmpty == true)
                          Text(
                              'Treatments: ${(data['treatments'] as List).join(', ')}',
                              style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),

                const SizedBox(height: 12),

                // Amount
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.currency_rupee, color: Colors.green.shade700),
                      const SizedBox(width: 8),
                      Text(
                        '₹${assignedAmount.toStringAsFixed(0)}',
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade800),
                      ),
                      const SizedBox(width: 8),
                      Text('(assigned by doctor)',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Payment method
                const Text('Payment Method',
                    style:
                    TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 6),
                Row(
                  children: ['Cash', 'GPay', 'Both'].map((method) {
                    final isSelected =
                        paymentMethod == method && !markPending;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setDialogState(() {
                          paymentMethod = method;
                          markPending = false;
                        }),
                        child: Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color:
                            isSelected ? Colors.green : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: isSelected
                                    ? Colors.green
                                    : Colors.grey.shade300),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                method == 'Cash'
                                    ? Icons.currency_rupee
                                    : method == 'GPay'
                                    ? Icons.qr_code
                                    : Icons.compare_arrows,
                                color: isSelected
                                    ? Colors.white
                                    : Colors.grey.shade600,
                                size: 18,
                              ),
                              const SizedBox(height: 4),
                              Text(method,
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: isSelected
                                          ? Colors.white
                                          : Colors.grey.shade700)),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),

                // Pending toggle
                GestureDetector(
                  onTap: () =>
                      setDialogState(() => markPending = !markPending),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: markPending
                          ? Colors.orange.shade50
                          : Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: markPending
                              ? Colors.orange
                              : Colors.grey.shade300,
                          width: markPending ? 2 : 1),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.pending_actions,
                            color:
                            markPending ? Colors.orange : Colors.grey,
                            size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Mark as Pending',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: markPending
                                          ? Colors.orange.shade800
                                          : Colors.grey.shade700)),
                              Text('Patient will pay later / next visit',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade600)),
                            ],
                          ),
                        ),
                        Switch(
                          value: markPending,
                          onChanged: (v) =>
                              setDialogState(() => markPending = v),
                          activeColor: Colors.orange,
                        ),
                      ],
                    ),
                  ),
                ),

                // Pending note field
                if (markPending) ...[
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now().add(const Duration(days: 1)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) setDialogState(() => pendingDate = picked);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.event, size: 18, color: Colors.orange),
                          const SizedBox(width: 10),
                          Text(
                            pendingDate == null
                                ? 'Set reminder date'
                                : DateFormat('dd MMM yyyy').format(pendingDate!),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: pendingNoteController,
                    decoration: InputDecoration(
                      hintText: 'Note (e.g. will pay when collecting cap)',
                      prefixIcon: const Icon(Icons.note_alt, size: 18),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    maxLines: 2,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final amount =
                    double.tryParse(amountController.text) ?? 0;

                if (!markPending && amount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Please enter amount'),
                        backgroundColor: Colors.red),
                  );
                  return;
                }

                if (markPending && pendingDate == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Please set a reminder date'),
                        backgroundColor: Colors.red),
                  );
                  return;
                }

                final note = pendingNoteController.text.trim();

                if (!markPending) {
                  // PAID
                  await FirebaseFirestore.instance
                      .collection('payments')
                      .add({
                    'patientId': data['patientId'],
                    'patientName': data['patientName'],
                    'doctorId': data['doctorId'],
                    'doctorName': data['doctorName'],
                    'amount': amount,
                    'paymentDetails': '$paymentMethod: ₹$amount',
                    'paymentMethod': paymentMethod,
                    'prescriptionId': data['prescriptionId'] ?? '',
                    'date': Timestamp.now(),
                    'createdAt': Timestamp.now(),
                    'collectedBy': 'receptionist',
                    'taskId': taskId,
                    'status': 'paid',
                  });

                  await FirebaseFirestore.instance
                      .collection('treatments')
                      .add({
                    'patientId': data['patientId'],
                    'patientName': data['patientName'],
                    'doctorId': data['doctorId'],
                    'doctorName': data['doctorName'],
                    'procedure':
                    (data['treatments'] as List?)?.isNotEmpty == true
                        ? (data['treatments'] as List).join(', ')
                        : 'Consultation',
                    'diagnosis': data['diagnosis'] ?? [],
                    'medications': data['medications'] ?? [],
                    'cost': '₹${amount.toStringAsFixed(0)}',
                    'paymentMethod': paymentMethod,
                    'paymentDetails': '$paymentMethod: ₹$amount',
                    'prescriptionId': data['prescriptionId'] ?? '',
                    'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
                    'createdAt': Timestamp.now(),
                    'collectedBy': 'receptionist',
                  });

                  await FirebaseFirestore.instance
                      .collection('receptionist_tasks')
                      .doc(taskId)
                      .update({
                    'status': 'completed',
                    'paidAt': Timestamp.now(),
                    'paidAmount': amount,
                    'paidMethod': paymentMethod,
                  });

                  await FirebaseFirestore.instance
                      .collection('notifications')
                      .add({
                    'doctorId': data['doctorId'],
                    'title': 'Payment Collected ✓',
                    'message':
                    '${data['patientName']} paid ₹${amount.toStringAsFixed(0)} via $paymentMethod',
                    'type': 'payment',
                    'read': false,
                    'createdAt': Timestamp.now(),
                  });
                } else {
                  // PENDING
                  await FirebaseFirestore.instance
                      .collection('receptionist_tasks')
                      .doc(taskId)
                      .update({
                    'status': 'pending',
                    'pendingNote':
                    note.isNotEmpty ? note : 'Patient will pay later',
                    'pendingMarkedAt': Timestamp.now(),
                    'pendingReminderDate':
                    pendingDate != null ? Timestamp.fromDate(pendingDate!) : null,
                    'assignedAmount': assignedAmount,
                  });

                  await FirebaseFirestore.instance
                      .collection('notifications')
                      .add({
                    'doctorId': data['doctorId'],
                    'title': 'Payment Pending ⏳',
                    'message':
                    '${data['patientName']} — payment pending. ${note.isNotEmpty ? note : 'Will pay later'}',
                    'type': 'payment_pending',
                    'read': false,
                    'createdAt': Timestamp.now(),
                  });
                }

                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(markPending
                          ? '${data['patientName']} — marked as pending, doctor notified'
                          : '₹${amount.toStringAsFixed(0)} collected from ${data['patientName']}!'),
                      backgroundColor:
                      markPending ? Colors.orange : Colors.green,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor:
                markPending ? Colors.orange : Colors.green,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(markPending ? 'Mark Pending' : 'Collect',
                  style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.teal.shade700,
        title: const Text('Payment Tasks',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: StreamBuilder<QuerySnapshot>(
            // FIX: filter by doctorId so each receptionist only sees their doctor's tasks
            stream: FirebaseFirestore.instance
                .collection('receptionist_tasks')
                .where('doctorId', isEqualTo: doctorId)
                .where('status', isEqualTo: 'pending')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                final err = snapshot.error.toString();
                // Firestore composite index not yet built
                if (err.contains('index') || err.contains('Index')) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.hourglass_top,
                              size: 48, color: Colors.orange),
                          const SizedBox(height: 16),
                          const Text(
                            'Setting up database index...\nThis takes about 1-2 minutes on first run.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Check your Android Studio debug console for a Firebase link — click it to create the index.',
                            textAlign: TextAlign.center,
                            style:
                            TextStyle(fontSize: 13, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return Center(child: Text('Error: $err'));
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final tasks = snapshot.data?.docs ?? [];
              if (tasks.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, size: 80, color: Colors.green),
                      SizedBox(height: 16),
                      Text('No pending payment tasks!',
                          style: TextStyle(fontSize: 18)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: tasks.length,
                itemBuilder: (context, index) {
                  final doc = tasks[index];
                  final data = doc.data() as Map<String, dynamic>;
                  final date =
                      (data['createdAt'] as Timestamp?)?.toDate() ??
                          DateTime.now();
                  final pendingNote = data['pendingNote'] ?? '';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: Colors.teal.shade100,
                                child: Text(
                                    (data['patientName'] ?? 'P')[0]
                                        .toUpperCase(),
                                    style: TextStyle(
                                        color: Colors.teal.shade700,
                                        fontWeight: FontWeight.bold)),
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
                                    Text('Dr. ${data['doctorName'] ?? ''}',
                                        style: TextStyle(
                                            color: Colors.blue.shade700,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500)),
                                    Text(
                                        DateFormat('dd MMM yyyy, hh:mm a')
                                            .format(date),
                                        style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 11)),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                    color: Colors.orange.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                    border:
                                    Border.all(color: Colors.orange)),
                                child: const Text('Pending',
                                    style: TextStyle(
                                        color: Colors.orange,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),

                          if ((data['treatments'] as List?)?.isNotEmpty ==
                              true ||
                              (data['diagnosis'] as List?)?.isNotEmpty ==
                                  true) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                  color: Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(8)),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if ((data['diagnosis'] as List?)
                                      ?.isNotEmpty ==
                                      true)
                                    Text(
                                        'Diagnosis: ${(data['diagnosis'] as List).join(', ')}',
                                        style: const TextStyle(fontSize: 12)),
                                  if ((data['treatments'] as List?)
                                      ?.isNotEmpty ==
                                      true)
                                    Text(
                                        'Treatments: ${(data['treatments'] as List).join(', ')}',
                                        style: const TextStyle(fontSize: 12)),
                                ],
                              ),
                            ),
                          ],

                          if (pendingNote.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                  color: Colors.orange.shade50,
                                  borderRadius: BorderRadius.circular(8)),
                              child: Row(
                                children: [
                                  const Icon(Icons.note_alt,
                                      size: 14, color: Colors.orange),
                                  const SizedBox(width: 6),
                                  Expanded(
                                      child: Text(pendingNote,
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.orange))),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () =>
                                  _collectPayment(context, doc.id, data),
                              icon: const Icon(Icons.payment,
                                  color: Colors.white, size: 18),
                              label: const Text('Collect Payment',
                                  style: TextStyle(color: Colors.white)),
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                      BorderRadius.circular(10))),
                            ),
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
      ),
    );
  }
}