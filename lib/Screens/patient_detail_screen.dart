import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'prescription_screen.dart';
import 'visit_history_screen.dart';
import 'edit_patient_screen.dart';
import 'quick_appointment_screen.dart';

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
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (shouldDelete == true && mounted) {
      // Show loading indicator
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Deleting patient records...')),
      );

      // Delete all related data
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

  void _addTreatment() async {
    TextEditingController procedure = TextEditingController();
    TextEditingController tooth = TextEditingController();
    TextEditingController diagnosis = TextEditingController();
    TextEditingController notes = TextEditingController();
    TextEditingController cost = TextEditingController();
    TextEditingController nextVisit = TextEditingController();
    String selectedDate = DateTime.now().toString().substring(0, 10);

    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Add Treatment'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: procedure, decoration: const InputDecoration(labelText: 'Procedure *', border: OutlineInputBorder())),
              const SizedBox(height: 8),
              TextField(controller: tooth, decoration: const InputDecoration(labelText: 'Tooth Number', border: OutlineInputBorder())),
              const SizedBox(height: 8),
              TextField(controller: diagnosis, decoration: const InputDecoration(labelText: 'Diagnosis', border: OutlineInputBorder())),
              const SizedBox(height: 8),
              TextField(controller: notes, decoration: const InputDecoration(labelText: 'Notes', border: OutlineInputBorder())),
              const SizedBox(height: 8),
              TextField(
                controller: cost,
                decoration: const InputDecoration(
                  labelText: 'Bill Amount (₹)',
                  prefixIcon: Icon(Icons.currency_rupee),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 8),
              TextField(controller: nextVisit, decoration: const InputDecoration(labelText: 'Next Visit Date', border: OutlineInputBorder())),
              const SizedBox(height: 8),
              Text('Date: $selectedDate', style: const TextStyle(color: Colors.grey)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (procedure.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter procedure name')),
                );
                return;
              }
              await FirebaseFirestore.instance.collection('treatments').add({
                'patientId': widget.patientId,
                'patientName': data['name'] ?? '',
                'procedure': procedure.text,
                'tooth': tooth.text,
                'diagnosis': diagnosis.text,
                'notes': notes.text,
                'cost': cost.text.isNotEmpty ? '₹${cost.text}' : '₹0',
                'nextVisit': nextVisit.text,
                'date': selectedDate,
                'createdAt': Timestamp.now(),
              });
              if (mounted) {
                Navigator.pop(c);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Treatment added successfully!')),
                );
                _refreshData();
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  // DEBUG: Add test treatments
  void _addTestTreatments() async {
    // Add test treatment 1
    await FirebaseFirestore.instance.collection('treatments').add({
      'patientId': widget.patientId,
      'patientName': data['name'] ?? 'Patient',
      'procedure': 'Root Canal Treatment',
      'tooth': '18',
      'diagnosis': 'Deep cavity with infection',
      'notes': 'Patient reported pain for 2 weeks',
      'cost': '₹5000',
      'nextVisit': '2024-07-01',
      'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
      'createdAt': Timestamp.now(),
    });

    // Add test treatment 2
    await FirebaseFirestore.instance.collection('treatments').add({
      'patientId': widget.patientId,
      'patientName': data['name'] ?? 'Patient',
      'procedure': 'Teeth Cleaning',
      'tooth': 'All',
      'diagnosis': 'Regular maintenance',
      'notes': 'Scaling and polishing done',
      'cost': '₹1500',
      'nextVisit': '2024-08-01',
      'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
      'createdAt': Timestamp.now(),
    });

    // Add test treatment 3
    await FirebaseFirestore.instance.collection('treatments').add({
      'patientId': widget.patientId,
      'patientName': data['name'] ?? 'Patient',
      'procedure': 'Dental Filling',
      'tooth': '24',
      'diagnosis': 'Small cavity',
      'notes': 'Composite filling done',
      'cost': '₹2500',
      'nextVisit': '',
      'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
      'createdAt': Timestamp.now(),
    });

    _refreshData();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Test treatments added! Pull down to refresh')),
    );
  }

  void _showTreatmentDetails(Map<String, dynamic> treatment) {
    final amount = treatment['cost'] ?? '₹0';
    final complaints = List<String>.from(treatment['chiefComplaints'] ?? []);
    final diagnosis = List<String>.from(treatment['diagnosis'] ?? []);
    final medications = List<dynamic>.from(treatment['medications'] ?? []);
    final advice = treatment['advice'] ?? '';
    final investigations = List<String>.from(treatment['investigations'] ?? []);
    final paymentMethod = treatment['paymentMethod'] ?? '';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.receipt_long, color: Colors.blue.shade700),
            const SizedBox(width: 8),
            const Text('Treatment & Bill'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailRow('Date', treatment['date'] ?? 'N/A'),
              if (complaints.isNotEmpty) ...[
                const Divider(),
                _detailRow('Complaints', complaints.join(', ')),
              ],
              if (diagnosis.isNotEmpty) ...[
                const Divider(),
                _detailRow('Diagnosis', diagnosis.join(', ')),
              ],
              if (medications.isNotEmpty) ...[
                const Divider(),
                const Text('Medications:',
                    style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey)),
                const SizedBox(height: 6),
                ...medications.map((med) {
                  final m = med as Map<String, dynamic>;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${m['medicine']} — ${m['dosage']} for ${m['duration']} (${m['timing'] ?? ''})',
                      style: const TextStyle(fontSize: 13),
                    ),
                  );
                }),
              ],
              if (advice.isNotEmpty) ...[
                const Divider(),
                _detailRow('Advice', advice),
              ],
              if (investigations.isNotEmpty) ...[
                const Divider(),
                _detailRow('Investigation', investigations.join(', ')),
              ],
              const Divider(),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Amount:',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text(amount,
                            style: TextStyle(
                                color: Colors.green.shade700,
                                fontWeight: FontWeight.bold,
                                fontSize: 18)),
                      ],
                    ),
                    if (paymentMethod.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Payment:',
                              style: TextStyle(color: Colors.grey, fontSize: 13)),
                          Text(paymentMethod,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _navigateToFullTreatmentHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FullTreatmentHistoryScreen(
          patientId: widget.patientId,
          patientName: data['name'] ?? 'Patient',
        ),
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
              style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.grey),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.blue.shade700,
        title: Text(
          data['name'] ?? 'Patient Details',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: _addTreatment,
            tooltip: 'Add Treatment',
          ),
          IconButton(
            icon: const Icon(Icons.bug_report, color: Colors.white),
            onPressed: _addTestTreatments,
            tooltip: 'Add Test Treatments',
          ),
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
                    colors: [Color(0xFF0F52BA), Color(0xFF40E0D0)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.white,
                      radius: 40,
                      child: Text(
                        (data['name'] as String).substring(0, 1).toUpperCase(),
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade700,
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
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(51),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        data['patientType'] ?? 'New',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Basic Info
              _buildInfoCard('Basic Information', [
                _buildInfoRow(Icons.cake, 'Age', data['age']?.toString() ?? 'N/A'),
                _buildInfoRow(Icons.person, 'Gender', data['gender'] ?? 'N/A'),
                _buildInfoRow(Icons.phone, 'Phone', data['phone'] ?? 'N/A'),
                _buildInfoRow(Icons.location_on, 'Address', data['address'] ?? 'N/A'),
              ]),

              const SizedBox(height: 16),

              // Medical Info
              _buildInfoCard('Medical Information', [
                _buildInfoRow(Icons.warning_amber, 'Allergies', data['allergies'] ?? 'None'),
                _buildInfoRow(Icons.medical_information, 'Medical History', data['medicalHistory'] ?? 'None'),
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
                            builder: (context) => QuickAppointmentScreen(
                              patientId: widget.patientId,
                              patientName: data['name'] ?? '',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.calendar_today, color: Colors.white),
                      label: const Text('Add Appointment', style: TextStyle(color: Colors.white, fontSize: 11)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        padding: const EdgeInsets.all(12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
                      icon: const Icon(Icons.medical_services, color: Colors.white),
                      label: const Text('New Prescription', style: TextStyle(color: Colors.white, fontSize: 11)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        padding: const EdgeInsets.all(12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
                      icon: const Icon(Icons.history, color: Colors.white),
                      label: const Text('Visit History', style: TextStyle(color: Colors.white, fontSize: 11)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple,
                        padding: const EdgeInsets.all(12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Missed Appointments Section
              _buildMissedAppointments(),

              const SizedBox(height: 24),
            ],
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
                color: Colors.grey.withAlpha(25),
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
                  Icon(Icons.phone_missed, color: Colors.red.shade700, size: 20),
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
                final data = doc.data() as Map<String, dynamic>;
                final missedDate = (data['missedDate'] as Timestamp).toDate();
                final isRescheduled = data['rescheduled'] ?? false;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Icon(
                    isRescheduled ? Icons.check_circle : Icons.warning,
                    color: isRescheduled ? Colors.green : Colors.orange,
                    size: 16,
                  ),
                  title: Text(
                    DateFormat('dd MMM yyyy, hh:mm a').format(missedDate),
                    style: const TextStyle(fontSize: 13),
                  ),
                  subtitle: Text(
                    isRescheduled ? 'Rescheduled' : 'Missed',
                    style: TextStyle(
                      fontSize: 12,
                      color: isRescheduled ? Colors.green : Colors.red,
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
            color: Colors.grey.withAlpha(25),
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
              color: Colors.blue.shade700,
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
        children: [
          Icon(icon, color: Colors.blue.shade300, size: 20),
          const SizedBox(width: 12),
          Text(
            '$label: ',
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontSize: 14,
              ),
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
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.blue.shade700,
        title: Text(
          'Treatment History - $patientName',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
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
                  Icon(Icons.medical_services, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No treatment history yet'),
                  SizedBox(height: 8),
                  Text('Add treatment using + button', style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          final treatments = snapshot.data!.docs;
          double totalAmount = 0;

          // Calculate total amount
          for (var doc in treatments) {
            final treatment = doc.data() as Map<String, dynamic>;
            final cost = treatment['cost']?.toString().replaceAll('₹', '').trim() ?? '0';
            totalAmount += double.tryParse(cost) ?? 0;
          }

          return Column(
            children: [
              // Total Amount Card
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Colors.green, Colors.lightGreen],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Treatment Cost:',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '₹${totalAmount.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              // Treatment List
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: treatments.length,
                  itemBuilder: (context, index) {
                    final treatment =
                        treatments[index].data() as Map<String, dynamic>;
                    final amount = treatment['cost'] ?? '₹0';
                    final complaints =
                        List<String>.from(treatment['chiefComplaints'] ?? []);
                    final diagnosis =
                        List<String>.from(treatment['diagnosis'] ?? []);
                    final medications =
                        List<dynamic>.from(treatment['medications'] ?? []);
                    final advice = treatment['advice'] ?? '';
                    final investigations =
                        List<String>.from(treatment['investigations'] ?? []);
                    final paymentMethod = treatment['paymentMethod'] ?? '';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ExpansionTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.blue.shade100,
                          child: Icon(Icons.medical_services,
                              color: Colors.blue.shade700),
                        ),
                        title: Text(
                          treatment['procedure'] ?? 'Treatment',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text('Date: ${treatment['date'] ?? ''}'),
                        trailing: Text(
                          amount,
                          style: TextStyle(
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (complaints.isNotEmpty)
                                  _detailRow(
                                      'Complaints', complaints.join(', ')),
                                if (diagnosis.isNotEmpty) ...[
                                  const Divider(),
                                  _detailRow('Diagnosis', diagnosis.join(', ')),
                                ],
                                if (medications.isNotEmpty) ...[
                                  const Divider(),
                                  const Text('Medications:',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Colors.grey,
                                          fontSize: 13)),
                                  const SizedBox(height: 6),
                                  ...medications.map((med) {
                                    final m = med as Map<String, dynamic>;
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 4),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.blue.shade50,
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${m['medicine']} — ${m['dosage']} for ${m['duration']} (${m['timing'] ?? ''})',
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                    );
                                  }),
                                ],
                                if (advice.isNotEmpty) ...[
                                  const Divider(),
                                  _detailRow('Advice', advice),
                                ],
                                if (investigations.isNotEmpty) ...[
                                  const Divider(),
                                  _detailRow('Investigation',
                                      investigations.join(', ')),
                                ],
                                const Divider(),
                                _detailRow('Payment',
                                    '$paymentMethod (${treatment['paymentDetails'] ?? ''})'),
                                if (treatment['nextVisit'] != null &&
                                    treatment['nextVisit']
                                        .toString()
                                        .isNotEmpty) ...[
                                  const Divider(),
                                  _detailRow(
                                      'Next Visit', treatment['nextVisit']),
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
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.grey),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}