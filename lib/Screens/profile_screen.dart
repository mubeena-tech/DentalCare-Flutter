import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _doctorData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDoctorData();
  }

  Future<void> _loadDoctorData() async {
    setState(() => _isLoading = true);
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final doc = await FirebaseFirestore.instance
          .collection('doctors')
          .doc(uid)
          .get();

      if (doc.exists) {
        setState(() {
          _doctorData = doc.data();
        });
      }
    } catch (e) {
      print('Error loading doctor data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateDoctorId() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final name = _doctorData?['name'] ?? 'Doctor';
    final generatedId = 'DR_${name.toUpperCase().replaceAll(' ', '_')}';

    await FirebaseFirestore.instance.collection('doctors').doc(uid).update({
      'doctorId': generatedId,
    });
    await _loadDoctorData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Doctor ID updated to: $generatedId')),
      );
    }
  }

  void _showEditDialog() {
    final nameController = TextEditingController(text: _doctorData?['name'] ?? '');
    final qualificationController = TextEditingController(text: _doctorData?['qualification'] ?? '');
    final specializationController = TextEditingController(text: _doctorData?['specialization'] ?? '');
    final clinicController = TextEditingController(text: _doctorData?['clinicName'] ?? '');
    final experienceController = TextEditingController(text: _doctorData?['experience']?.toString() ?? '');
    final phoneController = TextEditingController(text: _doctorData?['phone'] ?? '');
    final emailController = TextEditingController(text: _doctorData?['email'] ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Full Name', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: qualificationController,
                decoration: const InputDecoration(labelText: 'Qualification', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: specializationController,
                decoration: const InputDecoration(labelText: 'Specialization', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: clinicController,
                decoration: const InputDecoration(labelText: 'Clinic Name', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: experienceController,
                decoration: const InputDecoration(labelText: 'Years of Experience', border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                decoration: const InputDecoration(labelText: 'Phone Number', border: OutlineInputBorder()),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                keyboardType: TextInputType.emailAddress,
                enabled: false,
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
              final uid = FirebaseAuth.instance.currentUser!.uid;
              await FirebaseFirestore.instance.collection('doctors').doc(uid).update({
                'name': nameController.text.trim(),
                'qualification': qualificationController.text.trim(),
                'specialization': specializationController.text.trim(),
                'clinicName': clinicController.text.trim(),
                'experience': int.tryParse(experienceController.text.trim()) ?? 0,
                'phone': phoneController.text.trim(),
              });
              Navigator.pop(context);
              _loadDoctorData();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Profile updated successfully!')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            child: const Text('Save'),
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
        title: const Text(
          'Doctor Profile',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          // Refresh button to update Doctor ID
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _updateDoctorId,
            tooltip: 'Generate Doctor ID',
          ),
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.white),
            onPressed: _showEditDialog,
            tooltip: 'Edit Profile',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _doctorData == null
          ? const Center(child: Text('No profile data found'))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F52BA), Color(0xFF40E0D0)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.white,
                    child: Text(
                      (_doctorData?['name'] ?? 'D')[0].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _doctorData?['name'] ?? 'Doctor',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _doctorData?['doctorId'] ?? 'Click refresh to generate ID',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Personal Information Card
            _buildInfoCard(
              title: 'Personal Information',
              icon: Icons.person,
              children: [
                _buildInfoRow(Icons.school, 'Qualification', _doctorData?['qualification'] ?? 'Not added'),
                _buildInfoRow(Icons.medical_services, 'Specialization', _doctorData?['specialization'] ?? 'Not added'),
                _buildInfoRow(Icons.timer, 'Experience', '${_doctorData?['experience'] ?? 0} years'),
              ],
            ),

            const SizedBox(height: 16),

            // Clinic Information Card
            _buildInfoCard(
              title: 'Clinic Information',
              icon: Icons.location_city,
              children: [
                _buildInfoRow(Icons.store, 'Clinic Name', _doctorData?['clinicName'] ?? 'Not added'),
                _buildInfoRow(Icons.phone, 'Phone', _doctorData?['phone'] ?? 'Not added'),
                _buildInfoRow(Icons.email, 'Email', _doctorData?['email'] ?? 'Not added'),
              ],
            ),

            const SizedBox(height: 16),

            // Account Information Card
            _buildInfoCard(
              title: 'Account Information',
              icon: Icons.account_circle,
              children: [
                _buildInfoRow(Icons.badge, 'Doctor ID', _doctorData?['doctorId'] ?? 'Not added'),
                _buildInfoRow(Icons.calendar_today, 'Member Since', _formatDate(_doctorData?['createdAt'])),
              ],
            ),

            const SizedBox(height: 16),

            // Logout Button
            Container(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  if (mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => const LoginScreen()),
                          (route) => false,
                    );
                  }
                },
                icon: const Icon(Icons.logout, color: Colors.white),
                label: const Text('Logout', style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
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
              Icon(icon, color: Colors.blue.shade700, size: 22),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade700,
                ),
              ),
            ],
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
          Icon(icon, color: Colors.grey.shade500, size: 20),
          const SizedBox(width: 12),
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'Not available';
    try {
      final date = (timestamp as Timestamp).toDate();
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return 'Not available';
    }
  }
}