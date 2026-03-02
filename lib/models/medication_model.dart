/// Approval status for medication actions
enum MedApprovalStatus {
  approved,        // Visible and active
  pendingAdd,      // Patient added, waiting caregiver approval
  pendingDelete,   // Patient requested deletion, waiting caregiver approval
}

class MedicationRecord {
  final String id;                 // Unique identifier
  final String name;
  final String dosage;
  final DateTime scheduledTime;
  final String patientEmail;       // Which patient this belongs to
  final String addedBy;            // 'patient' or 'caregiver'
  final DateTime? endDate;         // Date until which medicine should be continued

  // Refill tracking
  int remainingQuantity;           // Pills/doses left
  int totalQuantity;               // Total pills when full/refilled
  int refillThreshold;             // Alert when remaining <= this
  bool refillRequested;            // Patient has requested a refill

  DateTime? takenTime;
  MedApprovalStatus approvalStatus;

  MedicationRecord({
    required this.id,
    required this.name,
    required this.dosage,
    required this.scheduledTime,
    required this.patientEmail,
    this.addedBy = 'patient',
    this.endDate,
    this.remainingQuantity = 30,
    this.totalQuantity = 30,
    this.refillThreshold = 5,
    this.refillRequested = false,
    this.takenTime,
    this.approvalStatus = MedApprovalStatus.pendingAdd,
  });

  /// ---------------- STATUS CHECKS ----------------

  bool get isTaken => takenTime != null;

  bool get isApproved => approvalStatus == MedApprovalStatus.approved;

  bool get isPendingAdd => approvalStatus == MedApprovalStatus.pendingAdd;

  bool get isPendingDelete => approvalStatus == MedApprovalStatus.pendingDelete;

  bool get isMissed =>
      takenTime == null &&
      isApproved &&
      DateTime.now().isAfter(scheduledTime);

  bool get isUpcoming =>
      isApproved &&
      DateTime.now().isBefore(scheduledTime);

  bool get isDelayed {
    if (takenTime == null) return false;
    return takenTime!.isAfter(scheduledTime);
  }

  /// Refill helpers
  bool get isLowStock => remainingQuantity <= refillThreshold;

  bool get isOutOfStock => remainingQuantity <= 0;

  /// ---------------- LOG MEDICATION ----------------

  void markAsTaken() {
    takenTime = DateTime.now();
  }

  /// ---------------- JSON ----------------

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'dosage': dosage,
        'scheduledTime': scheduledTime.toIso8601String(),
        'patientEmail': patientEmail,
        'addedBy': addedBy,
        'endDate': endDate?.toIso8601String(),
        'remainingQuantity': remainingQuantity,
        'totalQuantity': totalQuantity,
        'refillThreshold': refillThreshold,
        'refillRequested': refillRequested,
        'takenTime': takenTime?.toIso8601String(),
        'approvalStatus': approvalStatus.index,
      };

  factory MedicationRecord.fromJson(Map<String, dynamic> json) =>
      MedicationRecord(
        id: json['id'],
        name: json['name'],
        dosage: json['dosage'],
        scheduledTime: DateTime.parse(json['scheduledTime']),
        patientEmail: json['patientEmail'] ?? '',
        addedBy: json['addedBy'] ?? 'patient',
        endDate: json['endDate'] != null
            ? DateTime.parse(json['endDate'])
            : null,
        remainingQuantity: json['remainingQuantity'] ?? 30,
        totalQuantity: json['totalQuantity'] ?? 30,
        refillThreshold: json['refillThreshold'] ?? 5,
        refillRequested: json['refillRequested'] ?? false,
        takenTime: json['takenTime'] != null
            ? DateTime.parse(json['takenTime'])
            : null,
        approvalStatus:
            MedApprovalStatus.values[json['approvalStatus'] ?? 0],
      );
}