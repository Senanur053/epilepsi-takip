import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user.dart';
import '../providers/auth_provider.dart';
import 'patient_home_screen.dart';
import 'caregiver_home_screen.dart';
import 'doctor_home_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    if (user == null) {
      return const LoginScreen();
    }

    switch (user.role) {
      case UserRole.patient:
        return const PatientHomeScreen();
      case UserRole.caregiver:
        return const CaregiverHomeScreen();
      case UserRole.doctor:
        return const DoctorHomeScreen();
    }
  }
}
