import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'home_screen.dart';
import '../Theme/app_theme.dart';

class QuickAppointmentScreen extends StatefulWidget {
  final String patientId;
  final String patientName;

  const QuickAppointmentScreen({
    super.key,
    required this.patientId,
    required this.patientName,
  });

  @override
  State<QuickAppointmentScreen> createState() => _QuickAppointmentScreenState();
}

class _QuickAppointmentScreenState extends State<QuickAppointmentScreen> {
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  final TextEditingController _reasonController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(Icons.warning_amber, color: Colors.orange.shade700),
                const SizedBox(width: 8),
                const Text('Clinic Closed on Sunday', style: TextStyle(fontSize: 16)),
              ],
            ),
            content: const Text('The clinic is closed on Sundays.\nPlease select a different day.'),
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
                child: const Text('Pick Another Day', style: TextStyle(color: AppColors.primary)),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() => _selectedDate = picked);
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade700),
                child: const Text('Continue Anyway', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      } else {
        setState(() => _selectedDate = picked);
      }
    }
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );

    if (picked != null) {
      final isOutsideClinicHours = picked.hour < 9 || picked.hour >= 22;
      if (isOutsideClinicHours && mounted) {
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(Icons.warning_amber, color: Colors.orange.shade700),
                const SizedBox(width: 8),
                const Text('Outside Clinic Hours', style: TextStyle(fontSize: 16)),
              ],
            ),
            content: const Text('Clinic hours are 9:00 AM to 10:00 PM.\nThe selected time is outside clinic hours.'),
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
                child: const Text('Pick Another Time', style: TextStyle(color: AppColors.primary)),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() => _selectedTime = picked);
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade700),
                child: const Text('Continue Anyway', style: TextStyle(color: Colors.white)),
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
    setState(() => _isLoading = true);
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      String resolvedPatientId = widget.patientId;

      if (resolvedPatientId.isEmpty) {
        final existing = await FirebaseFirestore.instance
            .collection('patients')
            .where('doctorId', isEqualTo: uid)
            .where('name', isEqualTo: widget.patientName)
            .limit(1)
            .get();

        if (existing.docs.isNotEmpty) {
          resolvedPatientId = existing.docs.first.id;
        } else {
          final newPatient = await FirebaseFirestore.instance
              .collection('patients')
              .add({
            'name': widget.patientName,
            'age': '',
            'phone': '',
            'address': '',
            'allergies': '',
            'medicalHistory': '',
            'gender': 'Not specified',
            'patientType': 'New',
            'doctorId': uid,
            'createdAt': Timestamp.now(),
          });
          resolvedPatientId = newPatient.id;
        }
      }

      final appointmentDateTime = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      await FirebaseFirestore.instance.collection('appointments').add({
        'patientId': resolvedPatientId,
        'patientName': widget.patientName,
        'doctorId': uid,
        'appointmentDate': Timestamp.fromDate(appointmentDateTime),
        'reason': _reasonController.text.trim(),
        'notes': _reasonController.text.trim(),
        'status': 'scheduled',
        'bookedBy': 'doctor',
        'createdAt': Timestamp.now(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Appointment scheduled successfully!')),
        );
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => HomeScreen()),
              (route) => false,
        );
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text(
          'Schedule Appointment',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Patient Info Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.muted.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.softPrimary,
                          radius: 25,
                          child: Text(
                            widget.patientName[0].toUpperCase(),
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Selected Patient',
                                style: TextStyle(fontSize: 12, color: AppColors.muted),
                              ),
                              Text(
                                widget.patientName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.check_circle, color: Colors.green.shade700, size: 24),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Appointment Details Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.muted.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Appointment Details',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                        const Divider(),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: _selectDate,
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.calendar_today, color: AppColors.primary),
                                const SizedBox(width: 12),
                                Text(
                                  DateFormat('dd MMM yyyy').format(_selectedDate),
                                  style: const TextStyle(fontSize: 16),
                                ),
                                const Spacer(),
                                Icon(Icons.arrow_drop_down, color: AppColors.muted),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        GestureDetector(
                          onTap: _selectTime,
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.access_time, color: AppColors.primary),
                                const SizedBox(width: 12),
                                Text(
                                  _selectedTime.format(context),
                                  style: const TextStyle(fontSize: 16),
                                ),
                                const Spacer(),
                                Icon(Icons.arrow_drop_down, color: AppColors.muted),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _reasonController,
                          decoration: const InputDecoration(
                            labelText: 'Reason for visit',
                            hintText: 'e.g., Follow-up, Root canal, Cleaning',
                            border: OutlineInputBorder(),
                          ),
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _saveAppointment,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                        'Schedule Appointment',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  TextButton(
                    onPressed: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (context) => HomeScreen()),
                            (route) => false,
                      );
                    },
                    child: const Text('Skip for now'),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}