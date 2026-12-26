import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import '../Theme/app_theme.dart';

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
        setState(() => _doctorData = doc.data());
      }
    } catch (e) {
      debugPrint('Error loading doctor data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateDoctorId() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final name = _doctorData?['name'] ?? 'Doctor';
    final generatedId =
        'DR_${name.toUpperCase().replaceAll(' ', '_')}';

    await FirebaseFirestore.instance
        .collection('doctors')
        .doc(uid)
        .update({'doctorId': generatedId});
    await _loadDoctorData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Doctor ID updated to: $generatedId')),
      );
    }
  }

  void _showEditDialog() {
    final nameController =
    TextEditingController(text: _doctorData?['name'] ?? '');
    final qualificationController =
    TextEditingController(text: _doctorData?['qualification'] ?? '');
    final specializationController =
    TextEditingController(text: _doctorData?['specialization'] ?? '');
    final clinicController =
    TextEditingController(text: _doctorData?['clinicName'] ?? '');
    final experienceController = TextEditingController(
        text: _doctorData?['experience']?.toString() ?? '');
    final phoneController =
    TextEditingController(text: _doctorData?['phone'] ?? '');
    final emailController =
    TextEditingController(text: _doctorData?['email'] ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Profile'),
        // FIX: constrain dialog width on tablets/chrome; scroll on mobile
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dialogField(nameController, 'Full Name'),
                _dialogField(qualificationController, 'Qualification'),
                _dialogField(specializationController, 'Specialization'),
                _dialogField(clinicController, 'Clinic Name'),
                _dialogField(experienceController, 'Years of Experience',
                    keyboardType: TextInputType.number),
                _dialogField(phoneController, 'Phone Number',
                    keyboardType: TextInputType.phone),
                _dialogField(emailController, 'Email',
                    keyboardType: TextInputType.emailAddress,
                    enabled: false),
              ],
            ),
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
              await FirebaseFirestore.instance
                  .collection('doctors')
                  .doc(uid)
                  .update({
                'name': nameController.text.trim(),
                'qualification': qualificationController.text.trim(),
                'specialization': specializationController.text.trim(),
                'clinicName': clinicController.text.trim(),
                'experience':
                int.tryParse(experienceController.text.trim()) ?? 0,
                'phone': phoneController.text.trim(),
              });
              Navigator.pop(context);
              _loadDoctorData();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Profile updated successfully!')),
                );
              }
            },
            style:
            ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Save',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreateReceptionistDialog() async {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    bool isLoading = false;
    String error = '';

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.person_add, color: AppColors.primary),
              const SizedBox(width: 8),
              const Text('Create Receptionist', style: TextStyle(fontSize: 16)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dialogField(nameController, 'Full Name'),
                const SizedBox(height: 10),
                _dialogField(emailController, 'Email',
                    keyboardType: TextInputType.emailAddress),
                const SizedBox(height: 10),
                _dialogField(passwordController, 'Password (min 6 chars)'),
                if (error.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(error,
                        style: const TextStyle(color: Colors.red, fontSize: 12)),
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
              onPressed: isLoading
                  ? null
                  : () async {
                      if (nameController.text.isEmpty ||
                          emailController.text.isEmpty ||
                          passwordController.text.isEmpty) {
                        setDialogState(() => error = 'Please fill all fields');
                        return;
                      }
                      if (passwordController.text.length < 6) {
                        setDialogState(
                            () => error = 'Password must be at least 6 chars');
                        return;
                      }
                      setDialogState(() => isLoading = true);
                      try {
                        final doctorUid = FirebaseAuth.instance.currentUser!.uid;

                        // Use a secondary Firebase app so creating the receptionist's
                        // auth account doesn't sign the doctor out of the main session.
                        FirebaseApp secondaryApp;
                        try {
                          secondaryApp = await Firebase.initializeApp(
                            name: 'ReceptionistCreation',
                            options: Firebase.app().options,
                          );
                        } on FirebaseException catch (e) {
                          if (e.code == 'duplicate-app') {
                            secondaryApp = Firebase.app('ReceptionistCreation');
                          } else {
                            rethrow;
                          }
                        }
                        final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);

                        // Create the auth account on the secondary app — main app's
                        // doctor session is untouched.
                        final cred = await secondaryAuth.createUserWithEmailAndPassword(
                          email: emailController.text.trim(),
                          password: passwordController.text,
                        );

                        // We don't need the secondary session anymore.
                        await secondaryAuth.signOut();
                        await secondaryApp.delete();

                        // This write now happens as the doctor (FirebaseAuth.instance
                        // still has the doctor signed in), so doctorId == request.auth.uid.
                        await FirebaseFirestore.instance
                            .collection('receptionists')
                            .doc(cred.user!.uid)
                            .set({
                          'uid': cred.user!.uid,
                          'name': nameController.text.trim(),
                          'email': emailController.text.trim(),
                          'doctorId': doctorUid,
                          'role': 'receptionist',
                          'createdAt': FieldValue.serverTimestamp(),
                        });

                        await FirebaseFirestore.instance
                            .collection('licenses')
                            .doc(cred.user!.uid)
                            .set({
                          'status': 'approved',
                          'email': emailController.text.trim(),
                          'requestedAt': FieldValue.serverTimestamp(),
                          'approvedBy': 'doctor',
                          'autoApproved': true,
                        });

                        if (mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Receptionist account created for ${nameController.text}!'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() {
                          isLoading = false;
                          error = 'Error: $e';
                        });
                      }
                    },
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary),
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Create', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _viewReceptionists() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.people, color: AppColors.primary),
              const SizedBox(width: 8),
              const Text('Receptionists', style: TextStyle(fontSize: 16)),
            ],
          ),
          content: FutureBuilder<QuerySnapshot>(
            future: FirebaseFirestore.instance
                .collection('receptionists')
                .where('doctorId', isEqualTo: uid)
                .get(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.data!.docs.isEmpty) {
                return const Text('No receptionists created yet.');
              }
              return SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final doc = snapshot.data!.docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.softPrimary,
                        child: Text(
                          (data['name'] ?? 'R')[0].toUpperCase(),
                          style: TextStyle(color: AppColors.primary),
                        ),
                      ),
                      title: Text(data['name'] ?? ''),
                      subtitle: Text(data['email'] ?? ''),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () async {
                              await Clipboard.setData(
                                  ClipboardData(text: data['email'] ?? ''));
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Email copied!')),
                                );
                              }
                            },
                            child: const Icon(Icons.copy, size: 18),
                          ),
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: () async {
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Delete Receptionist'),
                                  content: Text(
                                      'Are you sure you want to delete ${data['name']}? This cannot be undone.'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx, false),
                                      child: const Text('Cancel'),
                                    ),
                                    ElevatedButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.red),
                                      child: const Text('Delete',
                                          style: TextStyle(color: Colors.white)),
                                    ),
                                  ],
                                ),
                              );

                              if (confirm == true) {
                                // Delete receptionist doc
                                await FirebaseFirestore.instance
                                    .collection('receptionists')
                                    .doc(doc.id)
                                    .delete();

                                // Revoke their license
                                await FirebaseFirestore.instance
                                    .collection('licenses')
                                    .doc(doc.id)
                                    .update({'status': 'blocked'});

                                if (mounted) {
                                  Navigator.pop(context);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          '${data['name']} removed successfully'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            },
                            child: const Icon(Icons.delete,
                                size: 18, color: Colors.red),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }
  Widget _dialogField(
      TextEditingController controller,
      String label, {
        TextInputType keyboardType = TextInputType.text,
        bool enabled = true,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        enabled: enabled,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text(
          'Doctor Profile',
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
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
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    AppColors.primary,
                    AppColors.primaryDark
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 45,
                    backgroundColor: Colors.white,
                    child: Text(
                      (_doctorData?['name'] ?? 'D')[0]
                          .toUpperCase(),
                      style: const TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // FIX: name text with ellipsis to prevent overflow
                  Text(
                    _doctorData?['name'] ?? 'Doctor',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                  const SizedBox(height: 6),
                  // FIX: doctor ID badge wraps properly
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _doctorData?['doctorId'] ??
                          'Tap refresh to generate ID',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12),
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            _buildInfoCard(
              title: 'Personal Information',
              icon: Icons.person,
              children: [
                _buildInfoRow(Icons.school, 'Qualification',
                    _doctorData?['qualification'] ?? 'Not added'),
                _buildInfoRow(Icons.medical_services,
                    'Specialization',
                    _doctorData?['specialization'] ?? 'Not added'),
                _buildInfoRow(Icons.timer, 'Experience',
                    '${_doctorData?['experience'] ?? 0} years'),
              ],
            ),

            const SizedBox(height: 16),

            _buildInfoCard(
              title: 'Clinic Information',
              icon: Icons.location_city,
              children: [
                _buildInfoRow(Icons.store, 'Clinic',
                    _doctorData?['clinicName'] ?? 'Not added'),
                _buildInfoRow(Icons.phone, 'Phone',
                    _doctorData?['phone'] ?? 'Not added'),
                _buildInfoRow(Icons.email, 'Email',
                    _doctorData?['email'] ?? 'Not added'),
              ],
            ),

            const SizedBox(height: 16),

            _buildInfoCard(
              title: 'Account Information',
              icon: Icons.account_circle,
              children: [
                _buildInfoRow(Icons.badge, 'Doctor ID',
                    _doctorData?['doctorId'] ?? 'Not added'),
                _buildInfoRow(
                    Icons.calendar_today,
                    'Member Since',
                    _formatDate(_doctorData?['createdAt'])),
              ],
            ),

            const SizedBox(height: 16),

            _buildInfoCard(
              title: 'Staff Management',
              icon: Icons.people,
              children: [
                GestureDetector(
                  onTap: _showCreateReceptionistDialog,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                    child: Row(
                      children: [
                        Icon(Icons.person_add,
                            color: AppColors.primary, size: 20),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text('Create Receptionist Account',
                              style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.ink,
                                  fontSize: 13)),
                        ),
                        Icon(Icons.arrow_forward_ios,
                            color: AppColors.muted, size: 14),
                      ],
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _viewReceptionists,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                    child: Row(
                      children: [
                        Icon(Icons.list, color: Colors.green.shade700, size: 20),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text('View Receptionists',
                              style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.ink,
                                  fontSize: 13)),
                        ),
                        Icon(Icons.arrow_forward_ios,
                            color: AppColors.muted, size: 14),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Logout Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  if (mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                          builder: (context) =>
                          const LoginScreen()),
                          (route) => false,
                    );
                  }
                },
                icon: const Icon(Icons.logout,
                    color: Colors.white),
                label: const Text('Logout',
                    style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(
                      vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),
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
            color: AppColors.muted.withAlpha(25),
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
              Icon(icon, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              // FIX: Expanded prevents title overflow
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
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
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.background0, size: 18),
          const SizedBox(width: 10),
          // FIX: fixed width label replaced with Flexible to avoid overflow
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: AppColors.muted,
                fontSize: 13,
              ),
            ),
          ),
          // FIX: value wraps properly on long text (email, clinic name)
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 13,
              ),
              softWrap: true,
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