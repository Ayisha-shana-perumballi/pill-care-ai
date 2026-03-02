import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../models/user_model.dart';
import '../models/medication_model.dart';
import '../models/history_entry.dart';

class CaregiverPatientDetail extends StatefulWidget {
  final UserModel patient;
  const CaregiverPatientDetail({super.key, required this.patient});

  @override
  State<CaregiverPatientDetail> createState() =>
      _CaregiverPatientDetailState();
}

class _CaregiverPatientDetailState extends State<CaregiverPatientDetail> {
  int _rangeDays = 7;

  static const _dayLetters = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  String _fmtTime(DateTime t) {
    final h = t.hour > 12 ? t.hour - 12 : (t.hour == 0 ? 12 : t.hour);
    final m = t.minute.toString().padLeft(2, '0');
    final p = t.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $p';
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final patient = widget.patient;
    final email = patient.email;

    // Data
    final allMeds = appState.allMedsFor(email);
    final approvedMeds = appState.approvedMedsFor(email);
    final todayMeds = _todayMeds(approvedMeds);
    final lowStock = appState.lowStockMedsFor(email);
    final weeklyData = appState.weeklyAdherenceData(email, _rangeDays);
    final adherence = appState.overallAdherence(email, _rangeDays);
    final history = appState.historyFor(email);
    final unresolvedAlerts = appState.unresolvedAlertsFor(email);

    // Stats from history
    final totalTaken = history.where((h) => h.status == 'taken').length;
    final totalMissed = history.where((h) => h.status == 'missed').length;
    final totalDelayed = history.where((h) => h.status == 'delayed').length;
    final streak = _calcStreak(history);

    // Group history by day (newest first, limit 10 days)
    final grouped = <DateTime, List<MedicationLogEntry>>{};
    for (final entry in history) {
      final day = DateTime(entry.scheduledTime.year,
          entry.scheduledTime.month, entry.scheduledTime.day);
      grouped.putIfAbsent(day, () => []).add(entry);
    }
    final sortedDays = grouped.keys.toList()
      ..sort((a, b) => b.compareTo(a));
    final displayDays = sortedDays.take(10).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: CustomScrollView(
        slivers: [
          /// ═════════ APP BAR ═════════
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF4A6CF7), Color(0xFF8E54E9)],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Avatar
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: Colors.white.withOpacity(0.2),
                          child: Text(
                            patient.name.isNotEmpty
                                ? patient.name[0].toUpperCase()
                                : "?",
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                patient.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                patient.email,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 13),
                              ),
                              if (patient.phone != null &&
                                  patient.phone!.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  patient.phone!,
                                  style: const TextStyle(
                                      color: Colors.white60, fontSize: 12),
                                ),
                              ],
                            ],
                          ),
                        ),
                        // Quick adherence ring
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 56,
                              height: 56,
                              child: CircularProgressIndicator(
                                value: (adherence / 100).clamp(0.0, 1.0),
                                strokeWidth: 5,
                                backgroundColor: Colors.white24,
                                valueColor: AlwaysStoppedAnimation(
                                  adherence >= 80
                                      ? Colors.greenAccent
                                      : adherence >= 50
                                          ? Colors.orangeAccent
                                          : Colors.redAccent,
                                ),
                              ),
                            ),
                            Text(
                              "${adherence.toStringAsFixed(0)}%",
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            backgroundColor: const Color(0xFF4A6CF7),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// ═════════ QUICK STATS ═════════
                  Row(
                    children: [
                      _statCard("Meds", "${approvedMeds.length}",
                          const Color(0xFF4A6CF7), Icons.medication),
                      const SizedBox(width: 8),
                      _statCard("Taken", "$totalTaken", Colors.green,
                          Icons.check_circle),
                      const SizedBox(width: 8),
                      _statCard("Missed", "$totalMissed", Colors.red,
                          Icons.cancel),
                      const SizedBox(width: 8),
                      _statCard(
                          "Streak",
                          "${streak}d",
                          Colors.deepPurple,
                          Icons.local_fire_department),
                    ],
                  ),

                  const SizedBox(height: 20),

                  /// ═════════ ALERT BADGES ═════════
                  if (unresolvedAlerts.isNotEmpty ||
                      lowStock.isNotEmpty) ...[
                    Row(
                      children: [
                        if (unresolvedAlerts.isNotEmpty)
                          _alertBadge(
                            "${unresolvedAlerts.length} active alert${unresolvedAlerts.length > 1 ? 's' : ''}",
                            Colors.red,
                            Icons.warning_amber_rounded,
                          ),
                        if (unresolvedAlerts.isNotEmpty &&
                            lowStock.isNotEmpty)
                          const SizedBox(width: 8),
                        if (lowStock.isNotEmpty)
                          _alertBadge(
                            "${lowStock.length} low stock",
                            Colors.orange,
                            Icons.inventory_2,
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],

                  /// ═════════ ADHERENCE CHART ═════════
                  Row(
                    children: [
                      const Text(
                        "Adherence Trend",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      _rangeChip("7D", 7),
                      const SizedBox(width: 6),
                      _rangeChip("30D", 30),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF3B5BDB), Color(0xFF5C7CFA)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              "${adherence.toStringAsFixed(0)}% ${_adherenceLabel(adherence)}",
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              "Last $_rangeDays days",
                              style: const TextStyle(
                                  color: Colors.white54, fontSize: 11),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 150,
                          child: weeklyData
                                  .every((d) => (d['percent'] as double) < 0)
                              ? const Center(
                                  child: Text(
                                    "No history data yet",
                                    style: TextStyle(
                                        color: Colors.white54),
                                  ),
                                )
                              : _rangeDays <= 7
                                  ? _buildLineChart(weeklyData)
                                  : _buildBarChart(weeklyData),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  /// ═════════ TODAY'S MEDICATIONS ═════════
                  _sectionHeader("Today's Medications", todayMeds.length),
                  const SizedBox(height: 8),

                  if (todayMeds.isEmpty)
                    _emptyState(
                        Icons.medication_outlined, "No medications for today")
                  else
                    ...todayMeds.map((med) => _buildTodayMedCard(med)),

                  const SizedBox(height: 24),

                  /// ═════════ REFILL STATUS ═════════
                  _sectionHeader("Refill Status", allMeds.length),
                  const SizedBox(height: 8),

                  if (approvedMeds.isEmpty)
                    _emptyState(Icons.inventory_2_outlined,
                        "No medications to track")
                  else
                    ...approvedMeds.map((med) => _buildRefillCard(med)),

                  const SizedBox(height: 24),

                  /// ═════════ HISTORY TIMELINE ═════════
                  Row(
                    children: [
                      const Text(
                        "History Timeline",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      if (history.isNotEmpty)
                        Text(
                          "${history.length} entries",
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 12),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (displayDays.isEmpty)
                    _emptyState(Icons.history, "No history recorded yet")
                  else
                    ...displayDays.map((day) {
                      final entries = grouped[day]!;
                      final taken = entries
                          .where((e) =>
                              e.status == 'taken' || e.status == 'delayed')
                          .length;
                      final pct = entries.isNotEmpty
                          ? (taken / entries.length * 100)
                          : 0.0;
                      return _buildDayGroup(day, entries, pct);
                    }),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════ HELPERS ═══════════════

  List<MedicationRecord> _todayMeds(List<MedicationRecord> approved) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return approved.where((m) {
      final start = DateTime(
          m.scheduledTime.year, m.scheduledTime.month, m.scheduledTime.day);
      if (today.isBefore(start)) return false;
      if (m.endDate != null) {
        final end = DateTime(m.endDate!.year, m.endDate!.month, m.endDate!.day);
        if (today.isAfter(end)) return false;
      }
      return true;
    }).toList();
  }

  int _calcStreak(List<MedicationLogEntry> history) {
    int streak = 0;
    final now = DateTime.now();
    for (int i = 0; i < 365; i++) {
      final day =
          DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      final dayEntries = history.where((h) =>
          h.scheduledTime.year == day.year &&
          h.scheduledTime.month == day.month &&
          h.scheduledTime.day == day.day);
      if (dayEntries.isEmpty) {
        if (i == 0) continue;
        break;
      }
      final missed = dayEntries.where((h) => h.status == 'missed').length;
      if (missed > 0) break;
      streak++;
    }
    return streak;
  }

  // ═══════════════ WIDGETS ═══════════════

  Widget _statCard(String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 6)],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(color: Colors.grey, fontSize: 10)),
          ],
        ),
      ),
    );
  }

  Widget _alertBadge(String text, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _rangeChip(String label, int days) {
    final sel = _rangeDays == days;
    return GestureDetector(
      onTap: () => setState(() => _rangeDays = days),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: sel ? const Color(0xFF4A6CF7) : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: sel ? Colors.white : Colors.grey.shade600,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, int count) {
    return Row(
      children: [
        Text(title,
            style:
                const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        if (count > 0) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF4A6CF7).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              "$count",
              style: const TextStyle(
                color: Color(0xFF4A6CF7),
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _emptyState(IconData icon, String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: Colors.grey.shade300),
          const SizedBox(height: 8),
          Text(text, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        ],
      ),
    );
  }

  /// ═════════ TODAY MED CARD ═════════
  Widget _buildTodayMedCard(MedicationRecord med) {
    Color statusColor;
    String statusText;
    IconData statusIcon;

    if (med.isTaken) {
      statusColor = Colors.green;
      statusText = "TAKEN";
      statusIcon = Icons.check_circle;
    } else if (med.isMissed) {
      statusColor = Colors.red;
      statusText = "MISSED";
      statusIcon = Icons.error_outline;
    } else {
      statusColor = const Color(0xFF4A6CF7);
      statusText = "UPCOMING";
      statusIcon = Icons.schedule;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.medication, color: statusColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(med.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15)),
                Text(
                  "${med.dosage}  •  ${_fmtTime(med.scheduledTime)}",
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(statusIcon, size: 13, color: statusColor),
                const SizedBox(width: 4),
                Text(statusText,
                    style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// ═════════ REFILL CARD ═════════
  Widget _buildRefillCard(MedicationRecord med) {
    final ratio = med.totalQuantity > 0
        ? med.remainingQuantity / med.totalQuantity
        : 0.0;
    Color color;
    String label;
    if (med.isOutOfStock) {
      color = Colors.red;
      label = "Out of stock";
    } else if (med.isLowStock) {
      color = Colors.orange;
      label = "Low stock";
    } else {
      color = Colors.green;
      label = "In stock";
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: med.isLowStock
            ? Border.all(color: color.withOpacity(0.3))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.inventory_2_outlined, color: color, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(med.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(label,
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "${med.remainingQuantity}/${med.totalQuantity} doses  •  ${med.dosage}${med.refillRequested ? '  •  Refill requested' : ''}",
            style: TextStyle(
              fontSize: 11,
              color: med.refillRequested ? Colors.blue : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  /// ═════════ DAY GROUP ═════════
  Widget _buildDayGroup(
      DateTime day, List<MedicationLogEntry> entries, double pct) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    String dayLabel;
    if (day == today) {
      dayLabel = "Today";
    } else if (day == yesterday) {
      dayLabel = "Yesterday";
    } else {
      dayLabel =
          "${_dayLetters[day.weekday - 1]}, ${day.day} ${_monthNames[day.month - 1]}";
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(dayLabel,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13)),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: pct >= 80
                      ? Colors.green.withOpacity(0.1)
                      : pct >= 50
                          ? Colors.orange.withOpacity(0.1)
                          : Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  "${pct.toStringAsFixed(0)}%",
                  style: TextStyle(
                    color: pct >= 80
                        ? Colors.green
                        : pct >= 50
                            ? Colors.orange
                            : Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...entries.map((e) => _buildHistoryEntry(e)),
        ],
      ),
    );
  }

  /// ═════════ HISTORY ENTRY ═════════
  Widget _buildHistoryEntry(MedicationLogEntry entry) {
    Color color;
    IconData icon;
    String statusText;

    switch (entry.status) {
      case 'taken':
        color = Colors.green;
        icon = Icons.check_circle;
        statusText = "Taken at ${_fmtTime(entry.takenTime!)}";
        break;
      case 'delayed':
        color = Colors.orange;
        icon = Icons.schedule;
        final diff =
            entry.takenTime!.difference(entry.scheduledTime).inMinutes;
        statusText = "Delayed ${diff}m";
        break;
      case 'missed':
      default:
        color = Colors.red;
        icon = Icons.cancel;
        statusText = "Missed";
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.12)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.medName,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13)),
                Text(
                  "${entry.dosage}  •  Sched. ${_fmtTime(entry.scheduledTime)}",
                  style:
                      const TextStyle(color: Colors.grey, fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(statusText,
                style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w600,
                    fontSize: 10)),
          ),
        ],
      ),
    );
  }

  // ═══════════════ CHARTS ═══════════════

  Widget _buildLineChart(List<Map<String, dynamic>> data) {
    return LineChart(
      LineChartData(
        minY: 0,
        maxY: 100,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 25,
          getDrawingHorizontalLine: (value) => FlLine(
            color: Colors.white.withOpacity(0.1),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= data.length) return const SizedBox();
                final date = data[idx]['date'] as DateTime;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _dayLetters[date.weekday - 1],
                    style:
                        const TextStyle(color: Colors.white54, fontSize: 10),
                  ),
                );
              },
              reservedSize: 20,
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (spots) => spots
                .map((spot) {
                  final d = data[spot.x.toInt()];
                  return LineTooltipItem(
                    '${d['taken']}/${d['total']} (${spot.y.toStringAsFixed(0)}%)',
                    const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold),
                  );
                })
                .toList(),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            isCurved: true,
            color: Colors.white,
            barWidth: 2.5,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, pct, bar, idx) {
                final p = data[idx]['percent'] as double;
                return FlDotCirclePainter(
                  radius: 3.5,
                  color: p < 0
                      ? Colors.white38
                      : p >= 80
                          ? Colors.greenAccent
                          : p >= 50
                              ? Colors.orangeAccent
                              : Colors.redAccent,
                  strokeWidth: 1.5,
                  strokeColor: Colors.white,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  Colors.white.withOpacity(0.25),
                  Colors.white.withOpacity(0.05),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            spots: List.generate(data.length, (i) {
              final p = data[i]['percent'] as double;
              return FlSpot(i.toDouble(), p < 0 ? 0 : p);
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(List<Map<String, dynamic>> data) {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: 100,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, gi, rod, ri) {
              final d = data[gi];
              final date = d['date'] as DateTime;
              return BarTooltipItem(
                '${date.day} ${_monthNames[date.month - 1]}\n${d['taken']}/${d['total']}',
                const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          leftTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= data.length || idx % 5 != 0) {
                  return const SizedBox();
                }
                final date = data[idx]['date'] as DateTime;
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '${date.day}/${date.month}',
                    style:
                        const TextStyle(color: Colors.white38, fontSize: 8),
                  ),
                );
              },
              reservedSize: 18,
            ),
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 25,
          getDrawingHorizontalLine: (value) => FlLine(
            color: Colors.white.withOpacity(0.08),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(data.length, (i) {
          final p = data[i]['percent'] as double;
          final val = p < 0 ? 0.0 : p;
          return BarChartGroupData(x: i, barRods: [
            BarChartRodData(
              toY: val,
              width: 5,
              borderRadius: BorderRadius.circular(2),
              color: val >= 80
                  ? Colors.greenAccent
                  : val >= 50
                      ? Colors.orangeAccent
                      : val > 0
                          ? Colors.redAccent
                          : Colors.white24,
            ),
          ]);
        }),
      ),
    );
  }

  String _adherenceLabel(double a) {
    if (a >= 90) return '- Excellent!';
    if (a >= 75) return '- Good';
    if (a >= 50) return '- Needs attention';
    if (a > 0) return '- Low';
    return '';
  }
}
