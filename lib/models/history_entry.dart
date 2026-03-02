/// A single medication history log entry.
/// Created when a med is taken, missed, or delayed.
class MedicationLogEntry {
  final String id;
  final String medicationId;
  final String medName;
  final String dosage;
  final String patientEmail;
  final DateTime scheduledTime;   // When it was supposed to be taken
  final DateTime? takenTime;      // When actually taken (null = missed)
  final String status;            // 'taken', 'missed', 'delayed'

  MedicationLogEntry({
    required this.id,
    required this.medicationId,
    required this.medName,
    required this.dosage,
    required this.patientEmail,
    required this.scheduledTime,
    this.takenTime,
    required this.status,
  });

  /// JSON serialization
  Map<String, dynamic> toJson() => {
        'id': id,
        'medicationId': medicationId,
        'medName': medName,
        'dosage': dosage,
        'patientEmail': patientEmail,
        'scheduledTime': scheduledTime.toIso8601String(),
        'takenTime': takenTime?.toIso8601String(),
        'status': status,
      };

  factory MedicationLogEntry.fromJson(Map<String, dynamic> json) =>
      MedicationLogEntry(
        id: json['id'] ?? '',
        medicationId: json['medicationId'] ?? '',
        medName: json['medName'] ?? '',
        dosage: json['dosage'] ?? '',
        patientEmail: json['patientEmail'] ?? '',
        scheduledTime: DateTime.parse(json['scheduledTime']),
        takenTime: json['takenTime'] != null
            ? DateTime.parse(json['takenTime'])
            : null,
        status: json['status'] ?? 'missed',
      );
}
