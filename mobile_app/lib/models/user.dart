enum UserRole { patient, caregiver, doctor }

class User {
  final int id;
  final String email;
  final String fullName;
  final UserRole role;
  final String? phone;
  final bool isActive;
  final String? createdAt;

  User({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    this.phone,
    this.isActive = true,
    this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      email: json['email'],
      fullName: json['full_name'],
      role: _parseRole(json['role']),
      phone: json['phone'],
      isActive: json['is_active'] ?? true,
      createdAt: json['created_at'],
    );
  }

  static UserRole _parseRole(String role) {
    switch (role) {
      case 'patient':
        return UserRole.patient;
      case 'caregiver':
        return UserRole.caregiver;
      case 'doctor':
        return UserRole.doctor;
      default:
        return UserRole.patient;
    }
  }

  String get roleDisplayName {
    switch (role) {
      case UserRole.patient:
        return 'Hasta';
      case UserRole.caregiver:
        return 'Hasta Yakını';
      case UserRole.doctor:
        return 'Doktor';
    }
  }

  String get roleApiName {
    switch (role) {
      case UserRole.patient:
        return 'patient';
      case UserRole.caregiver:
        return 'caregiver';
      case UserRole.doctor:
        return 'doctor';
    }
  }
}
