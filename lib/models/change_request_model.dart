class ChangeRequest {
  final String id;
  final String medicationId;
  final String medicationName;
  final String patientEmail;
  final String description;
  final String requestedBy; // 'patient' or 'caregiver'
  final String changeType; // 'time_change', 'add_reminder', 'adjust_timing'
  final DateTime createdAt;
  bool isApproved;
  bool isRejected;

  ChangeRequest({
    required this.id,
    required this.medicationId,
    this.medicationName = '',
    this.patientEmail = '',
    required this.description,
    required this.requestedBy,
    this.changeType = 'time_change',
    DateTime? createdAt,
    this.isApproved = false,
    this.isRejected = false,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isPending => !isApproved && !isRejected;

  Map<String, dynamic> toJson() => {
        'id': id,
        'medicationId': medicationId,
        'medicationName': medicationName,
        'patientEmail': patientEmail,
        'description': description,
        'requestedBy': requestedBy,
        'changeType': changeType,
        'createdAt': createdAt.toIso8601String(),
        'isApproved': isApproved,
        'isRejected': isRejected,
      };

  factory ChangeRequest.fromJson(Map<String, dynamic> json) => ChangeRequest(
        id: json['id'],
        medicationId: json['medicationId'] ?? '',
        medicationName: json['medicationName'] ?? '',
        patientEmail: json['patientEmail'] ?? '',
        description: json['description'] ?? '',
        requestedBy: json['requestedBy'] ?? 'patient',
        changeType: json['changeType'] ?? 'time_change',
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : DateTime.now(),
        isApproved: json['isApproved'] ?? false,
        isRejected: json['isRejected'] ?? false,
      );
}
