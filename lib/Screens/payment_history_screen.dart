import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../Theme/app_theme.dart';

class PaymentHistoryScreen extends StatefulWidget {
  // FIX: accept optional doctorId so receptionist can view doctor's payments
  final String? doctorId;
  const PaymentHistoryScreen({super.key, this.doctorId});

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  String _searchQuery = '';
  String _filterType = 'All';
  String _timeFilter = 'Overall';

  final List<String> _timeFilters = [
    'Overall',
    'Today',
    'Yesterday',
    'Weekly',
    'Monthly'
  ];

  bool _isInTimeRange(DateTime date) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);

    switch (_timeFilter) {
      case 'Today':
        return date.isAfter(todayStart.subtract(const Duration(seconds: 1))) &&
            date.isBefore(todayEnd.add(const Duration(seconds: 1)));
      case 'Yesterday':
        final yStart = todayStart.subtract(const Duration(days: 1));
        final yEnd =
        DateTime(yStart.year, yStart.month, yStart.day, 23, 59, 59);
        return date.isAfter(yStart.subtract(const Duration(seconds: 1))) &&
            date.isBefore(yEnd.add(const Duration(seconds: 1)));
      case 'Weekly':
        final weekStart =
        todayStart.subtract(Duration(days: now.weekday - 1));
        return date.isAfter(weekStart.subtract(const Duration(seconds: 1)));
      case 'Monthly':
        final monthStart = DateTime(now.year, now.month, 1);
        return date.isAfter(monthStart.subtract(const Duration(seconds: 1)));
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    // FIX: use passed doctorId if available, otherwise fall back to current user
    final uid = widget.doctorId ?? FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text(
          'Payment History',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(110),
          child: Column(
            children: [
              // Search + filter row
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (value) =>
                            setState(() => _searchQuery = value.toLowerCase()),
                        decoration: InputDecoration(
                          hintText: 'Search patient...',
                          hintStyle: const TextStyle(color: Colors.white70),
                          prefixIcon:
                          const Icon(Icons.search, color: Colors.white70),
                          filled: true,
                          fillColor: Colors.white.withOpacity(0.2),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 12),
                        ),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _filterType,
                          icon: const Icon(Icons.filter_list,
                              color: Colors.white),
                          dropdownColor: AppColors.primary,
                          items: ['All', 'Cash', 'Online']
                              .map((e) => DropdownMenuItem(
                            value: e,
                            child: Text(e,
                                style: const TextStyle(
                                    color: Colors.white)),
                          ))
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _filterType = value!),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Time filter tabs
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _timeFilters.map((filter) {
                      final isSelected = _timeFilter == filter;
                      return GestureDetector(
                        onTap: () => setState(() => _timeFilter = filter),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Colors.white
                                : Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            filter,
                            style: TextStyle(
                              color: isSelected
                                  ? AppColors.primary
                                  : Colors.white,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        // FIX: query by correct doctorId (works for both doctor and receptionist)
        // FIX: only show status == 'paid' to exclude pending tasks accidentally saved
        stream: FirebaseFirestore.instance
            .collection('payments')
            .where('doctorId', isEqualTo: uid)
            .where('status', isEqualTo: 'paid')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            final err = snapshot.error.toString();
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
                        'Setting up database index...\nThis takes about 1-2 minutes.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Check Android Studio debug console for a Firebase link and click it.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 13, color: AppColors.muted),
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

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.payment, size: 64, color: AppColors.muted),
                  SizedBox(height: 16),
                  Text('No payment records found'),
                ],
              ),
            );
          }

          final allPayments = snapshot.data!.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;

            // FIX: use createdAt as primary, fall back to date field
            final date = (data['createdAt'] as Timestamp?)?.toDate() ??
                (data['date'] as Timestamp?)?.toDate() ??
                DateTime.now();

            final patientName = (data['patientName'] ?? '').toLowerCase();
            final method = data['paymentMethod'] ?? 'Cash';

            if (!_isInTimeRange(date)) return false;
            if (_searchQuery.isNotEmpty &&
                !patientName.contains(_searchQuery)) return false;
            if (_filterType == 'Cash' && method != 'Cash') return false;
            if (_filterType == 'Online' && method == 'Cash') return false;
            return true;
          }).toList();

          double totalAll = 0, totalCash = 0, totalOnline = 0;
          for (var doc in allPayments) {
            final data = doc.data() as Map<String, dynamic>;
            final amount = (data['amount'] ?? 0).toDouble();
            final method = data['paymentMethod'] ?? 'Cash';
            totalAll += amount;
            if (method == 'Cash') {
              totalCash += amount;
            } else {
              totalOnline += amount;
            }
          }

          return Column(
            children: [
              // Summary card
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.green.shade600, Colors.green.shade400],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$_timeFilter Revenue',
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 13),
                              ),
                              Text(
                                '₹${totalAll.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${allPayments.length} payments',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              children: [
                                const Icon(Icons.currency_rupee,
                                    color: Colors.white, size: 18),
                                const Text('Cash',
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 12)),
                                Text(
                                  '₹${totalCash.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              children: [
                                const Icon(Icons.qr_code_scanner,
                                    color: Colors.white, size: 18),
                                const Text('Online',
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 12)),
                                Text(
                                  '₹${totalOnline.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Payment list
              Expanded(
                child: allPayments.isEmpty
                    ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.payment,
                          size: 64, color: AppColors.line),
                      const SizedBox(height: 16),
                      Text(
                        'No payments for $_timeFilter',
                        style:
                        TextStyle(color: AppColors.background0),
                      ),
                    ],
                  ),
                )
                    : ListView.builder(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: allPayments.length,
                  itemBuilder: (context, index) {
                    final doc = allPayments[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final amount = (data['amount'] ?? 0).toDouble();
                    final method = data['paymentMethod'] ?? 'Cash';
                    final patientName =
                        data['patientName'] ?? 'Unknown';

                    // FIX: use createdAt for display too
                    final date =
                        (data['createdAt'] as Timestamp?)?.toDate() ??
                            (data['date'] as Timestamp?)?.toDate() ??
                            DateTime.now();

                    final details = data['paymentDetails'] ?? '';
                    final isCash = method == 'Cash';
                    final isBoth = method == 'Both';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              backgroundColor: isCash
                                  ? Colors.green.shade100
                                  : isBoth
                                  ? Colors.purple.shade100
                                  : AppColors.softPrimary,
                              child: Icon(
                                isCash
                                    ? Icons.currency_rupee
                                    : isBoth
                                    ? Icons.compare_arrows
                                    : Icons.qr_code_scanner,
                                color: isCash
                                    ? Colors.green
                                    : isBoth
                                    ? Colors.purple
                                    : AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    patientName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    DateFormat('dd MMM yyyy')
                                        .format(date),
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.muted),
                                  ),
                                  Text(
                                    DateFormat('hh:mm a').format(date),
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.muted),
                                  ),
                                  if (details.isNotEmpty)
                                    Text(
                                      details,
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.background0),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '₹${amount.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: isCash
                                    ? Colors.green
                                    : isBoth
                                    ? Colors.purple
                                    : AppColors.primary,
                              ),
                            ),
                          ],
                        ),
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
}

