import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../Theme/app_theme.dart';

class VisitHistoryScreen extends StatefulWidget {
  final String patientId;
  final String patientName;

  const VisitHistoryScreen({
    super.key,
    required this.patientId,
    required this.patientName,
  });

  @override
  State<VisitHistoryScreen> createState() => _VisitHistoryScreenState();
}

class _VisitHistoryScreenState extends State<VisitHistoryScreen> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        // FIX: ellipsis on long patient names
        title: Text(
          'History - ${widget.patientName}',
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold),
          overflow: TextOverflow.ellipsis,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: _buildSimpleTab('Prescriptions', 0)),
                Expanded(child: _buildSimpleTab('Treatments', 1)),
              ],
            ),
          ),
        ),
      ),
      body: IndexedStack(
        index: _selectedTab,
        children: [
          _buildPrescriptionsContent(),
          _buildTreatmentsContent(),
        ],
      ),
    );
  }

  Widget _buildSimpleTab(String title, int index) {
    final isSelected = _selectedTab == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? Colors.white : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white70,
            fontWeight:
            isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildPrescriptionsContent() {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return StreamBuilder<QuerySnapshot>(
      key: ValueKey('prescriptions_${widget.patientId}'),
      stream: FirebaseFirestore.instance
          .collection('prescriptions')
          .where('patientId', isEqualTo: widget.patientId)
          .where('doctorId', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline,
                    size: 48, color: AppColors.muted),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text('Error: ${snapshot.error}',
                      textAlign: TextAlign.center),
                ),
              ],
            ),
          );
        }

        final prescriptions = snapshot.data?.docs ?? [];
        if (prescriptions.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.medical_services,
                    size: 48, color: AppColors.muted),
                SizedBox(height: 16),
                Text('No prescriptions found'),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: prescriptions.length,
          itemBuilder: (context, index) {
            final doc = prescriptions[index];
            final data = doc.data() as Map<String, dynamic>;
            final createdAt =
                (data['createdAt'] as Timestamp?)?.toDate() ??
                    DateTime.now();
            return _buildPrescriptionItem(data, createdAt);
          },
        );
      },
    );
  }

  Widget _buildPrescriptionItem(
      Map<String, dynamic> data, DateTime createdAt) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColors.muted.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.softPrimary,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.description,
                    color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                // FIX: Expanded so date doesn't overflow
                Expanded(
                  child: Text(
                    'Prescription - ${DateFormat('dd MMM yyyy').format(createdAt)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildComplaintsSection(data),
                const SizedBox(height: 8),
                _buildAffectedTeethSection(data),
                const SizedBox(height: 8),
                _buildDiagnosisSection(data),
                const SizedBox(height: 8),
                _buildMedicationsSection(data),
                const SizedBox(height: 8),
                _buildAdviceSection(data),
                const SizedBox(height: 8),
                _buildInvestigationsSection(data),
                const Divider(),
                // FIX: date split into 2 lines
                Text(
                  DateFormat('dd MMM yyyy').format(createdAt),
                  style: TextStyle(
                      color: AppColors.muted, fontSize: 11),
                ),
                Text(
                  DateFormat('hh:mm a').format(createdAt),
                  style: TextStyle(
                      color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAffectedTeethSection(Map<String, dynamic> data) {
    final teeth = data['affectedTeeth'];
    if (teeth == null || teeth.isEmpty) return const SizedBox.shrink();

    final list = (teeth as List).map((t) => t.toString()).toList()
      ..sort((a, b) => int.parse(a).compareTo(int.parse(b)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Affected Teeth:',
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: list.map((tooth) {
            final toothNum = int.tryParse(tooth) ?? 0;
            final isUpper = toothNum >= 1 && toothNum <= 16;
            return Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: isUpper
                    ? AppColors.softPrimary
                    : Colors.green.shade100,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: isUpper
                      ? AppColors.midPrimary
                      : Colors.green.shade400,
                ),
              ),
              child: Center(
                child: Text(
                  tooth,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                    color: isUpper
                        ? AppColors.primary
                        : Colors.green.shade700,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 4),
        Text(
          '${list.length} ${list.length == 1 ? 'tooth' : 'teeth'} affected',
          style:
          TextStyle(fontSize: 11, color: AppColors.background0),
        ),
      ],
    );
  }

  Widget _buildComplaintsSection(Map<String, dynamic> data) {
    final complaints = data['chiefComplaints'];
    if (complaints == null || complaints.isEmpty)
      return const SizedBox.shrink();
    final list =
    complaints is List ? complaints.cast<String>() : <String>[];
    if (list.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Chief Complaints:',
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 4),
        ...list.map((c) => Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 2),
          child: Text('• $c',
              style: const TextStyle(fontSize: 12)),
        )),
      ],
    );
  }

  Widget _buildDiagnosisSection(Map<String, dynamic> data) {
    final diagnosis = data['diagnosis'];
    if (diagnosis == null || diagnosis.isEmpty)
      return const SizedBox.shrink();
    final list =
    diagnosis is List ? diagnosis.cast<String>() : <String>[];
    if (list.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Diagnosis:',
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 4),
        ...list.map((d) => Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 2),
          child: Text('• $d',
              style: const TextStyle(fontSize: 12)),
        )),
      ],
    );
  }

  Widget _buildMedicationsSection(Map<String, dynamic> data) {
    final medications = data['medications'];
    if (medications == null || medications.isEmpty)
      return const SizedBox.shrink();
    final list = medications is List ? medications : [];
    if (list.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Medications:',
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 4),
        ...list.map((med) => Container(
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.softPrimary,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('💊 ${med['medicine']}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12)),
              Text('Dosage: ${med['dosage']}',
                  style: const TextStyle(fontSize: 11)),
              Text('Duration: ${med['duration']}',
                  style: const TextStyle(fontSize: 11)),
              Text(
                  'Take: ${med['timing'] ?? 'Before Food'}',
                  style: const TextStyle(fontSize: 11)),
            ],
          ),
        )),
      ],
    );
  }

  Widget _buildAdviceSection(Map<String, dynamic> data) {
    final advice = data['advice'];
    if (advice == null || advice.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Advice:',
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Text(advice,
              style: const TextStyle(fontSize: 12)),
        ),
      ],
    );
  }

  Widget _buildInvestigationsSection(Map<String, dynamic> data) {
    final investigations = data['investigations'];
    if (investigations == null || investigations.isEmpty)
      return const SizedBox.shrink();
    final list = investigations is List
        ? investigations.cast<String>()
        : <String>[];
    if (list.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Investigations:',
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 4),
        ...list.map((i) => Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 2),
          child: Text('• $i',
              style: const TextStyle(fontSize: 12)),
        )),
      ],
    );
  }

  Widget _buildTreatmentsContent() {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return StreamBuilder<QuerySnapshot>(
      key: ValueKey('treatments_${widget.patientId}'),
      stream: FirebaseFirestore.instance
          .collection('treatments')
          .where('patientId', isEqualTo: widget.patientId)
          .where('doctorId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline,
                    size: 48, color: AppColors.muted),
                const SizedBox(height: 16),
                Padding(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 24),
                  child: Text('Error: ${snapshot.error}',
                      textAlign: TextAlign.center),
                ),
              ],
            ),
          );
        }

        final treatments = snapshot.data?.docs ?? [];
        if (treatments.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.medical_services,
                    size: 48, color: AppColors.muted),
                SizedBox(height: 16),
                Text('No treatments found'),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: treatments.length,
          itemBuilder: (context, index) {
            final doc = treatments[index];
            final data = doc.data() as Map<String, dynamic>;
            return _buildTreatmentItem(data);
          },
        );
      },
    );
  }

  Widget _buildTreatmentItem(Map<String, dynamic> data) {
    final amount = data['cost'] ?? '₹0';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColors.muted.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      // FIX: replaced ListTile (causes trailing overflow) with custom Row
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: Colors.green.shade100,
              child: const Icon(Icons.medical_services,
                  color: Colors.green),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data['procedure'] ?? 'Treatment',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text('Date: ${data['date'] ?? ''}',
                      style: TextStyle(
                          fontSize: 12,
                          color: AppColors.muted)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      amount,
                      style: TextStyle(
                        color: Colors.green.shade700,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => _showTreatmentDetails(data),
              child: const Icon(Icons.chevron_right,
                  color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  void _showTreatmentDetails(Map<String, dynamic> treatment) {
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

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.receipt_long, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Treatment Details',
                style: TextStyle(fontSize: 16)),
          ],
        ),
        // FIX: constrain dialog width for small screens
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detailRow(
                    'Procedure', treatment['procedure'] ?? 'N/A'),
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
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted)),
                  const SizedBox(height: 4),
                  ...medications.map((med) {
                    final m = med as Map<String, dynamic>;
                    return Text(
                        '• ${m['medicine']} (${m['dosage']})',
                        style: const TextStyle(fontSize: 13));
                  }),
                ],
                if (advice.isNotEmpty) ...[
                  const Divider(),
                  _detailRow('Advice', advice),
                ],
                if (investigations.isNotEmpty) ...[
                  const Divider(),
                  _detailRow(
                      'Investigation', investigations.join(', ')),
                ],
                const Divider(),
                _detailRow('Cost', treatment['cost'] ?? '₹0'),
                _detailRow('Payment', paymentMethod),
              ],
            ),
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

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 85,
            child: Text('$label:',
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                    fontSize: 13)),
          ),
          // FIX: Expanded so long values wrap instead of overflow
          Expanded(
            child: Text(value,
                style: const TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }
}