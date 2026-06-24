import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../Utils/follow_up_helper.dart';
import 'consultation_complete_screen.dart';

class PrescriptionScreen extends StatefulWidget {
  final String patientId;
  final String patientName;

  const PrescriptionScreen({
    super.key,
    required this.patientId,
    required this.patientName,
  });

  @override
  State<PrescriptionScreen> createState() => _PrescriptionScreenState();
}

class _PrescriptionScreenState extends State<PrescriptionScreen> {
  final _chiefComplaintController = TextEditingController();
  final _adviceController = TextEditingController();
  bool _isLoading = false;
  bool _isSaved = false;

  // Chief complaint options
  final List<String> _chiefComplaints = [
    'Toothache',
    'Bleeding gums',
    'Tooth sensitivity',
    'Broken tooth',
    'Swollen gums',
    'Bad breath',
    'Jaw pain',
    'Tooth decay',
    'Missing tooth',
    'Other',
  ];

  // Diagnosis options
  final List<String> _diagnosisOptions = [
    'Dental caries',
    'Gum disease',
    'Tooth abscess',
    'Gingivitis',
    'Periodontitis',
    'Tooth fracture',
    'Dental sensitivity',
    'Oral ulcer',
    'Impacted tooth',
    'Other',
  ];

  // Treatment/Procedure options
  final List<String> _treatmentOptions = [
    'Root Canal Treatment (RCT)',
    'Scaling & Polishing (Cleaning)',
    'Tooth Extraction',
    'Dental Filling',
    'Crown/Cap',
    'Bridges',
    'Dentures',
    'Braces (Orthodontics)',
    'Veneers',
    'Teeth Whitening',
    'Implant',
    'Wisdom Tooth Removal',
    'Other',
  ];

  // Investigation options
  final List<String> _investigationOptions = [
    'Dental X-ray',
    'OPG X-ray',
    'CBCT Scan',
    'Blood test',
    'None required',
  ];

