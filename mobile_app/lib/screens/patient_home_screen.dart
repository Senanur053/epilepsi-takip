import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../models/seizure_alert.dart';
import '../models/health_record.dart';
import 'login_screen.dart';

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  final ApiService _api = ApiService();
  int _currentIndex = 0;
  List<SeizureAlert> _alerts = [];
  List<HealthRecord> _records = [];
  bool _isLoading = false;
  bool _isSendingAlert = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final alerts = await _api.getAlerts();
      final records = await _api.getHealthRecords();
      if (mounted) {
        setState(() {
          _alerts = alerts;
          _records = records;
        });
      }
    } catch (e) {
      // Veri yüklenemezse sessizce devam et
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _sendEmergencyAlert() async {
    setState(() => _isSendingAlert = true);
    try {
      await _api.createAlert(
        alertType: 'manual',
        severity: 'critical',
        message: 'ACİL: Hasta nöbet uyarısı gönderdi!',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Acil uyarı gönderildi!'),
            backgroundColor: Colors.red,
          ),
        );
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e')),
        );
      }
    }
    if (mounted) setState(() => _isSendingAlert = false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('Merhaba, ${auth.user?.fullName ?? ""}'),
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
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : IndexedStack(
              index: _currentIndex,
              children: [
                _buildDashboard(),
                _buildAlertsList(),
                _buildHealthRecords(),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isSendingAlert ? null : _sendEmergencyAlert,
        backgroundColor: Colors.red,
        icon: _isSendingAlert
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.warning_amber, color: Colors.white),
        label: Text(
          _isSendingAlert ? 'Gönderiliyor...' : 'ACİL UYARI',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Ana Sayfa',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications_active),
            label: 'Uyarılar',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite),
            label: 'Sağlık',
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildStatusCard(),
          const SizedBox(height: 16),
          _buildQuickActions(),
          const SizedBox(height: 16),
          if (_alerts.isNotEmpty) ...[
            const Text(
              'Son Uyarılar',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...(_alerts.take(3).map(_buildAlertTile)),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.monitor_heart, size: 48, color: Colors.teal),
            const SizedBox(height: 12),
            const Text(
              'Sağlık Durumu',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.green.withAlpha(30),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Stabil',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('Uyarılar', '${_alerts.length}', Icons.warning),
                _buildStatItem('Kayıtlar', '${_records.length}', Icons.note),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.teal),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Hızlı İşlemler',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    'Sağlık Kaydı Ekle',
                    Icons.add_chart,
                    Colors.blue,
                    _showAddHealthRecordDialog,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionButton(
                    'Uyarı Gönder',
                    Icons.notification_add,
                    Colors.orange,
                    _showSendAlertDialog,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withAlpha(25),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withAlpha(75)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertsList() {
    if (_alerts.isEmpty) {
      return const Center(child: Text('Henüz uyarı yok'));
    }
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _alerts.length,
        itemBuilder: (_, i) => _buildAlertTile(_alerts[i]),
      ),
    );
  }

  Widget _buildAlertTile(SeizureAlert alert) {
    Color severityColor;
    switch (alert.severity) {
      case 'critical':
        severityColor = Colors.red;
        break;
      case 'high':
        severityColor = Colors.orange;
        break;
      case 'medium':
        severityColor = Colors.amber;
        break;
      default:
        severityColor = Colors.green;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: severityColor.withAlpha(50),
          child: Icon(Icons.warning, color: severityColor),
        ),
        title: Text(alert.alertTypeDisplayName),
        subtitle: Text(alert.message ?? 'Uyarı detayı yok'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: severityColor.withAlpha(30),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                alert.severityDisplayName,
                style: TextStyle(
                  color: severityColor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (alert.isAcknowledged)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Icon(Icons.check_circle, color: Colors.green, size: 16),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHealthRecords() {
    if (_records.isEmpty) {
      return const Center(child: Text('Henüz sağlık kaydı yok'));
    }
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _records.length,
        itemBuilder: (_, i) {
          final r = _records[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFE0F2F1),
                child: Icon(Icons.favorite, color: Colors.teal),
              ),
              title: Text(
                r.notes ?? 'Sağlık Kaydı',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                [
                  if (r.heartRate != null) 'Nabız: ${r.heartRate!.toInt()} bpm',
                  if (r.stressLevel != null) 'Stres: ${r.stressLevel!.toInt()}/10',
                  if (r.sleepHours != null) 'Uyku: ${r.sleepHours!.toStringAsFixed(1)} saat',
                ].join(' | '),
              ),
              trailing: r.eegPrediction != null
                  ? Chip(
                      label: Text(
                        r.eegPrediction == 'seizure' ? 'Nöbet' : 'Normal',
                        style: TextStyle(
                          fontSize: 10,
                          color: r.eegPrediction == 'seizure'
                              ? Colors.red
                              : Colors.green,
                        ),
                      ),
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }

  void _showAddHealthRecordDialog() {
    final heartRateController = TextEditingController();
    final stressController = TextEditingController();
    final sleepController = TextEditingController();
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sağlık Kaydı Ekle'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: heartRateController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Nabız (bpm)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: stressController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Stres Seviyesi (1-10)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: sleepController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Uyku Süresi (saat)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notlar',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _api.createHealthRecord(
                  heartRate: double.tryParse(heartRateController.text),
                  stressLevel: double.tryParse(stressController.text),
                  sleepHours: double.tryParse(sleepController.text),
                  notes: notesController.text.isNotEmpty
                      ? notesController.text
                      : null,
                );
                _loadData();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Sağlık kaydı eklendi')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Hata: $e')),
                  );
                }
              }
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  void _showSendAlertDialog() {
    String severity = 'medium';
    final messageController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Uyarı Gönder'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Şiddet Seviyesi:'),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'low', label: Text('Düşük')),
                  ButtonSegment(value: 'medium', label: Text('Orta')),
                  ButtonSegment(value: 'high', label: Text('Yüksek')),
                ],
                selected: {severity},
                onSelectionChanged: (s) {
                  setDialogState(() => severity = s.first);
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: messageController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Mesaj (opsiyonel)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  await _api.createAlert(
                    severity: severity,
                    message: messageController.text.isNotEmpty
                        ? messageController.text
                        : null,
                  );
                  _loadData();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Uyarı gönderildi')),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Hata: $e')),
                    );
                  }
                }
              },
              child: const Text('Gönder'),
            ),
          ],
        ),
      ),
    );
  }
}
