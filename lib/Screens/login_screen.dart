import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'home_screen.dart';
import 'receptionist_home_screen.dart';
import '../Theme/app_theme.dart';


class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _doctorIdController = TextEditingController();
  final _qualificationController = TextEditingController();
  final _specializationController = TextEditingController();
  final _clinicController = TextEditingController();
  final _experienceController = TextEditingController();
  final _phoneController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  String _errorMessage = '';
  bool _isLoginMode = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _doctorIdController.dispose();
    _qualificationController.dispose();
    _specializationController.dispose();
    _clinicController.dispose();
    _experienceController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      setState(() => _errorMessage = 'Please enter email and password');
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    try {
      final userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      final uid = userCredential.user!.uid;

      // Check if receptionist
      final receptionistDoc = await FirebaseFirestore.instance
          .collection('receptionists')
          .doc(uid)
          .get();

      if (receptionistDoc.exists) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (context) => const ReceptionistHomeScreen()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => HomeScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        if (e.code == 'user-not-found') {
          _errorMessage = 'No user found with this email';
        } else if (e.code == 'wrong-password') {
          _errorMessage = 'Wrong password';
        } else {
          _errorMessage = 'Login failed: ${e.message}';
        }
      });
    } catch (e) {
      setState(() => _errorMessage = 'Login failed: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signUp() async {
    if (_emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty ||
        _nameController.text.trim().isEmpty ||
        _doctorIdController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Please fill all required fields');
      return;
    }
    if (_passwordController.text.length < 6) {
      setState(() => _errorMessage = 'Password must be at least 6 characters');
      return;
    }

    // ✅ Phone number validation
    if (_phoneController.text.trim().isNotEmpty &&
        _phoneController.text.trim().length != 10) {
      setState(() => _errorMessage = 'Please enter a valid 10-digit phone number');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    try {
      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      await FirebaseFirestore.instance
          .collection('doctors')
          .doc(userCredential.user!.uid)
          .set({
        'uid': userCredential.user!.uid,
        'name': _nameController.text.trim(),
        'doctorId': _doctorIdController.text.trim().toUpperCase(),
        'qualification': _qualificationController.text.trim(),
        'specialization': _specializationController.text.trim(),
        'clinicName': _clinicController.text.trim(),
        'experience': int.tryParse(_experienceController.text.trim()) ?? 0,
        'phone': _phoneController.text.trim(),
        'email': _emailController.text.trim(),
        'role': 'doctor',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account created successfully!')),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => HomeScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        if (e.code == 'email-already-in-use') {
          _errorMessage = 'Email already registered';
        } else if (e.code == 'weak-password') {
          _errorMessage = 'Password is too weak';
        } else {
          _errorMessage = 'Sign up failed: ${e.message}';
        }
      });
    } catch (e) {
      setState(() => _errorMessage = 'Sign up failed: ${e.toString()}');
      debugPrint('SIGNUP ERROR: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_emailController.text.trim().isEmpty) {
      setState(
              () => _errorMessage = 'Please enter your email to reset password');
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: _emailController.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Password reset email sent! Check your inbox.')),
        );
      }
    } catch (e) {
      setState(() => _errorMessage = 'Reset failed: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _toggleMode() {
    setState(() {
      _isLoginMode = !_isLoginMode;
      _errorMessage = '';
      for (final c in [
        _emailController,
        _passwordController,
        _nameController,
        _doctorIdController,
        _qualificationController,
        _specializationController,
        _clinicController,
        _experienceController,
        _phoneController,
      ]) {
        c.clear();
      }
    });
  }

  // ✅ Added maxLength parameter
  Widget _field(
      TextEditingController controller,
      String label, {
        IconData? icon,
        String? hint,
        bool obscure = false,
        Widget? suffix,
        TextInputType keyboardType = TextInputType.text,
        TextCapitalization capitalization = TextCapitalization.none,
        int? maxLength,
      }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      textCapitalization: capitalization,
      maxLength: maxLength, // ✅ maxLength support
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: icon != null ? Icon(icon) : null,
        suffixIcon: suffix,
        counterText: maxLength != null ? '' : null, // ✅ hides the counter text
        border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12))),
        contentPadding:
        const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primaryDark, AppColors.primary],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 20,
                          spreadRadius: 5,
                        )
                      ],
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(18),
                      child: Icon(Icons.medical_services,
                          size: 60, color: AppColors.primary),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Dental Patient Manager',
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 6),
                  const Text('Doctor & Receptionist Portal',
                      style: TextStyle(fontSize: 15, color: Colors.white70)),
                  const SizedBox(height: 28),

                  Card(
                    elevation: 10,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24)),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                              _isLoginMode
                                  ? 'Welcome Back!'
                                  : 'Create Account',
                              style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary),
                              textAlign: TextAlign.center),
                          const SizedBox(height: 6),
                          Text(
                              _isLoginMode
                                  ? 'Login as Doctor or Receptionist'
                                  : 'Join as a Doctor',
                              style: const TextStyle(color: AppColors.muted),
                              textAlign: TextAlign.center),
                          const SizedBox(height: 24),

                          if (!_isLoginMode) ...[
                            _field(_nameController, 'Full Name *',
                                icon: Icons.person),
                            const SizedBox(height: 10),
                            _field(_doctorIdController, 'Doctor ID *',
                                icon: Icons.badge,
                                hint: 'DR_SMITH',
                                capitalization: TextCapitalization.characters),
                            const SizedBox(height: 10),
                            _field(_qualificationController,
                                'Qualification (BDS, MDS)',
                                icon: Icons.school),
                            const SizedBox(height: 10),
                            _field(
                                _specializationController, 'Specialization',
                                icon: Icons.medical_services),
                            const SizedBox(height: 10),
                            _field(_clinicController, 'Clinic Name',
                                icon: Icons.location_city),
                            const SizedBox(height: 10),
                            _field(
                                _experienceController, 'Years of Experience',
                                icon: Icons.timer,
                                keyboardType: TextInputType.number),
                            const SizedBox(height: 10),
                            // ✅ Phone field with maxLength: 10
                            _field(_phoneController, 'Phone Number',
                                icon: Icons.phone,
                                keyboardType: TextInputType.phone,
                                maxLength: 10),
                            const SizedBox(height: 10),
                          ],

                          _field(_emailController, 'Email *',
                              icon: Icons.email,
                              hint: 'doctor@dental.com',
                              keyboardType: TextInputType.emailAddress),
                          const SizedBox(height: 10),
                          _field(_passwordController, 'Password *',
                              icon: Icons.lock,
                              obscure: _obscurePassword,
                              suffix: IconButton(
                                icon: Icon(_obscurePassword
                                    ? Icons.visibility_off
                                    : Icons.visibility),
                                onPressed: () => setState(() =>
                                _obscurePassword = !_obscurePassword),
                              )),

                          if (_isLoginMode)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed:
                                _isLoading ? null : _resetPassword,
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Text(
                                  'Forgot Password?',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),

                          if (_errorMessage.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(_errorMessage,
                                  style: const TextStyle(color: Colors.red),
                                  textAlign: TextAlign.center),
                            ),

                          const SizedBox(height: 20),

                          SizedBox(
                            height: 50,
                            child: ElevatedButton(
                              onPressed: _isLoading
                                  ? null
                                  : (_isLoginMode ? _login : _signUp),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                              child: _isLoading
                                  ? const CircularProgressIndicator(
                                  color: Colors.white)
                                  : Text(
                                  _isLoginMode ? 'Login' : 'Sign Up',
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white)),
                            ),
                          ),

                          const SizedBox(height: 12),

                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                _isLoginMode
                                    ? "Don't have an account? "
                                    : "Already have an account? ",
                                style: const TextStyle(color: AppColors.muted),
                              ),
                              TextButton(
                                onPressed: _toggleMode,
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                    _isLoginMode ? 'Sign Up' : 'Login',
                                    style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}