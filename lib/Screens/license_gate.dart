import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'home_screen.dart';

class LicenseGate extends StatelessWidget {
  const LicenseGate({super.key});

  Future<void> _ensureLicenseDoc(String uid) async {
    final docRef = FirebaseFirestore.instance.collection('licenses').doc(uid);
    final doc = await docRef.get();
    if (!doc.exists) {
      await docRef.set({
        'status': 'pending',
        'email': FirebaseAuth.instance.currentUser?.email,
        'requestedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return FutureBuilder(
      future: _ensureLicenseDoc(uid),
      builder: (context, futureSnapshot) {
        if (futureSnapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('licenses')
              .doc(uid)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            final data = snapshot.data!.data() as Map<String, dynamic>?;
            final status = data?['status'] ?? 'pending';

            if (status == 'approved') {
              return HomeScreen();
            } else if (status == 'blocked') {
              return const Scaffold(
                body: Center(
                  child: Text(
                    'Access revoked.\nContact the developer.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            } else {
              return const Scaffold(
                body: Center(
                  child: Text(
                    'Waiting for activation.\nContact the developer to approve this device.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
          },
        );
      },
    );
  }
}