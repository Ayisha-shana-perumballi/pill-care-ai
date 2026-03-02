class AlertModel {
  final String id;
  final String medicationId;
  final String type; // missed, delayed, low_stock, refill_request, expired
  final String patientEmail;
  final String message;
  final DateTime createdAt;
  bool isResolved;

  AlertModel({
    required this.id,
    required this.medicationId,
    required this.type,
    this.patientEmail = '',
    this.message = '',
    DateTime? createdAt,
    this.isResolved = false,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'medicationId': medicationId,
        'type': type,
        'patientEmail': patientEmail,
        'message': message,
        'createdAt': createdAt.toIso8601String(),
        'isResolved': isResolved,
      };

  factory AlertModel.fromJson(Map<String, dynamic> json) => AlertModel(
        id: json['id'],
        medicationId: json['medicationId'] ?? '',
        type: json['type'] ?? 'missed',
        patientEmail: json['patientEmail'] ?? '',
        message: json['message'] ?? '',
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : DateTime.now(),
        isResolved: json['isResolved'] ?? false,
      );
}