import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum PaymentMethod { gpay, cash, both }

class PrescriptionScreen extends StatefulWidget {
  final String? patientId;
  final String? patientName;

  const PrescriptionScreen({
    super.key,
    this.patientId,
    this.patientName,
  });

  @override
  State<PrescriptionScreen> createState() => _PrescriptionScreenState();
}

class _PrescriptionScreenState extends State<PrescriptionScreen> {
  final _chiefComplaintController = TextEditingController();
  final _adviceController = TextEditingController();
  bool _isLoading = false;
  bool _isSaved = false;

  String? _selectedPatientId;
  String? _selectedPatientName;
  List<Map<String, dynamic>> _allPatients = [];
  String _patientSearch = '';

  @override
  void initState() {
    super.initState();
    _selectedPatientId = widget.patientId;
    _selectedPatientName = widget.patientName;
    _loadPatients();
  }

  Future<void> _loadPatients() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final snapshot = await FirebaseFirestore.instance
        .collection('patients')
        .where('doctorId', isEqualTo: uid)
        .get();
    setState(() {
      _allPatients = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['name'] ?? '',
          'phone': data['phone'] ?? '',
        };
      }).toList();
    });
  }

  Future<void> _addNewPatientQuick(String name, String phone, String age, String gender) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final newPatient = await FirebaseFirestore.instance.collection('patients').add({
      'name': name,
      'phone': phone,
      'age': age,
      'gender': gender,
      'address': '',
      'allergies': '',
      'medicalHistory': '',
      'patientType': 'New',
      'doctorId': uid,
      'createdAt': Timestamp.now(),
    });
    setState(() {
      _selectedPatientId = newPatient.id;
      _selectedPatientName = name;
    });
  }

  void _showNewPatientDialog() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final ageCtrl = TextEditingController();
    String selectedGender = 'Not specified';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('New Patient'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Patient Name *')),
              const SizedBox(height: 8),
              TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone Number (optional)')),
              const SizedBox(height: 8),
              TextField(controller: ageCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Age')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: selectedGender,
                decoration: const InputDecoration(labelText: 'Gender'),
                items: ['Not specified', 'Male', 'Female', 'Other']
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: (value) => setDialogState(() => selectedGender = value ?? 'Not specified'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.pop(context);
                await _addNewPatientQuick(nameCtrl.text.trim(), phoneCtrl.text.trim(), ageCtrl.text.trim(), selectedGender);
              },
              child: const Text('Add & Select'),
            ),
          ],
        ),
      ),
    );
  }

  final List<String> _chiefComplaints = [
    'Toothache', 'Bleeding gums', 'Tooth sensitivity', 'Broken tooth',
    'Swollen gums', 'Bad breath', 'Jaw pain', 'Tooth decay',
    'Missing tooth', 'Other',
  ];

  final List<String> _diagnosisOptions = [
    'Dental caries', 'Gum disease', 'Tooth abscess', 'Gingivitis',
    'Periodontitis', 'Tooth fracture', 'Dental sensitivity',
    'Oral ulcer', 'Impacted tooth', 'Other',
  ];

  final List<String> _treatmentOptions = [
    'Root Canal Treatment (RCT)', 'Scaling & Polishing (Cleaning)',
    'Tooth Extraction', 'Dental Filling', 'Crown/Cap', 'Bridges',
    'Dentures', 'Braces (Orthodontics)', 'Veneers', 'Teeth Whitening',
    'Implant', 'Wisdom Tooth Removal', 'Other',
  ];

  final List<String> _investigationOptions = [
    'Dental X-ray', 'OPG X-ray', 'CBCT Scan', 'Blood test', 'None required',
  ];

  final List<int> _upperTeeth = [1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16];
  final List<int> _lowerTeeth = [17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32];

  Set<int> _selectedTeeth = {};
  List<String> _selectedComplaints = [];
  List<String> _selectedDiagnosis = [];
  List<String> _selectedTreatments = [];
  List<String> _selectedInvestigations = [];
  List<Map<String, String>> _medications = [];

  final _medicineController = TextEditingController();
  final _dosageController = TextEditingController();
  final _durationController = TextEditingController();
  String _selectedTiming = 'Before Food';
  String _otherComplaint = '';
  String _otherDiagnosis = '';
  String _otherTreatment = '';

  // ── Bill dialog state ──
  PaymentMethod? _selectedPaymentMethod;
  final _gpayController = TextEditingController();
  final _cashController = TextEditingController();
  final _billNotesController = TextEditingController();

  double get _billTotal {
    final gpay = double.tryParse(_gpayController.text) ?? 0;
    final cash = double.tryParse(_cashController.text) ?? 0;
    return gpay + cash;
  }

  void _toggleTooth(int toothNumber) {
    setState(() {
      if (_selectedTeeth.contains(toothNumber)) {
        _selectedTeeth.remove(toothNumber);
      } else {
        _selectedTeeth.add(toothNumber);
      }
    });
  }

  void _clearAllTeeth() => setState(() => _selectedTeeth.clear());

  void _addMedication() {
    if (_medicineController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter medicine name')),
      );
      return;
    }
    setState(() {
      _medications.add({
        'medicine': _medicineController.text.trim(),
        'dosage': _dosageController.text.trim(),
        'duration': _durationController.text.trim(),
        'timing': _selectedTiming,
      });
      _medicineController.clear();
      _dosageController.clear();
      _durationController.clear();
      _selectedTiming = 'Before Food';
    });
  }

  void _removeMedication(int index) => setState(() => _medications.removeAt(index));

  // ── Bill dialog: GPay / Cash / GPay+Cash + notes for receptionist ──
  // Returns a map with the bill breakdown + notes, or null if the doctor cancelled.
  Future<Map<String, dynamic>?> _showBillDialog() async {
    // reset each time it's opened fresh
    _selectedPaymentMethod = null;
    _gpayController.clear();
    _cashController.clear();
    _billNotesController.clear();

    return showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                  Icon(Icons.receipt_long, color: Colors.blue.shade700),
                  const SizedBox(width: 10),
                  const Text('Create Bill'),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Payment Method', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    RadioListTile<PaymentMethod>(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('GPay'),
                      value: PaymentMethod.gpay,
                      groupValue: _selectedPaymentMethod,
                      onChanged: (v) => setDialogState(() => _selectedPaymentMethod = v),
                    ),
                    RadioListTile<PaymentMethod>(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('Cash'),
                      value: PaymentMethod.cash,
                      groupValue: _selectedPaymentMethod,
                      onChanged: (v) => setDialogState(() => _selectedPaymentMethod = v),
                    ),
                    RadioListTile<PaymentMethod>(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('GPay + Cash'),
                      value: PaymentMethod.both,
                      groupValue: _selectedPaymentMethod,
                      onChanged: (v) => setDialogState(() => _selectedPaymentMethod = v),
                    ),
                    const SizedBox(height: 8),

                    if (_selectedPaymentMethod == PaymentMethod.gpay || _selectedPaymentMethod == PaymentMethod.both)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TextField(
                          controller: _gpayController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'GPay Amount',
                            prefixText: '₹ ',
                            filled: true,
                            fillColor: Colors.grey.shade100,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                          ),
                          onChanged: (_) => setDialogState(() {}),
                        ),
                      ),

                    if (_selectedPaymentMethod == PaymentMethod.cash || _selectedPaymentMethod == PaymentMethod.both)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TextField(
                          controller: _cashController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Cash Amount',
                            prefixText: '₹ ',
                            filled: true,
                            fillColor: Colors.grey.shade100,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                          ),
                          onChanged: (_) => setDialogState(() {}),
                        ),
                      ),

                    if (_selectedPaymentMethod != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(10)),
                        child: Text(
                          'Total: ₹${_billTotal.toStringAsFixed(2)}',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.blue.shade800),
                        ),
                      ),

                    const Text('Notes for Receptionist (optional)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _billNotesController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'Any instructions about the patient...',
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext), // returns null
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: (_selectedPaymentMethod == null || _billTotal <= 0)
                      ? null
                      : () {
                    Navigator.pop(dialogContext, {
                      'method': _selectedPaymentMethod.toString().split('.').last,
                      'gpayAmount': double.tryParse(_gpayController.text) ?? 0,
                      'cashAmount': double.tryParse(_cashController.text) ?? 0,
                      'totalAmount': _billTotal,
                      'notes': _billNotesController.text.trim(),
                    });
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade700),
                  child: const Text('Confirm', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ── MAIN ACTION: Bill → Save prescription → Ask appointment → Send to receptionist ──
  Future<void> _completeConsultation() async {
    if (_isSaved) return;
    if (_selectedComplaints.isEmpty && _otherComplaint.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one chief complaint')),
      );
      return;
    }

    // Step 0: Bill first — doctor picks GPay/Cash/Both, enters amount, optional notes
    final billData = await _showBillDialog();
    if (billData == null) return; // doctor cancelled
    if (!mounted) return;

    setState(() => _isLoading = true);

    final finalComplaints = [..._selectedComplaints, if (_otherComplaint.isNotEmpty) _otherComplaint];
    final finalDiagnosis = [..._selectedDiagnosis, if (_otherDiagnosis.isNotEmpty) _otherDiagnosis];
    final finalTreatments = [..._selectedTreatments, if (_otherTreatment.isNotEmpty) _otherTreatment];

    // Step 1: Save prescription (with bill attached)
    String prescriptionId = '';
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;

      // Get doctor name
      final doctorDoc = await FirebaseFirestore.instance.collection('doctors').doc(uid).get();
      final doctorName = doctorDoc.data()?['name'] ?? 'Doctor';

      final prescRef = await FirebaseFirestore.instance.collection('prescriptions').add({
        'patientId': _selectedPatientId,
        'patientName': _selectedPatientName,
        'doctorId': uid,
        'doctorName': doctorName,
        'chiefComplaints': finalComplaints,
        'diagnosis': finalDiagnosis,
        'treatments': finalTreatments,
        'affectedTeeth': _selectedTeeth.toList(),
        'medications': _medications,
        'advice': _adviceController.text.trim(),
        'investigations': _selectedInvestigations,
        'additionalNotes': _chiefComplaintController.text.trim(),
        'bill': billData,
        'appointmentStatus': null,
        'createdAt': Timestamp.now(),
      });
      prescriptionId = prescRef.id;
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving prescription: $e')),
        );
      }
      return;
    }

    setState(() => _isLoading = false);
    if (!mounted) return;

    // Step 2: Ask about future appointment
    final wantsAppointment = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.calendar_today, color: Colors.blue.shade700),
            const SizedBox(width: 10),
            const Text('Next Appointment?'),
          ],
        ),
        content: Text(
          'Does $_selectedPatientName have a future appointment?',
          style: const TextStyle(fontSize: 14),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context, false),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.grey.shade400),
            child: const Text('No', style: TextStyle(color: Colors.white)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade700),
            child: const Text('Yes, Schedule', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (!mounted) return;

    // Step 3a: Yes → open scheduler
    if (wantsAppointment == true) {
      await _showScheduleAppointmentDialog();
      if (!mounted) return;
    }
    // Step 3b: No → mark as done, but still offer to add an appointment anyway
    else if (wantsAppointment == false) {
      if (prescriptionId.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('prescriptions')
            .doc(prescriptionId)
            .update({'appointmentStatus': 'done'});
      }
      if (!mounted) return;

      final addAnyway = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Marked as Done'),
          content: const Text('Would you like to add a new appointment for this patient anyway?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('No, Finish'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade700),
              child: const Text('Yes, Add Appointment', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
      if (addAnyway == true) {
        if (!mounted) return;
        await _showScheduleAppointmentDialog();
      }
      if (!mounted) return;
    }

    // Step 4: Send to receptionist (bill + notes included)
    await _sendToReceptionist(prescriptionId, finalComplaints, finalDiagnosis, finalTreatments, billData);
  }

  Future<void> _sendToReceptionist(
      String prescriptionId,
      List<String> complaints,
      List<String> diagnosis,
      List<String> treatments,
      Map<String, dynamic> billData,
      ) async {
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;

      // Get doctor name
      final doctorDoc = await FirebaseFirestore.instance.collection('doctors').doc(uid).get();
      final doctorName = doctorDoc.data()?['name'] ?? 'Doctor';

      // Find receptionist for this doctor
      final receptionists = await FirebaseFirestore.instance
          .collection('receptionists')
          .where('doctorId', isEqualTo: uid)
          .get();

      // Save pending payment task for receptionist
      await FirebaseFirestore.instance.collection('receptionist_tasks').add({
        'patientId': _selectedPatientId,
        'patientName': _selectedPatientName,
        'doctorId': uid,
        'doctorName': doctorName,
        'prescriptionId': prescriptionId,
        'chiefComplaints': complaints,
        'diagnosis': diagnosis,
        'treatments': treatments,
        'medications': _medications,
        'advice': _adviceController.text.trim(),
        'bill': billData,
        'receptionistNotes': billData['notes'],
        'status': 'pending',
        'createdAt': Timestamp.now(),
        'receptionistCount': receptionists.docs.length,
      });

      _isSaved = true;

      if (mounted) {
        // Show success dialog
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 28),
                const SizedBox(width: 10),
                const Text('Sent to Receptionist!'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Patient: $_selectedPatientName'),
                const SizedBox(height: 8),
                Text('Bill Total: ₹${(billData['totalAmount'] as num).toStringAsFixed(2)}'),
                const SizedBox(height: 8),
                const Text('✓ Prescription saved', style: TextStyle(color: Colors.green)),
                const Text('✓ Bill & payment task sent to receptionist', style: TextStyle(color: Colors.green)),
              ],
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context, true);
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                child: const Text('Done', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sending to receptionist: $e')),
        );
      }
    }
  }

  Future<void> _showScheduleAppointmentDialog() async {
    DateTime tempDate = DateTime.now().add(const Duration(days: 7));
    TimeOfDay tempTime = TimeOfDay.now();
    TextEditingController tempReason = TextEditingController();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Schedule Next Appointment'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.person, color: Colors.blue.shade700),
                    const SizedBox(width: 10),
                    Text(_selectedPatientName ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: dialogContext,
                    initialDate: tempDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) setDialogState(() => tempDate = picked);
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today, color: Colors.blue.shade700),
                      const SizedBox(width: 10),
                      Text('${tempDate.day}/${tempDate.month}/${tempDate.year}'),
                      const Spacer(),
                      Icon(Icons.arrow_drop_down, color: Colors.grey.shade600),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () async {
                  final picked = await showTimePicker(context: dialogContext, initialTime: tempTime);
                  if (picked != null) setDialogState(() => tempTime = picked);
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)),
                  child: Row(
                    children: [
                      Icon(Icons.access_time, color: Colors.blue.shade700),
                      const SizedBox(width: 10),
                      Text(tempTime.format(dialogContext)),
                      const Spacer(),
                      Icon(Icons.arrow_drop_down, color: Colors.grey.shade600),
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
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Skip'),
            ),
            ElevatedButton(
              onPressed: () async {
                final uid = FirebaseAuth.instance.currentUser!.uid;
                final appointmentDateTime = DateTime(
                  tempDate.year, tempDate.month, tempDate.day,
                  tempTime.hour, tempTime.minute,
                );
                await FirebaseFirestore.instance.collection('appointments').add({
                  'patientId': _selectedPatientId,
                  'patientName': _selectedPatientName,
                  'doctorId': uid,
                  'appointmentDate': Timestamp.fromDate(appointmentDateTime),
                  'reason': tempReason.text.trim(),
                  'status': 'scheduled',
                  'bookedBy': 'doctor',
                  'createdAt': Timestamp.now(),
                });
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Appointment scheduled!'), backgroundColor: Colors.green),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text('Schedule', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToothButton(int tooth, bool isSelected, Color selectedColor) {
    return GestureDetector(
      onTap: () => _toggleTooth(tooth),
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: isSelected ? selectedColor : Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: isSelected ? selectedColor : Colors.grey.shade300, width: 2),
        ),
        child: Center(
          child: Text(
            tooth.toString(),
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: isSelected ? Colors.white : Colors.black87),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasPatient = _selectedPatientId != null && _selectedPatientId!.isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.blue.shade700,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('New Prescription', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            if (hasPatient)
              Text(_selectedPatientName ?? '', style: const TextStyle(color: Colors.white70, fontSize: 12), overflow: TextOverflow.ellipsis),
          ],
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Patient Selector
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.grey.withAlpha(25), blurRadius: 8, offset: const Offset(0, 4))],
              ),
              child: hasPatient
                  ? Row(
                children: [
                  CircleAvatar(backgroundColor: Colors.blue.shade100, child: Icon(Icons.person, color: Colors.blue.shade700)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(_selectedPatientName ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                  TextButton(
                    onPressed: () => setState(() { _selectedPatientId = null; _selectedPatientName = null; }),
                    child: const Text('Change'),
                  ),
                ],
              )
                  : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [Icon(Icons.person_add, color: Colors.blue.shade700), const SizedBox(width: 8), const Text('Select Patient', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))]),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (value) => setState(() => _patientSearch = value.toLowerCase()),
                    decoration: InputDecoration(hintText: 'Search patients...', prefixIcon: const Icon(Icons.search), filled: true, fillColor: Colors.grey.shade100, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none)),
                  ),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 220),
                    child: ListView(
                      shrinkWrap: true,
                      children: _allPatients
                          .where((p) => p['name'].toString().toLowerCase().contains(_patientSearch))
                          .map((p) => ListTile(
                        leading: CircleAvatar(backgroundColor: Colors.blue.shade100, child: Text(p['name'].toString().isNotEmpty ? p['name'][0].toUpperCase() : '?', style: TextStyle(color: Colors.blue.shade700))),
                        title: Text(p['name']),
                        subtitle: Text(p['phone'].toString().isEmpty ? 'No phone' : p['phone']),
                        onTap: () => setState(() { _selectedPatientId = p['id']; _selectedPatientName = p['name']; }),
                      ))
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _showNewPatientDialog,
                      icon: const Icon(Icons.person_add_alt),
                      label: const Text('New Patient'),
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.blue.shade700, side: BorderSide(color: Colors.blue.shade700), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            if (!hasPatient)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.orange.shade200)),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange.shade700),
                    const SizedBox(width: 10),
                    Expanded(child: Text('Please select a patient to start the prescription.', style: TextStyle(color: Colors.orange.shade800))),
                  ],
                ),
              ),

            if (hasPatient) ...[
              // Chief Complaint
              _buildSectionCard(
                title: 'Chief Complaint',
                icon: Icons.sick,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6, runSpacing: 6,
                      children: _chiefComplaints.map((complaint) {
                        final isSelected = _selectedComplaints.contains(complaint);
                        return FilterChip(
                          label: Text(complaint, style: const TextStyle(fontSize: 12)),
                          selected: isSelected,
                          onSelected: (selected) => setState(() => selected ? _selectedComplaints.add(complaint) : _selectedComplaints.remove(complaint)),
                          backgroundColor: Colors.grey.shade200,
                          selectedColor: Colors.blue.shade100,
                          checkmarkColor: Colors.blue.shade700,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (value) => setState(() => _otherComplaint = value),
                      decoration: InputDecoration(hintText: 'Other complaint (if any)', filled: true, fillColor: Colors.grey.shade100, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none), prefixIcon: const Icon(Icons.edit_note, size: 18)),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _chiefComplaintController,
                      decoration: InputDecoration(hintText: 'Additional notes...', filled: true, fillColor: Colors.grey.shade100, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none)),
                      maxLines: 2,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Affected Teeth
              _buildSectionCard(
                title: 'Affected Teeth',
                icon: Icons.content_cut,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Selected: ${_selectedTeeth.length} tooth${_selectedTeeth.length != 1 ? 's' : ''}', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade700, fontSize: 13)),
                        if (_selectedTeeth.isNotEmpty) TextButton(onPressed: _clearAllTeeth, child: const Text('Clear All')),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12)),
                      child: Column(children: [
                        const Text('UPPER TEETH', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blue)),
                        const SizedBox(height: 8),
                        Wrap(spacing: 4, runSpacing: 4, children: _upperTeeth.map((t) => _buildToothButton(t, _selectedTeeth.contains(t), Colors.blue.shade700)).toList()),
                      ]),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12)),
                      child: Column(children: [
                        const Text('LOWER TEETH', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.green)),
                        const SizedBox(height: 8),
                        Wrap(spacing: 4, runSpacing: 4, children: _lowerTeeth.map((t) => _buildToothButton(t, _selectedTeeth.contains(t), Colors.green.shade700)).toList()),
                      ]),
                    ),
                    if (_selectedTeeth.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.info, size: 16, color: Colors.blue),
                              const SizedBox(width: 8),
                              Expanded(child: Text('Selected teeth: ${(_selectedTeeth.toList()..sort()).join(', ')}', style: const TextStyle(fontSize: 12))),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Diagnosis
              _buildSectionCard(
                title: 'Diagnosis',
                icon: Icons.search,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6, runSpacing: 6,
                      children: _diagnosisOptions.map((diagnosis) {
                        final isSelected = _selectedDiagnosis.contains(diagnosis);
                        return FilterChip(
                          label: Text(diagnosis, style: const TextStyle(fontSize: 12)),
                          selected: isSelected,
                          onSelected: (selected) => setState(() => selected ? _selectedDiagnosis.add(diagnosis) : _selectedDiagnosis.remove(diagnosis)),
                          backgroundColor: Colors.grey.shade200,
                          selectedColor: Colors.green.shade100,
                          checkmarkColor: Colors.green.shade700,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (value) => setState(() => _otherDiagnosis = value),
                      decoration: InputDecoration(hintText: 'Other diagnosis (if any)', filled: true, fillColor: Colors.grey.shade100, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none), prefixIcon: const Icon(Icons.edit_note, size: 18)),
                      maxLines: 2,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Treatment
              _buildSectionCard(
                title: 'Treatment / Procedure',
                icon: Icons.medical_services,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6, runSpacing: 6,
                      children: _treatmentOptions.map((treatment) {
                        final isSelected = _selectedTreatments.contains(treatment);
                        return FilterChip(
                          label: Text(treatment, style: const TextStyle(fontSize: 12)),
                          selected: isSelected,
                          onSelected: (selected) => setState(() => selected ? _selectedTreatments.add(treatment) : _selectedTreatments.remove(treatment)),
                          backgroundColor: Colors.grey.shade200,
                          selectedColor: Colors.purple.shade100,
                          checkmarkColor: Colors.purple.shade700,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (value) => setState(() => _otherTreatment = value),
                      decoration: InputDecoration(hintText: 'Other treatment (if any)', filled: true, fillColor: Colors.grey.shade100, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none), prefixIcon: const Icon(Icons.edit_note, size: 18)),
                      maxLines: 2,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Investigation
              _buildSectionCard(
                title: 'Investigation',
                icon: Icons.biotech,
                child: Wrap(
                  spacing: 6, runSpacing: 6,
                  children: _investigationOptions.map((investigation) {
                    final isSelected = _selectedInvestigations.contains(investigation);
                    return FilterChip(
                      label: Text(investigation, style: const TextStyle(fontSize: 12)),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          if (investigation == 'None required') {
                            if (selected) { _selectedInvestigations.clear(); _selectedInvestigations.add('None required'); }
                            else { _selectedInvestigations.remove('None required'); }
                          } else {
                            _selectedInvestigations.remove('None required');
                            selected ? _selectedInvestigations.add(investigation) : _selectedInvestigations.remove(investigation);
                          }
                        });
                      },
                      backgroundColor: Colors.grey.shade200,
                      selectedColor: Colors.orange.shade100,
                      checkmarkColor: Colors.orange.shade700,
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 16),

              // Medication
              _buildSectionCard(
                title: 'Medication',
                icon: Icons.medication,
                child: Column(
                  children: [
                    if (_medications.isNotEmpty) ...[
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _medications.length,
                        itemBuilder: (context, index) {
                          final med = _medications[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(10)),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(med['medicine'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                      const SizedBox(height: 4),
                                      Text('Dosage: ${med['dosage']}', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                                      Text('Duration: ${med['duration']}', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                                      const SizedBox(height: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(color: med['timing'] == 'Before Food' ? Colors.orange.shade100 : Colors.green.shade100, borderRadius: BorderRadius.circular(12)),
                                        child: Text(med['timing'] ?? 'Before Food', style: TextStyle(fontSize: 11, color: med['timing'] == 'Before Food' ? Colors.orange.shade800 : Colors.green.shade800, fontWeight: FontWeight.w500)),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(icon: const Icon(Icons.delete, color: Colors.red, size: 20), onPressed: () => _removeMedication(index)),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(controller: _medicineController, decoration: InputDecoration(hintText: 'Medicine name', filled: true, fillColor: Colors.grey.shade100, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none))),
                    const SizedBox(height: 8),
                    TextField(controller: _dosageController, decoration: InputDecoration(hintText: 'Dosage (e.g. 1-0-1)', filled: true, fillColor: Colors.grey.shade100, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none))),
                    const SizedBox(height: 8),
                    TextField(controller: _durationController, decoration: InputDecoration(hintText: 'Duration (e.g. 5 days)', filled: true, fillColor: Colors.grey.shade100, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none))),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [const Icon(Icons.restaurant, size: 18, color: Colors.grey), const SizedBox(width: 8), const Text('Take:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500))]),
                          Row(
                            children: [
                              Flexible(child: Row(mainAxisSize: MainAxisSize.min, children: [Radio(value: 'Before Food', groupValue: _selectedTiming, onChanged: (value) => setState(() => _selectedTiming = value!), activeColor: Colors.orange), const Flexible(child: Text('Before Food', style: TextStyle(fontSize: 12)))])),
                              Flexible(child: Row(mainAxisSize: MainAxisSize.min, children: [Radio(value: 'After Food', groupValue: _selectedTiming, onChanged: (value) => setState(() => _selectedTiming = value!), activeColor: Colors.green), const Flexible(child: Text('After Food', style: TextStyle(fontSize: 12)))])),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _addMedication,
                        icon: const Icon(Icons.add),
                        label: const Text('Add Medicine'),
                        style: OutlinedButton.styleFrom(foregroundColor: Colors.blue.shade700, side: BorderSide(color: Colors.blue.shade700), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Advice
              _buildSectionCard(
                title: 'Advice',
                icon: Icons.tips_and_updates,
                child: TextField(
                  controller: _adviceController,
                  decoration: InputDecoration(hintText: 'e.g. Eat soft food, avoid cold drinks, rest...', filled: true, fillColor: Colors.grey.shade100, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none)),
                  maxLines: 3,
                ),
              ),

              const SizedBox(height: 24),

              // Send to Receptionist Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _completeConsultation,
                  icon: _isLoading ? const SizedBox.shrink() : const Icon(Icons.send, color: Colors.white),
                  label: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Send to Receptionist', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({required String title, required IconData icon, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.withAlpha(25), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [Icon(icon, color: Colors.blue.shade700, size: 20), const SizedBox(width: 8), Expanded(child: Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.blue.shade700)))]),
          const Divider(),
          child,
        ],
      ),
    );
  }
}