import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FollowUpHelper {
  static Future<void> showNextAppointmentDialog(
      BuildContext context,
      String patientId,
      String patientName,
      ) async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Icon(Icons.event_repeat, color: Colors.blue.shade700),
            const SizedBox(width: 10),
            const Text('Next Appointment?'),
          ],
        ),
        content: Text(
          'Would you like to schedule the next appointment for $patientName?',
          style: const TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _showKeepOrDeleteDialog(context, patientId, patientName);
            },
            child: const Text('No', style: TextStyle(color: Colors.red)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _openAppointmentScheduler(context, patientId, patientName);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade700,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Yes, Schedule'),
          ),
        ],
      ),
    );
  }

  static Future<void> _showKeepOrDeleteDialog(
      BuildContext context,
      String patientId,
      String patientName,
      ) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Icon(Icons.medical_information, color: Colors.orange.shade700),
            const SizedBox(width: 10),
            const Text('Medical Record'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'What would you like to do with $patientName\'s medical record?',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                '💡 Keeping records helps with future medical studies and reference',
                style: TextStyle(fontSize: 12, color: Colors.blue),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Keep record - just close
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Medical record of $patientName kept for study'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('Keep for Study'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _deletePatientRecord(context, patientId, patientName);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Delete Record'),
          ),
        ],
      ),
    );
  }

  static Future<void> _deletePatientRecord(
      BuildContext context,
      String patientId,
      String patientName,
      ) async {
    try {
      // Delete patient from Firestore
      await FirebaseFirestore.instance
          .collection('patients')
          .doc(patientId)
          .delete();

      // Also delete related appointments
      final appointments = await FirebaseFirestore.instance
          .collection('appointments')
          .where('patientId', isEqualTo: patientId)
          .get();

      for (var doc in appointments.docs) {
        await doc.reference.delete();
      }

      // Also delete prescriptions
      final prescriptions = await FirebaseFirestore.instance
          .collection('prescriptions')
          .where('patientId', isEqualTo: patientId)
          .get();

      for (var doc in prescriptions.docs) {
        await doc.reference.delete();
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Medical record of $patientName has been deleted'),
            backgroundColor: Colors.red,
          ),
        );
        // Go back to previous screen
        Navigator.pop(context);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting record: $e')),
        );
      }
    }
  }

  static Future<void> _openAppointmentScheduler(
      BuildContext context,
      String patientId,
      String patientName,
      ) async {
    // Navigate to appointment screen with pre-filled patient name
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AppointmentSchedulerScreen(
          patientId: patientId,
          patientName: patientName,
        ),
      ),
    );

    if (result == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Appointment scheduled successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }
}

// Simple Appointment Scheduler Screen
class AppointmentSchedulerScreen extends StatefulWidget {
  final String patientId;
  final String patientName;

  const AppointmentSchedulerScreen({
    super.key,
    required this.patientId,
    required this.patientName,
  });

  @override
  State<AppointmentSchedulerScreen> createState() => _AppointmentSchedulerScreenState();
}

class _AppointmentSchedulerScreenState extends State<AppointmentSchedulerScreen> {
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  final TextEditingController _reasonController = TextEditingController();
  bool _isLoading = false;

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _scheduleAppointment() async {
    setState(() => _isLoading = true);
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final appointmentDateTime = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      await FirebaseFirestore.instance.collection('appointments').add({
        'patientId': widget.patientId,
        'patientName': widget.patientName,
        'doctorId': uid,
        'appointmentDate': Timestamp.fromDate(appointmentDateTime),
        'reason': _reasonController.text.trim(),
        'status': 'scheduled',
        'createdAt': Timestamp.now(),
      });

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
    setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Schedule Appointment'),
        backgroundColor: Colors.blue.shade700,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.person),
                      title: const Text('Patient'),
                      subtitle: Text(widget.patientName),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.calendar_today),
                      title: const Text('Date'),
                      subtitle: Text(
                        '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                      ),
                      onTap: _selectDate,
                    ),
                    ListTile(
                      leading: const Icon(Icons.access_time),
                      title: const Text('Time'),
                      subtitle: Text(_selectedTime.format(context)),
                      onTap: _selectTime,
                    ),
                    const Divider(),
                    TextField(
                      controller: _reasonController,
                      decoration: const InputDecoration(
                        labelText: 'Reason for visit',
                        hintText: 'e.g., Follow-up, Root canal',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _scheduleAppointment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade700,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Schedule Appointment'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}