class HealthRecord {
  final int id;
  final int patientId;
  final String timestamp;
  final double? heartRate;
  final double? stressLevel;
  final double? sleepHours;
  final double? seizureRiskScore;
  final String? notes;
  final String? eegPrediction;
  final double? eegConfidence;

  HealthRecord({
    required this.id,
    required this.patientId,
    required this.timestamp,
    this.heartRate,
    this.stressLevel,
    this.sleepHours,
    this.seizureRiskScore,
    this.notes,
    this.eegPrediction,
    this.eegConfidence,
  });

  factory HealthRecord.fromJson(Map<String, dynamic> json) {
    return HealthRecord(
      id: json['id'],
      patientId: json['patient_id'],
      timestamp: json['timestamp'],
      heartRate: json['heart_rate']?.toDouble(),
      stressLevel: json['stress_level']?.toDouble(),
      sleepHours: json['sleep_hours']?.toDouble(),
      seizureRiskScore: json['seizure_risk_score']?.toDouble(),
      notes: json['notes'],
      eegPrediction: json['eeg_prediction'],
      eegConfidence: json['eeg_confidence']?.toDouble(),
    );
  }
}
