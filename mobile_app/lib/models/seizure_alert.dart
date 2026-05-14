class SeizureAlert {
  final int id;
  final int patientId;
  final String timestamp;
  final String alertType;
  final String severity;
  final String? message;
  final double? latitude;
  final double? longitude;
  final bool isAcknowledged;
  final int? acknowledgedBy;

  SeizureAlert({
    required this.id,
    required this.patientId,
    required this.timestamp,
    required this.alertType,
    required this.severity,
    this.message,
    this.latitude,
    this.longitude,
    this.isAcknowledged = false,
    this.acknowledgedBy,
  });

  factory SeizureAlert.fromJson(Map<String, dynamic> json) {
    return SeizureAlert(
      id: json['id'],
      patientId: json['patient_id'],
      timestamp: json['timestamp'],
      alertType: json['alert_type'],
      severity: json['severity'],
      message: json['message'],
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      isAcknowledged: json['is_acknowledged'] ?? false,
      acknowledgedBy: json['acknowledged_by'],
    );
  }

  String get severityDisplayName {
    switch (severity) {
      case 'low':
        return 'Düşük';
      case 'medium':
        return 'Orta';
      case 'high':
        return 'Yüksek';
      case 'critical':
        return 'Kritik';
      default:
        return severity;
    }
  }

  String get alertTypeDisplayName {
    switch (alertType) {
      case 'model_prediction':
        return 'Model Tahmini';
      case 'manual':
        return 'Manuel Uyarı';
      case 'sensor':
        return 'Sensör';
      default:
        return alertType;
    }
  }
}
