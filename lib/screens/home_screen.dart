import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../models/medication_model.dart';
import '../models/change_request_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {

  late AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _controller.forward();

    // Auto-check alerts whenever home screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final appState = Provider.of<AppState>(context, listen: false);
      appState.checkAndGenerateAlerts();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    final appState = Provider.of<AppState>(context);
    final user = appState.currentUser;

    // ✅ Calculate adherence safely here
    final adherence = appState.adherence;
    final progress = (adherence / 100.0).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),

      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF6A5AE0),
        onPressed: () {},
        child: const Icon(Icons.chat_bubble_outline),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              /// ================= HEADER =================
              Container(
                padding: const EdgeInsets.fromLTRB(20, 30, 20, 35),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF4A6CF7),
                      Color(0xFF8E54E9),
                    ],
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(45),
                    bottomRight: Radius.circular(45),
                  ),
                ),
                child: Column(
                  children: [

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [

                        Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Good Morning, ${user?.name ?? "User"}",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              "Logged in as: ${user?.role}",
                              style: const TextStyle(
                                  color: Colors.white70),
                            ),
                          ],
                        ),

                        /// ✅ Dynamic Progress Ring
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              height: 90,
                              width: 90,
                              child: CircularProgressIndicator(
                                value: progress,
                                strokeWidth: 8,
                                backgroundColor: Colors.white24,
                                valueColor:
                                    const AlwaysStoppedAnimation(
                                        Colors.white),
                              ),
                            ),
                            Text(
                              "${adherence.toStringAsFixed(0)}%",
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 25),

                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor:
                              const Color(0xFF4A6CF7),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(30),
                          ),
                        ),
                        onPressed: () => _showAddMedicineDialog(context),
                        icon: const Icon(Icons.add),
                        label: const Text("ADD MEDICINE"),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  "Today's Medications",
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(height: 15),

              // Dynamic medication list
              ..._buildMedicationList(context, appState),

              const SizedBox(height: 25),

              // Dynamic refill counter
              Builder(
                builder: (context) {
                  final email = appState.currentUser?.email ?? '';
                  final lowStockMeds = appState.lowStockMedsFor(email);
                  final lowCount = lowStockMeds.length;

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: GestureDetector(
                      onTap: () {
                        appState.goToCalendarRefill();
                      },
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: lowCount > 0
                              ? Colors.orange.shade50
                              : Colors.green.shade50,
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.inventory_2,
                              color: lowCount > 0
                                  ? Colors.orange
                                  : Colors.green,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                lowCount > 0
                                    ? "Refill Counter\n$lowCount medicine${lowCount > 1 ? 's' : ''} low stock"
                                    : "Refill Counter\nAll medicines stocked",
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                            if (lowCount > 0)
                              const Icon(Icons.arrow_forward_ios, size: 16),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 20),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.circular(25),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.battery_full,
                          color: Colors.green),
                      SizedBox(width: 12),
                      Text(
                        "88%  |  Battery  |  Just now",
                        style: TextStyle(
                            fontWeight:
                                FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 25),

              /// ================= AI HEALTH INSIGHTS CARD =================
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _AIInsightsCard(),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildMedicationList(BuildContext context, AppState appState) {
    final email = appState.currentUser?.email ?? '';
    final allMeds = appState.allMedsFor(email);

    if (allMeds.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
          child: Center(
            child: Column(
              children: [
                Icon(Icons.medication_outlined,
                    size: 60, color: Colors.grey.shade300),
                const SizedBox(height: 12),
                const Text(
                  "No medications yet.\nTap ADD MEDICINE to get started.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ];
    }

    return allMeds.map((med) {
      final timeStr =
          "${med.scheduledTime.hour.toString().padLeft(2, '0')}:${med.scheduledTime.minute.toString().padLeft(2, '0')}";

      Color statusColor;
      String statusText;
      IconData statusIcon;

      if (med.isPendingAdd) {
        statusColor = Colors.orange;
        statusText = "PENDING APPROVAL";
        statusIcon = Icons.hourglass_top;
      } else if (med.isPendingDelete) {
        statusColor = Colors.red.shade300;
        statusText = "DELETE PENDING";
        statusIcon = Icons.delete_outline;
      } else if (med.isTaken) {
        statusColor = Colors.green;
        statusText = "TAKEN";
        statusIcon = Icons.check_circle;
      } else if (med.isMissed) {
        statusColor = Colors.red;
        statusText = "MISSED";
        statusIcon = Icons.error_outline;
      } else {
        statusColor = const Color(0xFF4A6CF7);
        statusText = "LOG NOW";
        statusIcon = Icons.play_circle_outline;
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: med.isPendingAdd
                ? Border.all(color: Colors.orange.shade200, width: 1.5)
                : med.isPendingDelete
                    ? Border.all(color: Colors.red.shade200, width: 1.5)
                    : null,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.medication_rounded,
                        color: statusColor),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(med.name,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15)),
                        const SizedBox(height: 4),
                        Text("${med.dosage} • $timeStr",
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 13)),
                        if (med.endDate != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            "Until: ${med.endDate!.day}/${med.endDate!.month}/${med.endDate!.year}",
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (med.isApproved && !med.isTaken && !med.isMissed)
                    GestureDetector(
                      onTap: () => appState.logMedication(med.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4A6CF7),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(statusIcon,
                                color: Colors.white, size: 16),
                            const SizedBox(width: 4),
                            Text(statusText,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon,
                              color: statusColor, size: 14),
                          const SizedBox(width: 4),
                          Text(statusText,
                              style: TextStyle(
                                  color: statusColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                ],
              ),

              // Delete button row (only for approved meds)
              if (med.isApproved) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    // Remaining quantity indicator
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: med.isLowStock
                            ? Colors.orange.shade50
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            med.isLowStock
                                ? Icons.warning_amber_rounded
                                : Icons.inventory_2_outlined,
                            size: 14,
                            color: med.isLowStock
                                ? Colors.orange
                                : Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "${med.remainingQuantity}/${med.totalQuantity} left",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: med.isLowStock
                                  ? Colors.orange.shade700
                                  : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    // Refill request button (shows when low stock)
                    if (med.isLowStock && !med.refillRequested)
                      TextButton.icon(
                        onPressed: () async {
                          await appState.requestRefill(med.id);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    "Refill requested for ${med.name}"),
                                backgroundColor: Colors.orange,
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.replay,
                            color: Colors.orange, size: 16),
                        label: const Text("Request Refill",
                            style: TextStyle(
                                color: Colors.orange, fontSize: 12)),
                      )
                    else if (med.refillRequested)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.hourglass_top,
                                size: 14, color: Colors.blue),
                            SizedBox(width: 4),
                            Text("Refill Pending",
                                style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.blue,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    TextButton.icon(
                      onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text("Delete Medication"),
                          content: Text(
                              "Request deletion of ${med.name}?\n\nYour caregiver must approve this."),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.pop(ctx, false),
                              child: const Text("Cancel"),
                            ),
                            TextButton(
                              onPressed: () =>
                                  Navigator.pop(ctx, true),
                              child: const Text("Delete",
                                  style:
                                      TextStyle(color: Colors.red)),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        // If no caregiver linked, delete directly
                        final hasCaregiver = appState
                                .currentUser?.linkedCaregiverEmail !=
                            null;
                        if (hasCaregiver) {
                          await appState
                              .requestDeleteMedication(med.id);
                        } else {
                          await appState.deleteMedication(med.id);
                        }
                      }
                    },
                    icon: const Icon(Icons.delete_outline,
                        color: Colors.red, size: 18),
                    label: const Text("Delete",
                        style: TextStyle(
                            color: Colors.red, fontSize: 13)),
                  ),
                  ],
                ),
              ],
            ],
          ),
        ),
      );
    }).toList();
  }

  void _showLowStockSheet(
      BuildContext context, List<MedicationRecord> lowStockMeds) {
    final appState = Provider.of<AppState>(context, listen: false);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            const Text(
              "Low Stock Medicines",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              "${lowStockMeds.length} medicine${lowStockMeds.length != 1 ? 's' : ''} running low",
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ...lowStockMeds.map((med) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.medication_rounded,
                          color: Colors.orange),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(med.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            Text(
                              "${med.remainingQuantity}/${med.totalQuantity} doses remaining",
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      if (!med.refillRequested)
                        TextButton(
                          onPressed: () async {
                            await appState.requestRefill(med.id);
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      "Refill requested for ${med.name}"),
                                  backgroundColor: Colors.orange,
                                ),
                              );
                            }
                          },
                          child: const Text("REFILL",
                              style: TextStyle(
                                  color: Colors.orange,
                                  fontWeight: FontWeight.bold)),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text("PENDING",
                              style: TextStyle(
                                  color: Colors.blue,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  void _showAddMedicineDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final dosageCtrl = TextEditingController();
    final quantityCtrl = TextEditingController(text: '30');
    TimeOfDay selectedTime = TimeOfDay.now();
    DateTime? selectedEndDate;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text("Add Medicine"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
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
                    style: const TextStyle(fontWeight: FontWeight.w600),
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
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          color: Colors.orange.shade700, size: 18),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          "If you have a linked caregiver, they will need to approve this medication.",
                          style: TextStyle(
                              fontSize: 12, color: Colors.black54),
                        ),
                      ),
                    ],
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
                if (nameCtrl.text.isEmpty || dosageCtrl.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content:
                            Text("Name and dosage are required")),
                  );
                  return;
                }

                final appState =
                    Provider.of<AppState>(context, listen: false);
                final user = appState.currentUser!;
                final now = DateTime.now();
                final scheduled = DateTime(
                  now.year,
                  now.month,
                  now.day,
                  selectedTime.hour,
                  selectedTime.minute,
                );

                final hasCaregiver =
                    user.linkedCaregiverEmail != null;

                final qty = int.tryParse(quantityCtrl.text.trim()) ?? 30;

                final med = MedicationRecord(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: nameCtrl.text.trim(),
                  dosage: dosageCtrl.text.trim(),
                  scheduledTime: scheduled,
                  patientEmail: user.email,
                  addedBy: 'patient',
                  endDate: selectedEndDate,
                  remainingQuantity: qty,
                  totalQuantity: qty,
                  approvalStatus: hasCaregiver
                      ? MedApprovalStatus.pendingAdd
                      : MedApprovalStatus.approved,
                );

                await appState.addMedication(med);
                if (ctx.mounted) Navigator.pop(ctx);

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(hasCaregiver
                          ? "${med.name} added — waiting caregiver approval"
                          : "${med.name} added successfully!"),
                      backgroundColor:
                          hasCaregiver ? Colors.orange : Colors.green,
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
}

