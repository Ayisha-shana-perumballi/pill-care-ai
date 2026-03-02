import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../models/user_model.dart';
import '../models/medication_model.dart';
import 'caregiver_patient_detail.dart';

class CaregiverHome extends StatelessWidget {
  const CaregiverHome({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final patients = appState.linkedPatients;
    final userName = appState.currentUser?.name ?? "Caregiver";

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: SafeArea(
        child: Column(
          children: [

            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF4A6CF7), Color(0xFF8E54E9)],
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Welcome, $userName",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${patients.length} patient${patients.length != 1 ? 's' : ''} linked",
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 15),
                  const TextField(
                    decoration: InputDecoration(
                      hintText: "Search patients...",
                      filled: true,
                      fillColor: Colors.white,
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(20)),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            if (patients.isEmpty)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.people_outline,
                          size: 80, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      const Text(
                        "No patients linked yet",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 40),
                        child: Text(
                          "Ask your patients to link your email in their Settings to appear here.",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: patients.length,
                  itemBuilder: (context, index) {
                    final patient = patients[index];
                    return _PatientCard(patient: patient);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PatientCard extends StatelessWidget {
  final UserModel patient;
  const _PatientCard({required this.patient});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context, listen: false);
    final approvedMeds = appState.approvedMedsFor(patient.email);
    final todayAdherence = appState.overallAdherence(patient.email, 7);
    final lowStockCount = appState.lowStockMedsFor(patient.email).length;
    final unresolvedCount = appState.unresolvedAlertsFor(patient.email).length;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CaregiverPatientDetail(patient: patient),
          ),
        );
      },
      child: Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: const Color(0xFF4A6CF7).withOpacity(0.1),
                child: Text(
                  patient.name.isNotEmpty
                      ? patient.name[0].toUpperCase()
                      : "?",
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4A6CF7),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      patient.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      patient.email,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  "LINKED",
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 14),

          // Quick stats row
          Row(
            children: [
              _quickStat(Icons.medication, "${approvedMeds.length} meds",
                  const Color(0xFF4A6CF7)),
              const SizedBox(width: 10),
              _quickStat(
                  Icons.show_chart,
                  "${todayAdherence.toStringAsFixed(0)}% adh.",
                  todayAdherence >= 75 ? Colors.green : Colors.orange),
              if (lowStockCount > 0) ...[  
                const SizedBox(width: 10),
                _quickStat(Icons.inventory_2, "$lowStockCount low",
                    Colors.orange),
              ],
              if (unresolvedCount > 0) ...[  
                const SizedBox(width: 10),
                _quickStat(Icons.warning_amber_rounded,
                    "$unresolvedCount alerts", Colors.red),
              ],
            ],
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              _infoChip(Icons.email_outlined, patient.email),
              const SizedBox(width: 10),
              if (patient.phone != null && patient.phone!.isNotEmpty)
                _infoChip(Icons.phone_outlined, patient.phone!),
            ],
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showAddMedicineForPatient(
                      context, patient),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text("Add Medicine"),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _showPatientMeds(context, patient),
                  icon: const Icon(Icons.medication_outlined, size: 18),
                  label: const Text("View Meds"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4A6CF7),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            CaregiverPatientDetail(patient: patient),
                      ),
                    );
                  },
                  icon: const Icon(Icons.person_outline, size: 18),
                  label: const Text("Details"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6A5AE0),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
    );
  }

  Widget _quickStat(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }

  void _showAddMedicineForPatient(
      BuildContext context, UserModel patient) {
    final nameCtrl = TextEditingController();
    final dosageCtrl = TextEditingController();
    final quantityCtrl = TextEditingController(text: '30');
    TimeOfDay selectedTime = TimeOfDay.now();
    DateTime? selectedEndDate;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text("Add Medicine for ${patient.name}"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle_outline,
                          color: Colors.green, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "As a caregiver, medicines you add are approved immediately.",
                          style: TextStyle(
                              fontSize: 12, color: Colors.black54),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: "Medicine Name *",
                    prefixIcon: const Icon(Icons.medication),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: dosageCtrl,
                  decoration: InputDecoration(
                    labelText: "Dosage (e.g. 500MG) *",
                    prefixIcon: const Icon(Icons.science_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: quantityCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: "Quantity (total doses) *",
                    prefixIcon: const Icon(Icons.inventory_2_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.access_time,
                      color: Color(0xFF4A6CF7)),
                  title: Text(
                    "Time: ${selectedTime.format(ctx)}",
                    style:
                        const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: ctx,
                        initialTime: selectedTime,
                      );
                      if (picked != null) {
                        setDialogState(() => selectedTime = picked);
                      }
                    },
                    child: const Text("CHANGE"),
                  ),
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today,
                      color: Color(0xFF4A6CF7)),
                  title: Text(
                    selectedEndDate != null
                        ? "End: ${selectedEndDate!.day}/${selectedEndDate!.month}/${selectedEndDate!.year}"
                        : "End Date: Not set",
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: DateTime.now().add(const Duration(days: 7)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) {
                        setDialogState(() => selectedEndDate = picked);
                      }
                    },
                    child: Text(selectedEndDate != null ? "CHANGE" : "SET"),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.isEmpty ||
                    dosageCtrl.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text(
                            "Name and dosage are required")),
                  );
                  return;
                }

                final appState = Provider.of<AppState>(context,
                    listen: false);
                final now = DateTime.now();
                final scheduled = DateTime(
                  now.year,
                  now.month,
                  now.day,
                  selectedTime.hour,
                  selectedTime.minute,
                );

                final qty = int.tryParse(quantityCtrl.text.trim()) ?? 30;

                final med = MedicationRecord(
                  id: DateTime.now()
                      .millisecondsSinceEpoch
                      .toString(),
                  name: nameCtrl.text.trim(),
                  dosage: dosageCtrl.text.trim(),
                  scheduledTime: scheduled,
                  patientEmail: patient.email,
                  addedBy: 'caregiver',
                  endDate: selectedEndDate,
                  remainingQuantity: qty,
                  totalQuantity: qty,
                  approvalStatus: MedApprovalStatus.approved,
                );

                await appState.addMedication(med);
                if (ctx.mounted) Navigator.pop(ctx);

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          "${med.name} added for ${patient.name}"),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF4A6CF7),
              ),
              child: const Text("Add"),
            ),
          ],
        ),
      ),
    );
  }

  void _showPatientMeds(BuildContext context, UserModel patient) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Consumer<AppState>(
          builder: (ctx, appState, _) {
            final meds = appState.allMedsFor(patient.email);

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.6,
              maxChildSize: 0.9,
              minChildSize: 0.3,
              builder: (_, scrollCtrl) => Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "${patient.name}'s Medications",
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "${meds.length} medication${meds.length != 1 ? 's' : ''}",
                      style: const TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 16),
                    if (meds.isEmpty)
                      const Expanded(
                        child: Center(
                          child: Text(
                            "No medications yet",
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: ListView.separated(
                          controller: scrollCtrl,
                          itemCount: meds.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, index) {
                            final med = meds[index];
                            final timeStr =
                                "${med.scheduledTime.hour.toString().padLeft(2, '0')}:${med.scheduledTime.minute.toString().padLeft(2, '0')}";

                            String statusLabel;
                            Color statusColor;
                            if (med.isPendingAdd) {
                              statusLabel = "PENDING ADD";
                              statusColor = Colors.orange;
                            } else if (med.isPendingDelete) {
                              statusLabel = "PENDING DELETE";
                              statusColor = Colors.red;
                            } else if (med.isTaken) {
                              statusLabel = "TAKEN";
                              statusColor = Colors.green;
                            } else {
                              statusLabel = "ACTIVE";
                              statusColor =
                                  const Color(0xFF4A6CF7);
                            }

                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius:
                                    BorderRadius.circular(16),
                                border: Border.all(
                                  color: statusColor
                                      .withOpacity(0.2),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding:
                                        const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: statusColor
                                          .withOpacity(0.1),
                                      borderRadius:
                                          BorderRadius.circular(
                                              10),
                                    ),
                                    child: Icon(
                                        Icons
                                            .medication_rounded,
                                        color: statusColor,
                                        size: 20),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment
                                              .start,
                                      children: [
                                        Text(med.name,
                                            style: const TextStyle(
                                                fontWeight:
                                                    FontWeight
                                                        .bold)),
                                        Text(
                                            "${med.dosage} • $timeStr",
                                            style:
                                                const TextStyle(
                                                    color: Colors
                                                        .grey,
                                                    fontSize:
                                                        12)),
                                        if (med.endDate != null)
                                          Text(
                                            "Until: ${med.endDate!.day}/${med.endDate!.month}/${med.endDate!.year}",
                                            style: TextStyle(
                                              color: Colors.grey.shade500,
                                              fontSize: 11,
                                            ),
                                          ),
                                        Text(
                                          "${med.remainingQuantity}/${med.totalQuantity} left${med.isLowStock ? ' ⚠️' : ''}",
                                          style: TextStyle(
                                            color: med.isLowStock
                                                ? Colors.orange
                                                : Colors.grey.shade500,
                                            fontSize: 11,
                                            fontWeight: med.isLowStock
                                                ? FontWeight.w600
                                                : FontWeight.normal,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding:
                                        const EdgeInsets
                                            .symmetric(
                                            horizontal: 8,
                                            vertical: 4),
                                    decoration: BoxDecoration(
                                      color: statusColor
                                          .withOpacity(0.1),
                                      borderRadius:
                                          BorderRadius.circular(
                                              8),
                                    ),
                                    child: Text(
                                      statusLabel,
                                      style: TextStyle(
                                        color: statusColor,
                                        fontSize: 10,
                                        fontWeight:
                                            FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Caregiver can delete directly
                                  if (med.isApproved)
                                    IconButton(
                                      onPressed: () async {
                                        final confirm =
                                            await showDialog<
                                                bool>(
                                          context: context,
                                          builder: (dCtx) =>
                                              AlertDialog(
                                            title: const Text(
                                                "Delete Medication"),
                                            content: Text(
                                                "Delete ${med.name}?"),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(
                                                        dCtx,
                                                        false),
                                                child:
                                                    const Text(
                                                        "Cancel"),
                                              ),
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(
                                                        dCtx,
                                                        true),
                                                child: const Text(
                                                    "Delete",
                                                    style: TextStyle(
                                                        color: Colors
                                                            .red)),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (confirm == true) {
                                          await appState
                                              .deleteMedication(
                                                  med.id);
                                        }
                                      },
                                      icon: const Icon(
                                          Icons
                                              .delete_outline,
                                          color: Colors.red,
                                          size: 20),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _infoChip(IconData icon, String text) {
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F6FA),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.grey),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }
}