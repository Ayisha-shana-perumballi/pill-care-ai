import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../models/medication_model.dart';
import '../models/alert_model.dart';
import '../models/change_request_model.dart';

class CaregiverAlerts extends StatelessWidget {
  const CaregiverAlerts({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final pending = appState.pendingRequests;
    final refillAlerts = appState.refillAlerts;
    final missedDelayed = appState.missedDelayedAlerts;
    final pendingChanges = appState.pendingChangeRequests;

    // Trigger auto-check
    WidgetsBinding.instance.addPostFrameCallback((_) {
      appState.checkAndGenerateAlerts();
    });

    final hasAny = pending.isNotEmpty ||
        refillAlerts.isNotEmpty ||
        missedDelayed.isNotEmpty ||
        pendingChanges.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              const Text(
                "Alerts & Approvals",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                "Monitor patient medication events and approvals",
                style: TextStyle(color: Colors.grey),
              ),

              const SizedBox(height: 25),

              if (!hasAny)
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_outline,
                            size: 70, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        const Text(
                          "No pending alerts",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "All patient medication events have been handled.",
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView(
                    children: [
                      // ── Missed / Delayed / Expired alerts ──
                      if (missedDelayed.isNotEmpty) ...[
                        Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded,
                                color: Colors.red, size: 18),
                            const SizedBox(width: 6),
                            const Text(
                              "Patient Alerts",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.red,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.red.shade50,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                "${missedDelayed.length}",
                                style: TextStyle(
                                  color: Colors.red.shade700,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ...missedDelayed.map((alert) =>
                            _CaregiverMissedCard(alert: alert)),
                        const SizedBox(height: 20),
                      ],

                      // ── Refill alerts ──
                      if (refillAlerts.isNotEmpty) ...[
                        const Text(
                          "Refill Requests",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...refillAlerts.map((alert) {
                          MedicationRecord? med;
                          try {
                            med = appState.medications.firstWhere(
                                (m) => m.id == alert.medicationId);
                          } catch (_) {
                            med = null;
                          }
                          final patient =
                              appState.findUserByEmail(alert.patientEmail);
                          final patientName =
                              patient?.name ?? alert.patientEmail;

                          return _RefillAlertCard(
                            alert: alert,
                            med: med,
                            patientName: patientName,
                          );
                        }),
                        const SizedBox(height: 20),
                      ],

                      // ── Medication approval section ──
                      if (pending.isNotEmpty) ...[
                        const Text(
                          "Medication Approvals",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...pending.map((med) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _ApprovalCard(med: med),
                            )),
                        const SizedBox(height: 20),
                      ],

                      // ── AI Change Request approvals ──
                      if (pendingChanges.isNotEmpty) ...[
                        Row(
                          children: [
                            const Icon(Icons.auto_fix_high,
                                color: Color(0xFF6A5AE0), size: 18),
                            const SizedBox(width: 6),
                            const Text(
                              "AI Change Requests",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF6A5AE0),
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFF6A5AE0).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                "${pendingChanges.length}",
                                style: const TextStyle(
                                  color: Color(0xFF6A5AE0),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ...pendingChanges.map((req) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _ChangeRequestCard(request: req),
                            )),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ═══════════════ CAREGIVER MISSED/DELAYED CARD ═══════════════

class _CaregiverMissedCard extends StatelessWidget {
  final AlertModel alert;
  const _CaregiverMissedCard({required this.alert});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context, listen: false);
    final patient = appState.findUserByEmail(alert.patientEmail);
    final patientName = patient?.name ?? alert.patientEmail;

    Color color;
    IconData icon;
    String label;

    switch (alert.type) {
      case 'missed':
        color = Colors.red;
        icon = Icons.error_outline;
        label = 'MISSED';
        break;
      case 'delayed':
        color = Colors.orange;
        icon = Icons.schedule;
        label = 'DELAYED';
        break;
      case 'expired':
        color = Colors.purple;
        icon = Icons.event_busy;
        label = 'COURSE ENDED';
        break;
      default:
        color = Colors.grey;
        icon = Icons.notifications;
        label = alert.type.toUpperCase();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(color: Colors.grey.shade100, blurRadius: 8),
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
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                patientName,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            alert.message,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _timeAgo(alert.createdAt),
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                appState.resolveAlert(alert.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Alert acknowledged"),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: color.withOpacity(0.3)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              icon: Icon(Icons.check, size: 16, color: color),
              label: Text("Acknowledge",
                  style: TextStyle(color: color, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}

/// ═══════════════ REFILL ALERT CARD ═══════════════

class _RefillAlertCard extends StatelessWidget {
  final AlertModel alert;
  final MedicationRecord? med;
  final String patientName;

  const _RefillAlertCard({
    required this.alert,
    required this.med,
    required this.patientName,
  });

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context, listen: false);
    final isRefillRequest = alert.type == 'refill_request';
    final color = isRefillRequest ? Colors.orange : Colors.amber;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isRefillRequest
                          ? Icons.replay
                          : Icons.warning_amber_rounded,
                      color: color,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isRefillRequest ? "REFILL REQUEST" : "LOW STOCK",
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                "From: $patientName",
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            med?.name ?? "Unknown Medicine",
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            alert.message,
            style: const TextStyle(color: Colors.grey),
          ),
          if (med != null) ...[
            const SizedBox(height: 8),
            // Stock progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: med!.totalQuantity > 0
                    ? med!.remainingQuantity / med!.totalQuantity
                    : 0,
                minHeight: 8,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(
                  med!.remainingQuantity <= 0
                      ? Colors.red
                      : Colors.orange,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              "${med!.remainingQuantity}/${med!.totalQuantity} doses remaining",
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: med != null
                  ? () async {
                      await appState.confirmRefill(med!.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                "${med!.name} refilled to ${med!.totalQuantity} doses"),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    }
                  : null,
              icon: const Icon(Icons.check, size: 18),
              label: const Text("Confirm Refill"),
            ),
          ),
        ],
      ),
    );
  }
}

class _ApprovalCard extends StatelessWidget {
  final MedicationRecord med;
  const _ApprovalCard({required this.med});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context, listen: false);
    final isAddRequest = med.isPendingAdd;
    final patient = appState.findUserByEmail(med.patientEmail);
    final patientName = patient?.name ?? med.patientEmail;

    final color = isAddRequest ? Colors.orange : Colors.red;
    final icon = isAddRequest ? Icons.add_circle_outline : Icons.delete_outline;
    final label = isAddRequest ? "ADD REQUEST" : "DELETE REQUEST";

    final timeStr =
        "${med.scheduledTime.hour.toString().padLeft(2, '0')}:${med.scheduledTime.minute.toString().padLeft(2, '0')}";

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 10,
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: color, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      label,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                "From: $patientName",
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Text(
            med.name,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            "${med.dosage} • Scheduled: $timeStr",
            style: const TextStyle(color: Colors.grey),
          ),

          const SizedBox(height: 6),

          Text(
            isAddRequest
                ? "Patient wants to add this medication."
                : "Patient wants to delete this medication.",
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontStyle: FontStyle.italic,
            ),
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () async {
                    if (isAddRequest) {
                      await appState.approveMedication(med.id);
                    } else {
                      await appState.approveDeleteMedication(med.id);
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(isAddRequest
                              ? "${med.name} approved!"
                              : "${med.name} deleted!"),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text("Approve"),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.red.shade300),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () async {
                    if (isAddRequest) {
                      await appState.rejectMedication(med.id);
                    } else {
                      await appState.rejectDeleteMedication(med.id);
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(isAddRequest
                              ? "${med.name} rejected"
                              : "Deletion of ${med.name} rejected"),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  icon: Icon(Icons.close, size: 18,
                      color: Colors.red.shade300),
                  label: Text("Reject",
                      style: TextStyle(color: Colors.red.shade300)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
/// ═══════════════ AI CHANGE REQUEST CARD ═══════════════

class _ChangeRequestCard extends StatelessWidget {
  final ChangeRequest request;
  const _ChangeRequestCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context, listen: false);
    final patient = appState.findUserByEmail(request.patientEmail);
    final patientName = patient?.name ?? request.patientEmail;

    IconData typeIcon;
    String typeLabel;
    switch (request.changeType) {
      case 'add_reminder':
        typeIcon = Icons.notifications_active;
        typeLabel = 'Add Reminder';
        break;
      case 'adjust_timing':
        typeIcon = Icons.tune;
        typeLabel = 'Adjust Timing';
        break;
      default:
        typeIcon = Icons.schedule;
        typeLabel = 'Time Change';
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF6A5AE0).withOpacity(0.2),
          width: 1,
        ),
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
          // Header row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6A5AE0).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(typeIcon,
                    color: const Color(0xFF6A5AE0), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(request.medicationName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text("$patientName • $typeLabel",
                        style: const TextStyle(
                            color: Colors.grey, fontSize: 12)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_fix_high,
                        size: 12, color: Colors.amber.shade700),
                    const SizedBox(width: 4),
                    Text("AI",
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.amber.shade700)),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Description
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF6A5AE0).withOpacity(0.04),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lightbulb_outline,
                    size: 16, color: Color(0xFF8E54E9)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    request.description,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Timestamp
          Text(
            _formatTime(request.createdAt),
            style: TextStyle(
              color: Colors.grey.shade400,
              fontSize: 11,
            ),
          ),

          const SizedBox(height: 14),

          // Approve / Reject buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () {
                    appState.approveChange(request.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              "Change approved for ${request.medicationName}"),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text("Approve"),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.red.shade300),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () {
                    appState.rejectChange(request.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              "Change rejected for ${request.medicationName}"),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  icon: Icon(Icons.close, size: 18,
                      color: Colors.red.shade300),
                  label: Text("Reject",
                      style: TextStyle(color: Colors.red.shade300)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final m = dt.minute.toString().padLeft(2, '0');
    final p = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day}/${dt.month}/${dt.year} $h:$m $p';
  }
}