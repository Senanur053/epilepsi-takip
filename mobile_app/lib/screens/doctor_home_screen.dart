import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../models/dashboard.dart';
import 'login_screen.dart';

class DoctorHomeScreen extends StatefulWidget {
  const DoctorHomeScreen({super.key});

  @override
  State<DoctorHomeScreen> createState() => _DoctorHomeScreenState();
}

class _DoctorHomeScreenState extends State<DoctorHomeScreen> {
  final ApiService _api = ApiService();
  final List<_PatientEntry> _patients = [];
  bool _isLoading = false;
  final _patientIdController = TextEditingController();

  Future<void> _addPatient() async {
    final id = int.tryParse(_patientIdController.text);
    if (id == null) return;

    setState(() => _isLoading = true);
    try {
      final dashboard = await _api.getDashboard(id);
      if (mounted) {
        setState(() {
          _patients.add(_PatientEntry(userId: id, dashboard: dashboard));
          _patientIdController.clear();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: ${e.toString().replaceFirst("Exception: ", "")}')),
        );
      }
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _refreshPatient(int index) async {
    try {
      final dashboard = await _api.getDashboard(_patients[index].userId);
      if (mounted) {
        setState(() {
          _patients[index] = _PatientEntry(
            userId: _patients[index].userId,
            dashboard: dashboard,
          );
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('Dr. ${auth.user?.fullName ?? ""}'),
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
      body: Column(
        children: [
          _buildAddPatientBar(),
          Expanded(
            child: _patients.isEmpty
                ? _buildEmptyState()
                : _buildPatientList(),
          ),
        ],
      ),
    );
  }

  Widget _buildAddPatientBar() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _patientIdController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Hasta ID Ekle',
                prefixIcon: Icon(Icons.person_add),
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: _isLoading ? null : _addPatient,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Ekle'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.medical_services, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Henüz hasta eklenmedi',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Yukarıdan hasta ID\'si ekleyerek\nhastalarınızı takip edebilirsiniz.',
            style: TextStyle(color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPatientList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _patients.length,
      itemBuilder: (_, i) {
        final p = _patients[i];
        final d = p.dashboard;
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _showPatientDetail(p),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: _riskColor(d.currentRiskLevel).withAlpha(40),
                    child: Icon(
                      Icons.person,
                      color: _riskColor(d.currentRiskLevel),
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d.patientName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Son 7 gün: ${d.seizureCountLast7Days} nöbet',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _riskColor(d.currentRiskLevel).withAlpha(30),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          d.riskLevelDisplayName,
                          style: TextStyle(
                            color: _riskColor(d.currentRiskLevel),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      IconButton(
                        icon: const Icon(Icons.refresh, size: 20),
                        onPressed: () => _refreshPatient(i),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showPatientDetail(_PatientEntry patient) {
    final d = patient.dashboard;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        minChildSize: 0.4,
        expand: false,
        builder: (ctx, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              d.patientName,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildDetailChip(
                  'Risk: ${d.riskLevelDisplayName}',
                  _riskColor(d.currentRiskLevel),
                ),
                const SizedBox(width: 8),
                _buildDetailChip(
                  '${d.seizureCountLast7Days} nöbet (7 gün)',
                  Colors.grey,
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (d.latestHealth != null) ...[
              const Text(
                'Son Sağlık Verileri',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _buildHealthCard(d),
            ],
            const SizedBox(height: 24),
            if (d.recentAlerts.isNotEmpty) ...[
              const Text(
                'Son Uyarılar',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...d.recentAlerts.map(
                (alert) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(
                      Icons.warning,
                      color: _riskColor(alert.severity),
                    ),
                    title: Text(alert.alertTypeDisplayName),
                    subtitle: Text(alert.message ?? ''),
                    trailing: Text(alert.severityDisplayName),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDetailChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withAlpha(75)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12),
      ),
    );
  }

  Widget _buildHealthCard(Dashboard d) {
    final h = d.latestHealth!;
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (h.heartRate != null)
              _buildMetricRow('Nabız', '${h.heartRate!.toInt()} bpm', Icons.favorite),
            if (h.stressLevel != null)
              _buildMetricRow('Stres', '${h.stressLevel!.toInt()}/10', Icons.psychology),
            if (h.sleepHours != null)
              _buildMetricRow('Uyku', '${h.sleepHours!.toStringAsFixed(1)} saat', Icons.bedtime),
            if (h.eegPrediction != null)
              _buildMetricRow(
                'EEG Tahmin',
                h.eegPrediction == 'seizure' ? 'Nöbet Riski' : 'Normal',
                Icons.analytics,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.teal),
          const SizedBox(width: 12),
          Text(label),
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
}

class _PatientEntry {
  final int userId;
  final Dashboard dashboard;

  _PatientEntry({required this.userId, required this.dashboard});
}
