import 'health_record.dart';
import 'seizure_alert.dart';

class Dashboard {
  final String patientName;
  final HealthRecord? latestHealth;
  final List<SeizureAlert> recentAlerts;
  final int seizureCountLast7Days;
  final String currentRiskLevel;

  Dashboard({
    required this.patientName,
    this.latestHealth,
    required this.recentAlerts,
    required this.seizureCountLast7Days,
    required this.currentRiskLevel,
  });

  factory Dashboard.fromJson(Map<String, dynamic> json) {
    return Dashboard(
      patientName: json['patient_name'],
      latestHealth: json['latest_health'] != null
          ? HealthRecord.fromJson(json['latest_health'])
          : null,
      recentAlerts: (json['recent_alerts'] as List)
          .map((a) => SeizureAlert.fromJson(a))
          .toList(),
      seizureCountLast7Days: json['seizure_count_last_7_days'],
      currentRiskLevel: json['current_risk_level'],
    );
  }

  String get riskLevelDisplayName {
    switch (currentRiskLevel) {
      case 'low':
        return 'Düşük';
      case 'medium':
        return 'Orta';
      case 'high':
        return 'Yüksek';
      case 'critical':
        return 'Kritik';
      default:
        return currentRiskLevel;
    }
  }
}
