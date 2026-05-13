import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../models/health_record.dart';
import '../models/seizure_alert.dart';
import '../models/dashboard.dart';

class ApiService {
  // Server URL - production'da değiştirilmeli
  static const String baseUrl = 'http://10.0.2.2:8000'; // Android emulator
  // static const String baseUrl = 'http://localhost:8000'; // iOS simulator

  String? _token;

  Future<String?> get token async {
    if (_token != null) return _token;
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    return _token;
  }

  Future<Map<String, String>> get _headers async {
    final t = await token;
    return {
      'Content-Type': 'application/json',
      if (t != null) 'Authorization': 'Bearer $t',
    };
  }

  Future<void> _saveToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_data');
  }

  // ===== AUTH =====

  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? phone,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
        'full_name': fullName,
        'role': role,
        'phone': phone,
      }),
    );

    if (response.statusCode == 201) {
      final data = jsonDecode(response.body);
      await _saveToken(data['access_token']);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_data', jsonEncode(data['user']));
      return data;
    }
    throw Exception(jsonDecode(response.body)['detail'] ?? 'Kayıt başarısız');
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      await _saveToken(data['access_token']);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_data', jsonEncode(data['user']));
      return data;
    }
    throw Exception(jsonDecode(response.body)['detail'] ?? 'Giriş başarısız');
  }

  Future<User> getMe() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/auth/me'),
      headers: await _headers,
    );

    if (response.statusCode == 200) {
      return User.fromJson(jsonDecode(response.body));
    }
    throw Exception('Kullanıcı bilgileri alınamadı');
  }

  // ===== HEALTH RECORDS =====

  Future<List<HealthRecord>> getHealthRecords({int limit = 20}) async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/patients/health-records?limit=$limit'),
      headers: await _headers,
    );

    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body);
      return data.map((r) => HealthRecord.fromJson(r)).toList();
    }
    throw Exception('Sağlık kayıtları alınamadı');
  }

  Future<HealthRecord> createHealthRecord({
    double? heartRate,
    double? stressLevel,
    double? sleepHours,
    String? notes,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/patients/health-records'),
      headers: await _headers,
      body: jsonEncode({
        if (heartRate != null) 'heart_rate': heartRate,
        if (stressLevel != null) 'stress_level': stressLevel,
        if (sleepHours != null) 'sleep_hours': sleepHours,
        if (notes != null) 'notes': notes,
      }),
    );

    if (response.statusCode == 201) {
      return HealthRecord.fromJson(jsonDecode(response.body));
    }
    throw Exception('Sağlık kaydı oluşturulamadı');
  }

  // ===== SEIZURE ALERTS =====

  Future<List<SeizureAlert>> getAlerts({int limit = 20}) async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/patients/alerts?limit=$limit'),
      headers: await _headers,
    );

    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body);
      return data.map((a) => SeizureAlert.fromJson(a)).toList();
    }
    throw Exception('Uyarılar alınamadı');
  }

  Future<SeizureAlert> createAlert({
    String alertType = 'manual',
    String severity = 'medium',
    String? message,
    double? latitude,
    double? longitude,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/patients/alerts'),
      headers: await _headers,
      body: jsonEncode({
        'alert_type': alertType,
        'severity': severity,
        if (message != null) 'message': message,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      }),
    );

    if (response.statusCode == 201) {
      return SeizureAlert.fromJson(jsonDecode(response.body));
    }
    throw Exception('Uyarı oluşturulamadı');
  }

  Future<void> acknowledgeAlert(int alertId) async {
    final response = await http.put(
      Uri.parse('$baseUrl/api/patients/alerts/$alertId/acknowledge'),
      headers: await _headers,
    );

    if (response.statusCode != 200) {
      throw Exception('Uyarı onaylanamadı');
    }
  }

  // ===== DASHBOARD =====

  Future<Dashboard> getDashboard(int patientUserId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/patients/dashboard/$patientUserId'),
      headers: await _headers,
    );

    if (response.statusCode == 200) {
      return Dashboard.fromJson(jsonDecode(response.body));
    }
    throw Exception('Dashboard bilgileri alınamadı');
  }

  // ===== EEG =====

  Future<Map<String, dynamic>> getModelInfo() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/eeg/model-info'),
      headers: await _headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Model bilgileri alınamadı');
  }
}