// ========== PATIENT PAYMENT DETAILS SCREEN ==========
class PatientPaymentDetailsScreen extends StatelessWidget {
  final String patientId;
  final String patientName;

  const PatientPaymentDetailsScreen({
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
          'Payments - $patientName',
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold),
          overflow: TextOverflow.ellipsis,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('payments')
            .where('patientId', isEqualTo: patientId)
            .where('status', isEqualTo: 'paid')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No payment records found'));
          }

          final payments = snapshot.data!.docs;
          double totalCash = 0, totalOnline = 0, totalAmount = 0;

          for (var doc in payments) {
            final data = doc.data() as Map<String, dynamic>;
            final amount = (data['amount'] ?? 0).toDouble();
            final method = data['paymentMethod'] ?? 'Cash';
            totalAmount += amount;
            if (method == 'Cash') {
              totalCash += amount;
            } else {
              totalOnline += amount;
            }
          }

          return Column(
            children: [
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.midPrimary]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Amount',
                            style: TextStyle(
                                color: Colors.white, fontSize: 16)),
                        Text(
                          '₹${totalAmount.toStringAsFixed(0)}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              children: [
                                const Text('Cash',
                                    style:
                                    TextStyle(color: Colors.white70)),
                                Text(
                                  '₹${totalCash.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              children: [
                                const Text('Online',
                                    style:
                                    TextStyle(color: Colors.white70)),
                                Text(
                                  '₹${totalOnline.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: payments.length,
                  itemBuilder: (context, index) {
                    final data =
                    payments[index].data() as Map<String, dynamic>;
                    final amount = (data['amount'] ?? 0).toDouble();
                    final method = data['paymentMethod'] ?? 'Cash';
                    final date =
                        (data['createdAt'] as Timestamp?)?.toDate() ??
                            (data['date'] as Timestamp?)?.toDate() ??
                            DateTime.now();
                    final details = data['paymentDetails'] ?? '';
                    final isCash = method == 'Cash';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              backgroundColor: isCash
                                  ? Colors.green.shade100
                                  : Colors.purple.shade100,
                              child: Icon(
                                isCash
                                    ? Icons.currency_rupee
                                    : Icons.qr_code_scanner,
                                color:
                                isCash ? Colors.green : Colors.purple,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isCash ? 'Cash Payment' : 'Online Payment',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    DateFormat('dd MMM yyyy').format(date),
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.muted),
                                  ),
                                  Text(
                                    DateFormat('hh:mm a').format(date),
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.muted),
                                  ),
                                  if (details.isNotEmpty)
                                    Text(
                                      details,
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.background0),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '₹${amount.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: isCash ? Colors.green : Colors.purple,
                              ),
                            ),
                          ],
                        ),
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
}