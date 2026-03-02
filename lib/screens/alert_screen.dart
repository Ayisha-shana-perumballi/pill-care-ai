import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../models/alert_model.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  bool _showResolved = false;

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final email = appState.currentUser?.email ?? '';

    // Trigger auto-check each time this screen builds
    WidgetsBinding.instance.addPostFrameCallback((_) {
      appState.checkAndGenerateAlerts();
    });

    final unresolved = appState.unresolvedAlertsFor(email);
    final all = appState.allAlertsFor(email);
    final displayList = _showResolved ? all : unresolved;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              const Text(
                "Alerts",
                style: TextStyle(
                    fontSize: 26, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 4),

              const Text(
                "Automated notifications for your medications",
                style: TextStyle(color: Colors.grey),
              ),

              const SizedBox(height: 16),

              // Toggle
              Row(
                children: [
                  _toggleChip("Active", !_showResolved, () {
                    setState(() => _showResolved = false);
                  }),
                  const SizedBox(width: 8),
                  _toggleChip("All History", _showResolved, () {
                    setState(() => _showResolved = true);
                  }),
                  const Spacer(),
                  if (unresolved.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        "${unresolved.length} active",
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 20),

              Expanded(
                child: displayList.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle_outline,
                                size: 70, color: Colors.grey.shade300),
                            const SizedBox(height: 16),
                            Text(
                              _showResolved
                                  ? "No alert history yet"
                                  : "No active alerts",
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              "You're all caught up!",
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: displayList.length,
                        itemBuilder: (context, index) {
                          final alert = displayList[index];
                          return _AlertCard(alert: alert);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toggleChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF4A6CF7) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? const Color(0xFF4A6CF7)
                : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.grey,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

// ════════════════════ ALERT CARD ════════════════════

class _AlertCard extends StatelessWidget {
  final AlertModel alert;
  const _AlertCard({required this.alert});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context, listen: false);

    Color mainColor;
    IconData icon;
    String typeLabel;

    switch (alert.type) {
      case 'missed':
        mainColor = Colors.red;
        icon = Icons.error_outline;
        typeLabel = 'MISSED';
        break;
      case 'delayed':
        mainColor = Colors.orange;
        icon = Icons.schedule;
        typeLabel = 'DELAYED';
        break;
      case 'low_stock':
        mainColor = Colors.amber.shade700;
        icon = Icons.inventory_2_outlined;
        typeLabel = 'LOW STOCK';
        break;
      case 'refill_request':
        mainColor = Colors.blue;
        icon = Icons.replay;
        typeLabel = 'REFILL PENDING';
        break;
      case 'expired':
        mainColor = Colors.purple;
        icon = Icons.event_busy;
        typeLabel = 'COURSE ENDED';
        break;
      default:
        mainColor = Colors.grey;
        icon = Icons.notifications;
        typeLabel = alert.type.toUpperCase();
    }

    final bgColor = alert.isResolved
        ? Colors.grey.shade100
        : mainColor.withOpacity(0.06);

    final timeAgo = _timeAgo(alert.createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: alert.isResolved
              ? Colors.grey.shade200
              : mainColor.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: mainColor.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: mainColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      typeLabel,
                      style: TextStyle(
                        color: alert.isResolved
                            ? Colors.grey
                            : mainColor,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      alert.message,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: alert.isResolved
                            ? Colors.grey
                            : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                timeAgo,
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),

          // Action buttons for unresolved alerts
          if (!alert.isResolved) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                // Resolve / Log Now button for missed meds
                if (alert.type == 'missed')
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        appState.resolveByLogging(
                            alert.id, alert.medicationId);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Medication logged & alert resolved"),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: mainColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding:
                            const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text("Take Now"),
                    ),
                  ),
                if (alert.type == 'missed')
                  const SizedBox(width: 10),
                // Dismiss button for all types
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      appState.resolveAlert(alert.id);
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                          color: mainColor.withOpacity(0.4)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding:
                          const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: Icon(Icons.close, size: 16, color: mainColor),
                    label: Text("Dismiss",
                        style: TextStyle(color: mainColor)),
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.check_circle, size: 14, color: Colors.grey.shade400),
                const SizedBox(width: 4),
                Text(
                  "Resolved",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade400,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ],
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