/// ═══════════════════════════════════════════════════════════════
/// AI HEALTH INSIGHTS CARD — dynamic, gradient, with Apply Change
/// ═══════════════════════════════════════════════════════════════
class _AIInsightsCard extends StatefulWidget {
  @override
  State<_AIInsightsCard> createState() => _AIInsightsCardState();
}

class _AIInsightsCardState extends State<_AIInsightsCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final insight = appState.generateAIInsight();
    final email = appState.currentUser?.email ?? '';
    final approved = appState.approvedMedsFor(email);
    final pendingChanges = appState.pendingChangesFor(email);
    final allChanges = appState.allChangesFor(email);

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4A6CF7), Color(0xFF8E54E9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4A6CF7).withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.auto_awesome,
                      color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    "AI Health Insights",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _expanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ── Insight text ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              _expanded ? insight : _truncate(insight, 120),
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ── Pending change request badge (patient view) ──
          if (pendingChanges.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.amber.withOpacity(0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.hourglass_top,
                        color: Colors.amberAccent, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "${pendingChanges.length} change${pendingChanges.length > 1 ? 's' : ''} waiting for caregiver approval",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ── Recently resolved changes ──
          if (allChanges.where((c) => c.isApproved || c.isRejected).isNotEmpty &&
              _expanded) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Recent Decisions",
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  ...allChanges
                      .where((c) => c.isApproved || c.isRejected)
                      .take(3)
                      .map((c) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                Icon(
                                  c.isApproved
                                      ? Icons.check_circle
                                      : Icons.cancel,
                                  color: c.isApproved
                                      ? Colors.greenAccent
                                      : Colors.redAccent,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    "${c.medicationName}: ${c.isApproved ? 'Approved' : 'Rejected'}",
                                    style: const TextStyle(
                                        color: Colors.white60,
                                        fontSize: 12),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          )),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),

          // ── Apply Change Button ──
          if (approved.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _showApplyChangeSheet(context, appState),
                  icon: const Icon(Icons.auto_fix_high, size: 18),
                  label: const Text("Apply AI Suggestion"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF4A6CF7),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            )
          else
            const SizedBox(height: 20),
        ],
      ),
    );
  }

  String _truncate(String text, int max) {
    final firstLine = text.split('\n\n').first;
    if (firstLine.length <= max) return firstLine;
    return '${firstLine.substring(0, max)}...';
  }

  void _showApplyChangeSheet(BuildContext context, AppState appState) {
    final email = appState.currentUser?.email ?? '';
    final approved = appState.approvedMedsFor(email);
    final role = appState.userRole;
    final hasCaregiver =
        appState.currentUser?.linkedCaregiverEmail != null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.55,
          minChildSize: 0.35,
          maxChildSize: 0.8,
          expand: false,
          builder: (_, scrollCtrl) {
            return Padding(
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
                  const Row(
                    children: [
                      Icon(Icons.auto_fix_high,
                          color: Color(0xFF4A6CF7)),
                      SizedBox(width: 10),
                      Text("AI Suggestions",
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Select a suggestion to apply. ${hasCaregiver ? 'Your caregiver must approve changes.' : 'Changes apply immediately.'}",
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollCtrl,
                      itemCount: approved.length,
                      itemBuilder: (_, i) {
                        final med = approved[i];
                        final suggestion =
                            appState.generateAIChangeSuggestion(med);
                        final hasPending =
                            appState.hasPendingChangeFor(med.id, email);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: hasPending
                                ? Colors.amber.shade50
                                : Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: hasPending
                                ? Border.all(
                                    color: Colors.amber.shade200, width: 1)
                                : null,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.shade100,
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF4A6CF7)
                                          .withOpacity(0.1),
                                      borderRadius:
                                          BorderRadius.circular(10),
                                    ),
                                    child: const Icon(
                                        Icons.medication_rounded,
                                        color: Color(0xFF4A6CF7),
                                        size: 18),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(med.name,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14)),
                                        Text(med.dosage,
                                            style: const TextStyle(
                                                color: Colors.grey,
                                                fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  if (hasPending)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.amber.shade100,
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                      child: const Text("PENDING",
                                          style: TextStyle(
                                              color: Colors.amber,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold)),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF4A6CF7)
                                      .withOpacity(0.04),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.lightbulb_outline,
                                        size: 16,
                                        color: Color(0xFF8E54E9)),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        suggestion,
                                        style: const TextStyle(
                                            fontSize: 12.5, height: 1.4),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (!hasPending)
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: () {
                                      appState.requestChange(
                                          med.id, suggestion, role);
                                      Navigator.pop(ctx);
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(hasCaregiver
                                              ? "Change requested — waiting for caregiver approval"
                                              : "Change applied successfully!"),
                                          backgroundColor: hasCaregiver
                                              ? Colors.orange
                                              : Colors.green,
                                        ),
                                      );
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          const Color(0xFF4A6CF7),
                                      padding:
                                          const EdgeInsets.symmetric(
                                              vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: Text(
                                      hasCaregiver
                                          ? "Request Change"
                                          : "Apply Change",
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                )
                              else
                                const Center(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.hourglass_top,
                                          size: 14, color: Colors.amber),
                                      SizedBox(width: 6),
                                      Text(
                                        "Waiting for caregiver approval",
                                        style: TextStyle(
                                            color: Colors.amber,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
