import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DoctorAccount {
  final String name;
  final String email;
  final String registrationNo;
  final String passwordHash;
  final String createdAt;

  DoctorAccount({
    required this.name,
    required this.email,
    required this.registrationNo,
    required this.passwordHash,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'registrationNo': registrationNo,
      'passwordHash': passwordHash,
      'createdAt': createdAt,
    };
  }

  factory DoctorAccount.fromJson(Map<String, dynamic> json) {
    return DoctorAccount(
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      registrationNo: (json['registrationNo'] ?? '').toString(),
      passwordHash: (json['passwordHash'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }

  String get displayName => formatDoctorName(name, email);
}

class AuthResult {
  final bool success;
  final String message;
  final DoctorAccount? doctor;

  AuthResult({
    required this.success,
    required this.message,
    this.doctor,
  });
}

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  static const _doctorsStorageKey = 'registered_doctors';

  Future<List<DoctorAccount>> getRegisteredDoctors() async {
    final preferences = await SharedPreferences.getInstance();
    final content = preferences.getString(_doctorsStorageKey);

    if (content == null || content.trim().isEmpty) return [];

    final data = jsonDecode(content) as List<dynamic>;
    return data
        .map((item) => DoctorAccount.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> _saveDoctors(List<DoctorAccount> doctors) async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = jsonEncode(doctors.map((e) => e.toJson()).toList());
    final saved = await preferences.setString(_doctorsStorageKey, encoded);
    if (!saved) throw StateError('Could not save registered doctor accounts.');
  }

  Future<AuthResult> registerDoctor({
    required String name,
    required String email,
    required String registrationNo,
    required String password,
  }) async {
    final doctors = await getRegisteredDoctors();
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedRegNo = registrationNo.trim().toUpperCase();

    final emailExists = doctors.any(
          (doctor) => doctor.email.trim().toLowerCase() == normalizedEmail,
    );

    if (emailExists) {
      return AuthResult(
        success: false,
        message: 'This email is already registered.',
      );
    }

    final regExists = doctors.any(
          (doctor) =>
      doctor.registrationNo.trim().toUpperCase() == normalizedRegNo,
    );

    if (regExists) {
      return AuthResult(
        success: false,
        message: 'This registration number is already registered.',
      );
    }

    final doctor = DoctorAccount(
      name: name.trim(),
      email: normalizedEmail,
      registrationNo: normalizedRegNo,
      passwordHash: _hashPassword(password),
      createdAt: DateTime.now().toIso8601String(),
    );

    doctors.add(doctor);
    await _saveDoctors(doctors);

    return AuthResult(
      success: true,
      message: 'Doctor account created successfully.',
      doctor: doctor,
    );
  }

  Future<AuthResult> loginDoctor({
    required String email,
    required String password,
  }) async {
    final doctors = await getRegisteredDoctors();

    if (doctors.isEmpty) {
      return AuthResult(
        success: false,
        message: 'No registered doctor found. Please create an account first.',
      );
    }

    final normalizedEmail = email.trim().toLowerCase();
    final hashedPassword = _hashPassword(password);

    DoctorAccount? matchedDoctor;

    for (final doctor in doctors) {
      if (doctor.email.trim().toLowerCase() == normalizedEmail &&
          doctor.passwordHash == hashedPassword) {
        matchedDoctor = doctor;
        break;
      }
    }

    if (matchedDoctor == null) {
      return AuthResult(
        success: false,
        message: 'Invalid doctor email or password.',
      );
    }

    return AuthResult(
      success: true,
      message: 'Login successful.',
      doctor: matchedDoctor,
    );
  }

  String _hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }
}

String formatDoctorName(String? savedName, String email) {
  final cleanName = (savedName ?? '').trim();

  if (cleanName.isNotEmpty) {
    final withoutPrefix = cleanName.replaceFirst(
      RegExp(r'^dr\.?\s*', caseSensitive: false),
      '',
    );
    return 'Dr. ${_titleCase(withoutPrefix)}';
  }

  final username = email.split('@').first.replaceAll(RegExp(r'[._-]+'), ' ');
  return 'Dr. ${_titleCase(username)}';
}

String _titleCase(String value) {
  return value
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .map(
        (word) =>
    word[0].toUpperCase() + word.substring(1).toLowerCase(),
  )
      .join(' ');
}