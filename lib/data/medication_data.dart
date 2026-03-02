import 'package:pillcare_app/models/medication_model.dart';

final List<MedicationRecord> medicationRecords = [
  MedicationRecord(
    id: '1',
    name: "Metformin",
    dosage: "500mg",
    scheduledTime: DateTime.now().subtract(const Duration(days: 1)),
    patientEmail: 'sample@patient.com',
    takenTime: DateTime.now().subtract(const Duration(days: 1, hours: -1)),
  ),
  MedicationRecord(
    id: '2',
    name: "Lisinopril",
    dosage: "10mg",
    scheduledTime: DateTime.now().subtract(const Duration(days: 2)),
    patientEmail: 'sample@patient.com',
  ),
  MedicationRecord(
    id: '3',
    name: "Atorvastatin",
    dosage: "20mg",
    scheduledTime: DateTime.now().subtract(const Duration(days: 3)),
    patientEmail: 'sample@patient.com',
    takenTime: DateTime.now().subtract(const Duration(days: 3, hours: -2)),
  ),
  MedicationRecord(
    id: '4',
    name: "Aspirin",
    dosage: "100mg",
    scheduledTime: DateTime.now().subtract(const Duration(days: 4)),
    patientEmail: 'sample@patient.com',
  ),
];