import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../models/dashboard.dart';
import 'login_screen.dart';

class CaregiverHomeScreen extends StatefulWidget {
  const CaregiverHomeScreen({super.key});

  @override
  State<CaregiverHomeScreen> createState() => _CaregiverHomeScreenState();
}

class _CaregiverHomeScreenState extends State<CaregiverHomeScreen> {
  final ApiService _api = ApiService();
  Dashboard? _dashboard;
  bool _isLoading = false;
  String? _error;
  final _patientIdController = TextEditingController();

  Future<void> _loadDashboard(int patientUserId) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final dashboard = await _api.getDashboard(patientUserId);
      if (mounted) {
        setState(() => _dashboard = dashboard);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    }
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('Hasta Yakını: ${auth.user?.fullName ?? ""}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await auth.logout();
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              }
            },
          ),
        ],
      ),
      body: _dashboard == null ? _buildSearchView() : _buildDashboardView(),
    );
  }

  Widget _buildSearchView() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.people, size: 80, color: Colors.teal),
          const SizedBox(height: 24),
          const Text(
            'Hastanızın Durumunu Takip Edin',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Hastanızın kullanıcı ID\'sini girerek\nanlık sağlık durumunu görüntüleyin.',
            style: TextStyle(color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          TextField(
            controller: _patientIdController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Hasta Kullanıcı ID',
              prefixIcon: Icon(Icons.person_search),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : () {
                      final id = int.tryParse(_patientIdController.text);
                      if (id != null) _loadDashboard(id);
                    },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Hastayı Görüntüle'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardView() {
    final d = _dashboard!;
    return RefreshIndicator(
      onRefresh: () => _loadDashboard(int.parse(_patientIdController.text)),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 30,
                        child: Icon(Icons.person, size: 36),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              d.patientName,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            _buildRiskBadge(d.currentRiskLevel),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _dashboard = null),
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatItem(
                        'Son 7 Gün Nöbet',
                        '${d.seizureCountLast7Days}',
                        Colors.red,
                      ),
                      _buildStatItem(
                        'Risk Seviyesi',
                        d.riskLevelDisplayName,
                        _riskColor(d.currentRiskLevel),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (d.latestHealth != null) ...[
            const Text(
              'Son Sağlık Kaydı',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (d.latestHealth!.heartRate != null)
                      _buildInfoRow(
                        'Nabız',
                        '${d.latestHealth!.heartRate!.toInt()} bpm',
                        Icons.favorite,
                      ),
                    if (d.latestHealth!.stressLevel != null)
                      _buildInfoRow(
                        'Stres',
                        '${d.latestHealth!.stressLevel!.toInt()}/10',
                        Icons.psychology,
                      ),
                    if (d.latestHealth!.sleepHours != null)
                      _buildInfoRow(
                        'Uyku',
                        '${d.latestHealth!.sleepHours!.toStringAsFixed(1)} saat',
                        Icons.bedtime,
                      ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (d.recentAlerts.isNotEmpty) ...[
            const Text(
              'Son Uyarılar',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...d.recentAlerts.map(
              (alert) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: Icon(
                    Icons.warning,
                    color: _riskColor(alert.severity),
                  ),
                  title: Text(alert.alertTypeDisplayName),
                  subtitle: Text(alert.message ?? ''),
                  trailing: Text(
                    alert.severityDisplayName,
                    style: TextStyle(
                      color: _riskColor(alert.severity),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRiskBadge(String risk) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: _riskColor(risk).withAlpha(30),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'Risk: ${_riskDisplayName(risk)}',
        style: TextStyle(
          color: _riskColor(risk),
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.teal),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          const Spacer(),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Color _riskColor(String risk) {
    switch (risk) {
      case 'critical':
        return Colors.red;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.amber;
      default:
        return Colors.green;
    }
  }

  String _riskDisplayName(String risk) {
    switch (risk) {
      case 'critical':
        return 'Kritik';
      case 'high':
        return 'Yüksek';
      case 'medium':
        return 'Orta';
      default:
        return 'Düşük';
    }
  }
}
