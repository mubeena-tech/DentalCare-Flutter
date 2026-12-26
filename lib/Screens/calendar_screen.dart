import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../Theme/app_theme.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _selectedDay;
  late DateTime _focusedDay;
  Map<DateTime, List<Map<String, dynamic>>> _appointmentsByDate = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime.now();
    _focusedDay = DateTime.now();
    _fetchAppointments();
  }

  Future<void> _fetchAppointments() async {
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final appointments = await FirebaseFirestore.instance
          .collection('appointments')
          .where('doctorId', isEqualTo: uid)
          .get(); // FIX: no status filter — show scheduled, completed, missed, cancelled

      final Map<DateTime, List<Map<String, dynamic>>> groupedAppointments = {};

      for (var doc in appointments.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final appointmentDate =
        (data['appointmentDate'] as Timestamp).toDate();
        final dateKey = DateTime(
          appointmentDate.year,
          appointmentDate.month,
          appointmentDate.day,
        );

        if (!groupedAppointments.containsKey(dateKey)) {
          groupedAppointments[dateKey] = [];
        }

        groupedAppointments[dateKey]!.add({
          ...data,
          'docId': doc.id,
          'appointmentDate': appointmentDate,
        });
      }

      // Sort appointments within each day by time
      groupedAppointments.forEach((date, appointments) {
        appointments.sort((a, b) {
          final timeA = (a['appointmentDate'] as DateTime).hour;
          final timeB = (b['appointmentDate'] as DateTime).hour;
          return timeA.compareTo(timeB);
        });
      });

      setState(() {
        _appointmentsByDate = groupedAppointments;
        _isLoading = false;
      });
    } catch (e) {
      print('Error fetching appointments: $e');
      setState(() => _isLoading = false);
    }
  }

  List<Map<String, dynamic>> _getAppointmentsForDay(DateTime day) {
    final dateKey = DateTime(day.year, day.month, day.day);
    return _appointmentsByDate[dateKey] ?? [];
  }

  Future<void> _rescheduleAppointment(
      Map<String, dynamic> appointment, String docId) async {
    DateTime currentDateTime = appointment['appointmentDate'] as DateTime;
    String currentReason = appointment['reason'] ?? '';
    TextEditingController reasonController =
    TextEditingController(text: currentReason);
    DateTime selectedDate = currentDateTime;
    TimeOfDay selectedTime = TimeOfDay.fromDateTime(currentDateTime);

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Reschedule Appointment'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.calendar_today),
                      title: Text(
                          'Date: ${DateFormat('dd MMM yyyy').format(selectedDate)}'),
                      onTap: () async {
                        DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime.now(),
                          lastDate:
                          DateTime.now().add(const Duration(days: 365)),
                        );
                        if (picked != null) {
                          setDialogState(() => selectedDate = picked);
                        }
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.access_time),
                      title: Text('Time: ${selectedTime.format(context)}'),
                      onTap: () async {
                        TimeOfDay? picked = await showTimePicker(
                          context: context,
                          initialTime: selectedTime,
                        );
                        if (picked != null) {
                          setDialogState(() => selectedTime = picked);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: reasonController,
                      decoration: const InputDecoration(
                        labelText: 'Reason for visit',
                        hintText: 'e.g., Root canal, Follow-up, Cleaning',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final newDateTime = DateTime(
                      selectedDate.year,
                      selectedDate.month,
                      selectedDate.day,
                      selectedTime.hour,
                      selectedTime.minute,
                    );
                    await FirebaseFirestore.instance
                        .collection('appointments')
                        .doc(docId)
                        .update({
                      'appointmentDate': Timestamp.fromDate(newDateTime),
                      'reason': reasonController.text.trim(),
                    });
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Appointment rescheduled!')),
                      );
                      _fetchAppointments();
                    }
                  },
                  child: const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ── Custom Calendar Builder ──
  List<DateTime> _getDaysInMonth(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    final last = DateTime(month.year, month.month + 1, 0);
    final daysInMonth = last.day;
    final dayOfWeek = first.weekday; // 1 = Monday, 7 = Sunday

    List<DateTime> days = [];
    // Add empty days before month starts
    for (int i = 1; i < dayOfWeek; i++) {
      days.add(DateTime(month.year, month.month, 1 - (dayOfWeek - i)));
    }
    // Add days of current month
    for (int i = 1; i <= daysInMonth; i++) {
      days.add(DateTime(month.year, month.month, i));
    }
    // Add remaining days to fill last week
    int remainingDays = 42 - days.length; // 6 rows * 7 days
    for (int i = 1; i <= remainingDays; i++) {
      days.add(DateTime(month.year, month.month + 1, i));
    }
    return days;
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    final isWeb = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Calendar'),
        backgroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints:
            BoxConstraints(maxWidth: isWeb ? 700 : double.infinity),
            child: Column(
              children: [
                // Calendar Header
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.muted.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Month/Year Navigation
                      Row(
                        mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: Icon(Icons.chevron_left,
                                color: AppColors.primary),
                            onPressed: () {
                              setState(() {
                                _focusedDay = DateTime(
                                  _focusedDay.year,
                                  _focusedDay.month - 1,
                                );
                              });
                            },
                          ),
                          Text(
                            DateFormat('MMMM yyyy').format(_focusedDay),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.chevron_right,
                                color: AppColors.primary),
                            onPressed: () {
                              setState(() {
                                _focusedDay = DateTime(
                                  _focusedDay.year,
                                  _focusedDay.month + 1,
                                );
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Day of Week Headers
                      GridView.count(
                        crossAxisCount: 7,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: ['S', 'M', 'T', 'W', 'T', 'F', 'S']
                            .map((day) => Center(
                          child: Text(
                            day,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ))
                            .toList(),
                      ),
                      const SizedBox(height: 8),

                      // Calendar Days
                      GridView.builder(
                        gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          childAspectRatio: 1,
                        ),
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: 42,
                        itemBuilder: (context, index) {
                          final days = _getDaysInMonth(_focusedDay);
                          final day = days[index];
                          final isCurrentMonth =
                              day.month == _focusedDay.month;
                          final isSelected = _isSameDay(day, _selectedDay);
                          final isToday = _isSameDay(day, DateTime.now());
                          final hasAppointments =
                              _getAppointmentsForDay(day).isNotEmpty;

                          return GestureDetector(
                            onTap: isCurrentMonth
                                ? () {
                              setState(() => _selectedDay = day);
                            }
                                : null,
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected
                                    ? AppColors.primary
                                    : isToday
                                    ? AppColors.softPrimary
                                    : Colors.transparent,
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Text(
                                    day.day.toString(),
                                    style: TextStyle(
                                      color: isSelected
                                          ? Colors.white
                                          : isCurrentMonth
                                          ? Colors.black
                                          : AppColors.line,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                  if (hasAppointments &&
                                      isCurrentMonth)
                                    Positioned(
                                      bottom: 4,
                                      child: Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: isSelected
                                              ? Colors.white
                                              : Colors.orange,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                // Appointments for selected day
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('EEEE, MMMM dd')
                            .format(_selectedDay),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildAppointmentsForDay(_selectedDay),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppointmentsForDay(DateTime day) {
    final appointments = _getAppointmentsForDay(day);

    if (appointments.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.softPrimary,
          border: Border.all(
            color: AppColors.midPrimary,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(
              Icons.event_note,
              size: 40,
              color: AppColors.midPrimary,
            ),
            const SizedBox(height: 8),
            Text(
              'No appointments for the day',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: appointments.length,
      itemBuilder: (context, index) {
        final appointment = appointments[index];
        final appointmentDate = appointment['appointmentDate'] as DateTime;
        final timeStr = DateFormat('hh:mm a').format(appointmentDate);
        final status = appointment['status'] ?? 'scheduled';
        final isEditable = status == 'scheduled';

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: _getStatusColor(status).withOpacity(0.2),
              child: Icon(
                _getStatusIcon(status),
                color: _getStatusColor(status),
              ),
            ),
            title: Text(
              appointment['patientName'] ?? 'Unknown Patient',
              style: const TextStyle(fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  timeStr,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 13,
                  ),
                ),
                // FIX: show the status as a small label
                Text(status[0].toUpperCase() + status.substring(1),
                    style: TextStyle(
                        color: _getStatusColor(status),
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
                if (appointment['reason'] != null &&
                    appointment['reason'].isNotEmpty)
                  Text(
                    appointment['reason'],
                    style: TextStyle(
                      color: AppColors.background0,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
            // FIX: only show edit icon / allow tap-to-reschedule for scheduled appointments
            trailing: isEditable
                ? const Icon(Icons.edit, color: Colors.orange, size: 20)
                : null,
            onTap: isEditable
                ? () => _rescheduleAppointment(appointment, appointment['docId'])
                : null,
          ),
        );
      },
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'completed':
        return Colors.green;
      case 'missed':
        return Colors.red;
      case 'cancelled':
        return AppColors.muted;
      default:
        return AppColors.primary;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'completed':
        return Icons.check_circle;
      case 'missed':
        return Icons.cancel;
      case 'cancelled':
        return Icons.block;
      default:
        return Icons.event;
    }
  }
}