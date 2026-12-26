import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'prescription_screen.dart';
import 'visit_history_screen.dart';
import 'edit_patient_screen.dart';
import 'quick_appointment_screen.dart';
import '../Theme/app_theme.dart';

class PatientDetailScreen extends StatefulWidget {
  final String patientId;
  final Map<String, dynamic> patientData;

  const PatientDetailScreen({
    super.key,
    required this.patientId,
    required this.patientData,
  });

  @override
  State<PatientDetailScreen> createState() => _PatientDetailScreenState();
}

class _PatientDetailScreenState extends State<PatientDetailScreen> {
  late Map<String, dynamic> data;

  @override
  void initState() {
    super.initState();
    data = widget.patientData;
  }

  Future<void> _refreshData() async {
    final doc = await FirebaseFirestore.instance
        .collection('patients')
        .doc(widget.patientId)
        .get();
    if (doc.exists && mounted) {
      setState(() {
        data = doc.data() as Map<String, dynamic>;
      });
    }
  }

  Future<void> _editPatient() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditPatientScreen(
          patientId: widget.patientId,
          patientData: data,
        ),
      ),
    );
    if (result == true) {
      await _refreshData();
    }
  }

  Future<void> _deletePatient() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Patient'),
        content: const Text(
          'Are you sure you want to delete this patient? This will also delete all treatments, prescriptions, and appointments for this patient.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (shouldDelete == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Deleting patient records...')),
      );

      final treatments = await FirebaseFirestore.instance
          .collection('treatments')
          .where('patientId', isEqualTo: widget.patientId)
          .get();
      for (var doc in treatments.docs) {
        await doc.reference.delete();
      }

      final appointments = await FirebaseFirestore.instance
          .collection('appointments')
          .where('patientId', isEqualTo: widget.patientId)
          .get();
      for (var doc in appointments.docs) {
        await doc.reference.delete();
      }

      final prescriptions = await FirebaseFirestore.instance
          .collection('prescriptions')
          .where('patientId', isEqualTo: widget.patientId)
          .get();
      for (var doc in prescriptions.docs) {
        await doc.reference.delete();
      }

      await FirebaseFirestore.instance
          .collection('patients')
          .doc(widget.patientId)
          .delete();

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Patient and all records deleted')),
        );
      }
    }
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(
                  fontWeight: FontWeight.w500, color: AppColors.muted),
            ),
          ),
          Expanded(
            child:
            Text(value, style: const TextStyle(color: AppColors.ink)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: Text(
          data['name'] ?? 'Patient Details',
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold),
          overflow: TextOverflow.ellipsis,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        // FIX: Removed + (Add Treatment) and bug (Test) buttons
        actions: [
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.white),
            onPressed: _editPatient,
            tooltip: 'Edit Patient',
          ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.white),
            onPressed: _deletePatient,
            tooltip: 'Delete Patient',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profile card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primaryDark, AppColors.primary],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.white,
                            radius: 40,
                            child: Text(
                              (data['name'] as String)
                                  .substring(0, 1)
                                  .toUpperCase(),
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            data['name'] ?? '',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Basic Info
                    _buildInfoCard('Basic Information', [
                      _buildInfoRow(Icons.cake, 'Age',
                          data['age']?.toString() ?? 'N/A'),
                      _buildInfoRow(
                          Icons.person, 'Gender', data['gender'] ?? 'N/A'),
                      _buildInfoRow(
                          Icons.phone, 'Phone', data['phone'] ?? 'N/A'),
                      _buildInfoRow(Icons.location_on, 'Address',
                          data['address'] ?? 'N/A'),
                    ]),

                    const SizedBox(height: 16),

                    // Medical Info
                    _buildInfoCard('Medical Information', [
                      _buildInfoRow(Icons.warning_amber, 'Allergies',
                          data['allergies'] ?? 'None'),
                      _buildInfoRow(Icons.medical_information,
                          'Medical History',
                          data['medicalHistory'] ?? 'None'),
                    ]),

                    const SizedBox(height: 24),

                    // Action buttons
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      QuickAppointmentScreen(
                                        patientId: widget.patientId,
                                        patientName: data['name'] ?? '',
                                      ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.calendar_today,
                                color: Colors.white, size: 16),
                            label: const Text('Book',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 11)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              padding: const EdgeInsets.all(12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => PrescriptionScreen(
                                    patientId: widget.patientId,
                                    patientName: data['name'] ?? '',
                                  ),
                                ),
                              ).then((_) => _refreshData());
                            },
                            icon: const Icon(Icons.medical_services,
                                color: Colors.white, size: 16),
                            label: const Text('Prescribe',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 11)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                              padding: const EdgeInsets.all(12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => VisitHistoryScreen(
                                    patientId: widget.patientId,
                                    patientName: data['name'] ?? '',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.history,
                                color: Colors.white, size: 16),
                            label: const Text('History',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 11)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.purple,
                              padding: const EdgeInsets.all(12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    _buildMissedAppointments(),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMissedAppointments() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('missed_appointments')
          .where('patientId', isEqualTo: widget.patientId)
          .orderBy('missedDate', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final missed = snapshot.data!.docs;
        return Container(
          margin: const EdgeInsets.only(top: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.muted.withAlpha(25),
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
                  Icon(Icons.phone_missed,
                      color: Colors.red.shade700, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Missed Appointments (${missed.length})',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.red.shade700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...missed.map((doc) {
                final d = doc.data() as Map<String, dynamic>;
                final missedDate =
                (d['missedDate'] as Timestamp).toDate();
                final isRescheduled = d['rescheduled'] ?? false;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Icon(
                    isRescheduled
                        ? Icons.check_circle
                        : Icons.warning,
                    color:
                    isRescheduled ? Colors.green : Colors.orange,
                    size: 16,
                  ),
                  title: Text(
                    // FIX: date and time on separate lines
                    DateFormat('dd MMM yyyy').format(missedDate),
                    style: const TextStyle(fontSize: 13),
                  ),
                  subtitle: Text(
                    '${DateFormat('hh:mm a').format(missedDate)} • ${isRescheduled ? 'Rescheduled' : 'Missed'}',
                    style: TextStyle(
                      fontSize: 12,
                      color:
                      isRescheduled ? Colors.green : Colors.red,
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoCard(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.muted.withAlpha(25),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const Divider(),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.midPrimary, size: 20),
          const SizedBox(width: 12),
          Text(
            '$label: ',
            style: const TextStyle(
                fontWeight: FontWeight.w500, fontSize: 14),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                  color: AppColors.ink, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

// ========== FULL TREATMENT HISTORY SCREEN ==========
class FullTreatmentHistoryScreen extends StatelessWidget {
  final String patientId;
  final String patientName;

  const FullTreatmentHistoryScreen({
    super.key,
    required this.patientId,
    required this.patientName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: Text(
          'History - $patientName',
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold),
          overflow: TextOverflow.ellipsis,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('treatments')
            .where('patientId', isEqualTo: patientId)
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
                  Icon(Icons.medical_services,
                      size: 64, color: AppColors.muted),
                  SizedBox(height: 16),
                  Text('No treatment history yet'),
                  SizedBox(height: 8),
                  Text('Add treatment using + button',
                      style: TextStyle(color: AppColors.muted)),
                ],
              ),
            );
          }

          final treatments = snapshot.data!.docs;
          double totalAmount = 0;
          for (var doc in treatments) {
            final treatment = doc.data() as Map<String, dynamic>;
            final cost = treatment['cost']
                ?.toString()
                .replaceAll('₹', '')
                .trim() ??
                '0';
            totalAmount += double.tryParse(cost) ?? 0;
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                children: [
                  // Total cost card
                  Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Colors.green, Colors.lightGreen],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    // FIX: Column to avoid overflow on small screens
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total Treatment Cost',
                          style: TextStyle(
                              color: Colors.white70, fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '₹${totalAmount.toStringAsFixed(0)}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: treatments.length,
                      itemBuilder: (context, index) {
                        final treatment = treatments[index].data()
                        as Map<String, dynamic>;
                        final amount = treatment['cost'] ?? '₹0';
                        final medications = List<dynamic>.from(
                            treatment['medications'] ?? []);
                        final advice = treatment['advice'] ?? '';
                        final paymentMethod =
                            treatment['paymentMethod'] ?? '';

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ExpansionTile(
                            leading: CircleAvatar(
                              backgroundColor: AppColors.softPrimary,
                              child: Icon(Icons.medical_services,
                                  color: AppColors.primary),
                            ),
                            title: Text(
                              treatment['procedure'] ?? 'Treatment',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14),
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                                'Date: ${treatment['date'] ?? ''}'),
                            // FIX: amount in Flexible to avoid trailing overflow
                            trailing: Text(
                              amount,
                              style: TextStyle(
                                color: Colors.green.shade700,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    if (medications.isNotEmpty) ...[
                                      const Text('Medications:',
                                          style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.muted,
                                              fontSize: 13)),
                                      const SizedBox(height: 6),
                                      ...medications.map((med) {
                                        final m =
                                        med as Map<String, dynamic>;
                                        return Container(
                                          margin: const EdgeInsets.only(
                                              bottom: 4),
                                          padding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6),
                                          decoration: BoxDecoration(
                                            color: AppColors.softPrimary,
                                            borderRadius:
                                            BorderRadius.circular(8),
                                          ),
                                          // FIX: wrap long med text
                                          child: Text(
                                            '${m['medicine']} — ${m['dosage']} for ${m['duration']} (${m['timing'] ?? ''})',
                                            style: const TextStyle(
                                                fontSize: 12),
                                            softWrap: true,
                                          ),
                                        );
                                      }),
                                    ],
                                    if (advice.isNotEmpty) ...[
                                      const Divider(),
                                      _detailRow('Advice', advice),
                                    ],
                                    const Divider(),
                                    _detailRow('Payment',
                                        '$paymentMethod (${treatment['paymentDetails'] ?? ''})'),
                                    if (treatment['nextVisit'] != null &&
                                        treatment['nextVisit']
                                            .toString()
                                            .isNotEmpty) ...[
                                      const Divider(),
                                      _detailRow('Next Visit',
                                          treatment['nextVisit']),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(
                  fontWeight: FontWeight.w600, color: AppColors.muted),
            ),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(color: AppColors.ink)),
          ),
        ],
      ),
    );
  }
}