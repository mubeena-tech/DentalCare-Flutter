import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'home_screen.dart';

class ConsultationCompleteScreen extends StatefulWidget {
  final String patientId;
  final String patientName;
  final List<String> chiefComplaints;
  final List<String> diagnosis;
  final List<Map<String, String>> medications;
  final String advice;
  final List<String> investigations;
  final List<String> treatments;
  final List<String> affectedTeeth;
  final String additionalNotes;

  const ConsultationCompleteScreen({
    super.key,
    required this.patientId,
    required this.patientName,
    this.chiefComplaints = const [],
    this.diagnosis = const [],
    this.medications = const [],
    this.advice = '',
    this.investigations = const [],
    this.treatments = const [],
    this.affectedTeeth = const [],
    this.additionalNotes = '',
  });

  @override
  State<ConsultationCompleteScreen> createState() =>
      _ConsultationCompleteScreenState();
}

class _ConsultationCompleteScreenState
    extends State<ConsultationCompleteScreen> {
  int _selectedOption = 0;
  final TextEditingController _cashAmountController = TextEditingController();
  final TextEditingController _gpayAmountController = TextEditingController();
  final TextEditingController _bothCashController = TextEditingController();
  final TextEditingController _bothGpayController = TextEditingController();
  bool _isLoading = false;
  String _errorMessage = '';
  bool _hasScheduledAppointment = false;

  @override
  void dispose() {
    _cashAmountController.dispose();
    _gpayAmountController.dispose();
    _bothCashController.dispose();
    _bothGpayController.dispose();
    super.dispose();
  }

  Future<void> _showNewAppointmentDialog() async {
    DateTime tempDate = DateTime.now().add(const Duration(days: 7));
    TimeOfDay tempTime = TimeOfDay.now();
    TextEditingController tempReason = TextEditingController();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Schedule Next Appointment'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: tempDate,
                    firstDate: DateTime.now(),
                    lastDate:
                    DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) {
                    setDialogState(() => tempDate = picked);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today,
                          color: Colors.blue.shade700),
                      const SizedBox(width: 10),
                      Text(DateFormat('dd MMM yyyy').format(tempDate)),
                      const Spacer(),
                      Icon(Icons.arrow_drop_down,
                          color: Colors.grey.shade600),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: tempTime,
                  );
                  if (picked != null) {
                    setDialogState(() => tempTime = picked);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.access_time,
                          color: Colors.blue.shade700),
                      const SizedBox(width: 10),
                      Text(tempTime.format(context)),
                      const Spacer(),
                      Icon(Icons.arrow_drop_down,
                          color: Colors.grey.shade600),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: tempReason,
                decoration: const InputDecoration(
                  labelText: 'Reason for next visit',
                  hintText: 'e.g., Follow-up, Review',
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
                final uid = FirebaseAuth.instance.currentUser!.uid;
                final appointmentDateTime = DateTime(
                  tempDate.year,
                  tempDate.month,
                  tempDate.day,
                  tempTime.hour,
                  tempTime.minute,
                );
                await FirebaseFirestore.instance
                    .collection('appointments')
                    .add({
                  'patientId': widget.patientId,
                  'patientName': widget.patientName,
                  'doctorId': uid,
                  'appointmentDate':
                  Timestamp.fromDate(appointmentDateTime),
                  'reason': tempReason.text.trim(),
                  'status': 'scheduled',
                  'createdAt': Timestamp.now(),
                });
                if (mounted) {
                  setState(() => _hasScheduledAppointment = true);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('New appointment scheduled!')),
                  );
                }
              },
              style:
              ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text('Schedule',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _processPayment() async {
    setState(() => _errorMessage = '');

    double totalAmount = 0;
    String paymentDetails = '';
    String paymentMethod = '';

    if (_selectedOption == 0) {
      if (_cashAmountController.text.isEmpty) {
        setState(() => _errorMessage = 'Please enter amount');
        return;
      }
      totalAmount = double.tryParse(_cashAmountController.text) ?? 0;
      if (totalAmount == 0 && _cashAmountController.text != '0') {
        setState(() => _errorMessage = 'Invalid amount');
        return;
      }
      paymentDetails = 'Cash: ₹$totalAmount';
      paymentMethod = 'Cash';
    } else if (_selectedOption == 1) {
      if (_gpayAmountController.text.isEmpty) {
        setState(() => _errorMessage = 'Please enter amount');
        return;
      }
      totalAmount = double.tryParse(_gpayAmountController.text) ?? 0;
      if (totalAmount == 0 && _gpayAmountController.text != '0') {
        setState(() => _errorMessage = 'Invalid amount');
        return;
      }
      paymentDetails = 'GPay: ₹$totalAmount';
      paymentMethod = 'GPay';
    } else {
      if (_bothCashController.text.isEmpty &&
          _bothGpayController.text.isEmpty) {
        setState(() =>
        _errorMessage = 'Please enter at least one payment amount');
        return;
      }
      double cashAmount = double.tryParse(_bothCashController.text) ?? 0;
      double gpayAmount = double.tryParse(_bothGpayController.text) ?? 0;
      
      totalAmount = cashAmount + gpayAmount;
      if (totalAmount == 0 && (_bothCashController.text.isNotEmpty || _bothGpayController.text.isNotEmpty)) {
         // This check is a bit loose but helps
      }

      paymentDetails = 'Cash: ₹$cashAmount + GPay: ₹$gpayAmount';
      paymentMethod = 'Both';
    }

    setState(() => _isLoading = true);

    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final currentDate =
      DateFormat('yyyy-MM-dd').format(DateTime.now());

      // Save prescription
      final prescriptionRef = await FirebaseFirestore.instance
          .collection('prescriptions')
          .add({
        'patientId': widget.patientId,
        'patientName': widget.patientName,
        'doctorId': uid,
        'chiefComplaints': widget.chiefComplaints,
        'diagnosis': widget.diagnosis,
        'medications': widget.medications,
        'advice': widget.advice,
        'investigations': widget.investigations,
        'treatments': widget.treatments,
        'affectedTeeth': widget.affectedTeeth,
        'additionalNotes': widget.additionalNotes,
        'createdAt': Timestamp.now(),
      });

      // Save payment
      await FirebaseFirestore.instance.collection('payments').add({
        'patientId': widget.patientId,
        'patientName': widget.patientName,
        'doctorId': uid,
        'amount': totalAmount,
        'paymentDetails': paymentDetails,
        'paymentMethod': paymentMethod,
        'prescriptionId': prescriptionRef.id,
        'date': Timestamp.now(),
        'createdAt': Timestamp.now(),
      });

      // Save treatment WITH full prescription + bill
      await FirebaseFirestore.instance.collection('treatments').add({
        'patientId': widget.patientId,
        'patientName': widget.patientName,
        'doctorId': uid,
        'procedure': widget.treatments.isNotEmpty
            ? widget.treatments.join(', ')
            : (widget.diagnosis.isNotEmpty
                ? widget.diagnosis.join(', ')
                : 'Consultation'),
        'chiefComplaints': widget.chiefComplaints,
        'diagnosis': widget.diagnosis,
        'medications': widget.medications,
        'advice': widget.advice,
        'investigations': widget.investigations,
        'treatments': widget.treatments,
        'affectedTeeth': widget.affectedTeeth,
        'additionalNotes': widget.additionalNotes,
        'tooth': 'N/A',
        'notes': widget.advice,
        'cost': '₹${totalAmount.toStringAsFixed(0)}',
        'paymentMethod': paymentMethod,
        'paymentDetails': paymentDetails,
        'prescriptionId': prescriptionRef.id,
        'nextVisit': '',
        'date': currentDate,
        'createdAt': Timestamp.now(),
      });

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: const Text('Payment Successful! 🎉'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Patient: ${widget.patientName}'),
                Text(
                    'Total Amount: ₹${totalAmount.toStringAsFixed(0)}'),
                Text('Payment: $paymentDetails'),
                const SizedBox(height: 8),
                const Text('✓ Prescription saved',
                    style: TextStyle(color: Colors.green)),
                const Text('✓ Treatment record created',
                    style: TextStyle(color: Colors.green)),
                if (_hasScheduledAppointment)
                  const Text('✓ Next appointment scheduled',
                      style: TextStyle(color: Colors.green)),
              ],
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                        builder: (context) => HomeScreen()),
                        (route) => false,
                  );
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green),
                child: const Text('Complete',
                    style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      setState(() => _errorMessage = 'Error: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.blue.shade700,
        title: const Text(
          'Complete Consultation',
          style:
          TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Patient Info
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
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.blue.shade100,
                    radius: 30,
                    child: Text(
                      widget.patientName[0].toUpperCase(),
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Patient',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey)),
                        Text(
                          widget.patientName,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Prescription Summary
            if (widget.chiefComplaints.isNotEmpty ||
                widget.diagnosis.isNotEmpty ||
                widget.medications.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.receipt_long,
                            color: Colors.blue.shade700, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Prescription Summary',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade700,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                    if (widget.chiefComplaints.isNotEmpty)
                      _summaryRow('Complaints',
                          widget.chiefComplaints.join(', ')),
                    if (widget.diagnosis.isNotEmpty)
                      _summaryRow(
                          'Diagnosis', widget.diagnosis.join(', ')),
                    if (widget.medications.isNotEmpty)
                      _summaryRow('Medicines',
                          widget.medications.map((m) => m['medicine']).join(', ')),
                    if (widget.treatments.isNotEmpty)
                      _summaryRow('Treatments', widget.treatments.join(', ')),
                    if (widget.affectedTeeth.isNotEmpty)
                      _summaryRow('Teeth', widget.affectedTeeth.join(', ')),
                    if (widget.advice.isNotEmpty)
                      _summaryRow('Advice', widget.advice),
                    if (widget.investigations.isNotEmpty)
                      _summaryRow('Investigation',
                          widget.investigations.join(', ')),
                  ],
                ),
              ),

            const SizedBox(height: 16),

            // Schedule Next Appointment
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: _hasScheduledAppointment
                    ? null
                    : _showNewAppointmentDialog,
                icon: Icon(
                  _hasScheduledAppointment
                      ? Icons.check_circle
                      : Icons.calendar_today,
                  color: _hasScheduledAppointment
                      ? Colors.green
                      : Colors.blue.shade700,
                ),
                label: Text(
                  _hasScheduledAppointment
                      ? '✓ Appointment Scheduled'
                      : 'Schedule Next Appointment (Optional)',
                  style: TextStyle(
                    color: _hasScheduledAppointment
                        ? Colors.green
                        : Colors.blue.shade700,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: _hasScheduledAppointment
                        ? Colors.green
                        : Colors.blue.shade700,
                  ),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Payment Method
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
                  const Text(
                    'Payment Method',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  _buildPaymentOption(
                    index: 0,
                    title: 'Cash',
                    icon: Icons.currency_rupee,
                    color: Colors.green,
                    amountController: _cashAmountController,
                    hintText: 'Enter amount',
                  ),
                  _buildPaymentOption(
                    index: 1,
                    title: 'GPay / Online',
                    icon: Icons.qr_code_scanner,
                    color: Colors.blue,
                    amountController: _gpayAmountController,
                    hintText: 'Enter amount',
                  ),
                  _buildBothPaymentOption(),
                  if (_errorMessage.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(_errorMessage,
                          style: const TextStyle(color: Colors.red)),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Process Payment Button
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _processPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                  'Process Payment & Complete',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text('$label:',
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.grey,
                    fontSize: 13)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(fontSize: 13, color: Colors.black87)),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentOption({
    required int index,
    required String title,
    required IconData icon,
    required Color color,
    required TextEditingController amountController,
    required String hintText,
  }) {
    final isSelected = _selectedOption == index;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        border: Border.all(
          color: isSelected ? color : Colors.grey.shade300,
          width: isSelected ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          RadioListTile<int>(
            value: index,
            groupValue: _selectedOption,
            onChanged: (value) {
              setState(() {
                _selectedOption = value!;
                _cashAmountController.clear();
                _gpayAmountController.clear();
                _bothCashController.clear();
                _bothGpayController.clear();
              });
            },
            title: Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 8),
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            activeColor: color,
          ),
          if (isSelected)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: TextField(
                controller: amountController,
                decoration: InputDecoration(
                  hintText: hintText,
                  prefixIcon: const Icon(Icons.currency_rupee),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                keyboardType: TextInputType.number,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBothPaymentOption() {
    final isSelected = _selectedOption == 2;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        border: Border.all(
          color: isSelected ? Colors.purple : Colors.grey.shade300,
          width: isSelected ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          RadioListTile<int>(
            value: 2,
            groupValue: _selectedOption,
            onChanged: (value) {
              setState(() {
                _selectedOption = value!;
                _cashAmountController.clear();
                _gpayAmountController.clear();
              });
            },
            title: const Row(
              children: [
                Icon(Icons.compare_arrows, color: Colors.purple),
                SizedBox(width: 8),
                Text('Both (Cash + GPay)',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            activeColor: Colors.purple,
          ),
          if (isSelected)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _bothCashController,
                      decoration: InputDecoration(
                        hintText: 'Cash amount',
                        prefixIcon: const Icon(Icons.currency_rupee),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _bothGpayController,
                      decoration: InputDecoration(
                        hintText: 'GPay amount',
                        prefixIcon:
                        const Icon(Icons.qr_code_scanner),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}