  // ✅ Tooth numbers (Universal numbering system)
  final List<int> _upperTeeth = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16];
  final List<int> _lowerTeeth = [17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32];

  Set<int> _selectedTeeth = {};

  List<String> _selectedComplaints = [];
  List<String> _selectedDiagnosis = [];
  List<String> _selectedTreatments = [];
  List<String> _selectedInvestigations = [];

  // Medication list
  List<Map<String, String>> _medications = [];
  final _medicineController = TextEditingController();
  final _dosageController = TextEditingController();
  final _durationController = TextEditingController();
  String _selectedTiming = 'Before Food';

  // For "Other" text fields
  String _otherComplaint = '';
  String _otherDiagnosis = '';
  String _otherTreatment = '';

  void _toggleTooth(int toothNumber) {
    setState(() {
      if (_selectedTeeth.contains(toothNumber)) {
        _selectedTeeth.remove(toothNumber);
      } else {
        _selectedTeeth.add(toothNumber);
      }
    });
  }

  void _clearAllTeeth() {
    setState(() {
      _selectedTeeth.clear();
    });
  }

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

  void _removeMedication(int index) {
    setState(() {
      _medications.removeAt(index);
    });
  }

  Future<void> _savePrescription() async {
    if (_isSaved) return; // ✅ prevent duplicate saves
    if (_selectedComplaints.isEmpty && _otherComplaint.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select at least one chief complaint')),
      );
      return;
    }

    final List<String> finalComplaints = List.from(_selectedComplaints);
    if (_otherComplaint.isNotEmpty) {
      finalComplaints.add(_otherComplaint);
    }

    final List<String> finalDiagnosis = List.from(_selectedDiagnosis);
    if (_otherDiagnosis.isNotEmpty) {
      finalDiagnosis.add(_otherDiagnosis);
    }

    final List<String> finalTreatments = List.from(_selectedTreatments);
    if (_otherTreatment.isNotEmpty) {
      finalTreatments.add(_otherTreatment);
    }

    setState(() => _isLoading = true);
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;

      await FirebaseFirestore.instance.collection('prescriptions').add({
        'patientId': widget.patientId,
        'patientName': widget.patientName,
        'doctorId': uid,
        'chiefComplaints': finalComplaints,
        'diagnosis': finalDiagnosis,
        'treatments': finalTreatments,
        'affectedTeeth': _selectedTeeth.toList(),
        'medications': _medications,
        'advice': _adviceController.text.trim(),
        'investigations': _selectedInvestigations,
        'additionalNotes': _chiefComplaintController.text.trim(),
        'createdAt': Timestamp.now(),
      });

      _isSaved = true; // ✅ mark as saved

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Prescription saved successfully!')),
        );

        await FollowUpHelper.showNextAppointmentDialog(
          context,
          widget.patientId,
          widget.patientName,
        );

        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void _completeConsultation() async {
    if (_isSaved) return;

    // Validate before proceeding
    if (_selectedComplaints.isEmpty && _otherComplaint.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select at least one chief complaint')),
      );
      return;
    }

    final List<String> finalComplaints = List.from(_selectedComplaints);
    if (_otherComplaint.isNotEmpty) finalComplaints.add(_otherComplaint);

    final List<String> finalDiagnosis = List.from(_selectedDiagnosis);
    if (_otherDiagnosis.isNotEmpty) finalDiagnosis.add(_otherDiagnosis);

    final List<String> finalTreatments = List.from(_selectedTreatments);
    if (_otherTreatment.isNotEmpty) finalTreatments.add(_otherTreatment);

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ConsultationCompleteScreen(
          patientId: widget.patientId,
          patientName: widget.patientName,
          chiefComplaints: finalComplaints,
          diagnosis: finalDiagnosis,
          treatments: finalTreatments,
          affectedTeeth:
              _selectedTeeth.toList().map((t) => t.toString()).toList(),
          medications: _medications,
          advice: _adviceController.text.trim(),
          investigations: _selectedInvestigations,
          additionalNotes: _chiefComplaintController.text.trim(),
        ),
      ),
    );
    if (result == true && mounted) {
      _isSaved = true;
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.blue.shade700,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'New Prescription',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            Text(
              widget.patientName,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _isLoading ? null : _savePrescription,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Chief Complaint Section
            _buildSectionCard(
              title: 'Chief Complaint',
              icon: Icons.sick,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _chiefComplaints.map((complaint) {
                      final isSelected = _selectedComplaints.contains(complaint);
                      return FilterChip(
                        label: Text(complaint),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedComplaints.add(complaint);
                            } else {
                              _selectedComplaints.remove(complaint);
                            }
                          });
                        },
                        backgroundColor: Colors.grey.shade200,
                        selectedColor: Colors.blue.shade100,
                        checkmarkColor: Colors.blue.shade700,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (value) {
                      setState(() {
                        _otherComplaint = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Other complaint (if any)',
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      prefixIcon: const Icon(Icons.edit_note, size: 18),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _chiefComplaintController,
                    decoration: InputDecoration(
                      hintText: 'Additional notes...',
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    maxLines: 2,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ✅ Tooth Selection Section
            _buildSectionCard(
              title: 'Affected Teeth',
              icon: Icons.content_cut,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Selected: ${_selectedTeeth.length} tooth${_selectedTeeth.length != 1 ? 's' : ''}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ],
                      ),
                      if (_selectedTeeth.isNotEmpty)
                        TextButton(
                          onPressed: _clearAllTeeth,
                          child: const Text('Clear All'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Upper Teeth
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'UPPER TEETH',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: Colors.blue,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _upperTeeth.map((tooth) {
                            final isSelected = _selectedTeeth.contains(tooth);
                            return GestureDetector(
                              onTap: () {
                                _toggleTooth(tooth);
                              },
                              behavior: HitTestBehavior.opaque,
                              child: Container(
                                width: 45,
                                height: 45,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? Colors.blue.shade700
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isSelected
                                        ? Colors.blue.shade700
                                        : Colors.grey.shade300,
                                    width: 2,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    tooth.toString(),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isSelected
                                          ? Colors.white
                                          : Colors.black87,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Lower Teeth
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'LOWER TEETH',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: Colors.green,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _lowerTeeth.map((tooth) {
                            final isSelected = _selectedTeeth.contains(tooth);
                            return GestureDetector(
                              onTap: () => _toggleTooth(tooth),
                              behavior: HitTestBehavior.opaque,
                              child: Container(
                                width: 45,
                                height: 45,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? Colors.green.shade700
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isSelected
                                        ? Colors.green.shade700
                                        : Colors.grey.shade300,
                                    width: 2,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    tooth.toString(),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isSelected
                                          ? Colors.white
                                          : Colors.black87,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  if (_selectedTeeth.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info, size: 16, color: Colors.blue),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Selected teeth: ${_selectedTeeth.toList().map((t) => t.toString()).join(', ')}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Diagnosis Section
            _buildSectionCard(
              title: 'Diagnosis',
              icon: Icons.search,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _diagnosisOptions.map((diagnosis) {
                      final isSelected = _selectedDiagnosis.contains(diagnosis);
                      return FilterChip(
                        label: Text(diagnosis),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedDiagnosis.add(diagnosis);
                            } else {
                              _selectedDiagnosis.remove(diagnosis);
                            }
                          });
                        },
                        backgroundColor: Colors.grey.shade200,
                        selectedColor: Colors.green.shade100,
                        checkmarkColor: Colors.green.shade700,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (value) {
                      setState(() {
                        _otherDiagnosis = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Other diagnosis (if any)',
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      prefixIcon: const Icon(Icons.edit_note, size: 18),
                    ),
                    maxLines: 2,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Treatment/Procedure Section
            _buildSectionCard(
              title: 'Treatment / Procedure',
              icon: Icons.medical_services,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _treatmentOptions.map((treatment) {
                      final isSelected = _selectedTreatments.contains(treatment);
                      return FilterChip(
                        label: Text(treatment),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedTreatments.add(treatment);
                            } else {
                              _selectedTreatments.remove(treatment);
                            }
                          });
                        },
                        backgroundColor: Colors.grey.shade200,
                        selectedColor: Colors.purple.shade100,
                        checkmarkColor: Colors.purple.shade700,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (value) {
                      setState(() {
                        _otherTreatment = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Other treatment (if any)',
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      prefixIcon: const Icon(Icons.edit_note, size: 18),
                    ),
                    maxLines: 2,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Investigation Section
            _buildSectionCard(
              title: 'Investigation',
              icon: Icons.biotech,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _investigationOptions.map((investigation) {
                  final isSelected = _selectedInvestigations.contains(investigation);
                  return FilterChip(
                    label: Text(investigation),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedInvestigations.add(investigation);
                        } else {
                          _selectedInvestigations.remove(investigation);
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

            // Medication Section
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
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      med['medicine'] ?? '',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Dosage: ${med['dosage']} • Duration: ${med['duration']}',
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: med['timing'] == 'Before Food'
                                            ? Colors.orange.shade100
                                            : Colors.green.shade100,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        med['timing'] ?? 'Before Food',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: med['timing'] == 'Before Food'
                                              ? Colors.orange.shade800
                                              : Colors.green.shade800,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete,
                                    color: Colors.red, size: 20),
                                onPressed: () => _removeMedication(index),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                  ],

                  TextField(
                    controller: _medicineController,
                    decoration: InputDecoration(
                      hintText: 'Medicine name',
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _dosageController,
                          decoration: InputDecoration(
                            hintText: 'Dosage (e.g. 1-0-1)',
                            filled: true,
                            fillColor: Colors.grey.shade100,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _durationController,
                          decoration: InputDecoration(
                            hintText: 'Duration (e.g. 5 days)',
                            filled: true,
                            fillColor: Colors.grey.shade100,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.restaurant, size: 18, color: Colors.grey),
                        const SizedBox(width: 8),
                        const Text(
                          'Take:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Radio(
                                      value: 'Before Food',
                                      groupValue: _selectedTiming,
                                      onChanged: (value) {
                                        setState(() {
                                          _selectedTiming = value!;
                                        });
                                      },
                                      activeColor: Colors.orange,
                                    ),
                                    const Text(
                                      'Before Food',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Row(
                                  children: [
                                    Radio(
                                      value: 'After Food',
                                      groupValue: _selectedTiming,
                                      onChanged: (value) {
                                        setState(() {
                                          _selectedTiming = value!;
                                        });
                                      },
                                      activeColor: Colors.green,
                                    ),
                                    const Text(
                                      'After Food',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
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
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.blue.shade700,
                        side: BorderSide(color: Colors.blue.shade700),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Advice Section
            _buildSectionCard(
              title: 'Advice',
              icon: Icons.tips_and_updates,
              child: TextField(
                controller: _adviceController,
                decoration: InputDecoration(
                  hintText: 'e.g. Eat soft food, avoid cold drinks, rest...',
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
                maxLines: 3,
              ),
            ),

            const SizedBox(height: 24),

            // Save Prescription Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _savePrescription,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade700,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                  'Save Prescription',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Complete Consultation Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _completeConsultation,
                icon: const Icon(Icons.check_circle),
                label: const Text(
                  'Complete Consultation & Payment',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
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
          Row(
            children: [
              Icon(icon, color: Colors.blue.shade700, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade700,
                ),
              ),
            ],
          ),
          const Divider(),
          child,
        ],
      ),
    );
  }
}