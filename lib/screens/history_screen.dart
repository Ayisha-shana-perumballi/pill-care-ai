import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../models/history_entry.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {

  int _rangeDays = 7; // 7 or 30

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
    final email = appState.currentUser?.email ?? '';
    final weeklyData = appState.weeklyAdherenceData(email, _rangeDays);
    final adherence = appState.overallAdherence(email, _rangeDays);
    final recentHistory = appState.historyFor(email);

    // Group timeline entries by day
    final grouped = <DateTime, List<MedicationLogEntry>>{};
    for (final entry in recentHistory) {
      final day = DateTime(entry.scheduledTime.year,
          entry.scheduledTime.month, entry.scheduledTime.day);
      grouped.putIfAbsent(day, () => []).add(entry);
    }
    final sortedDays = grouped.keys.toList()
      ..sort((a, b) => b.compareTo(a));
    // Limit to 14 most recent days for display
    final displayDays = sortedDays.take(14).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              /// ═════════ HEADER ═════════
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Text(
                  "History",
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  "Your medication adherence over time",
                  style: TextStyle(color: Colors.grey),
                ),
              ),

              const SizedBox(height: 16),

              /// ═════════ RANGE TOGGLE ═════════
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    _rangeChip("7 Days", 7),
                    const SizedBox(width: 8),
                    _rangeChip("30 Days", 30),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              /// ═════════ WEEKLY CONSISTENCY CARD ═════════
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3B5BDB), Color(0xFF5C7CFA)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Row(
                      children: [
                        Text(
                          _rangeDays == 7
                              ? "WEEKLY CONSISTENCY"
                              : "MONTHLY CONSISTENCY",
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            "${adherence.toStringAsFixed(0)}%",
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 4),

                    Text(
                      _getAdherenceLabel(adherence),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 20),

                    SizedBox(
                      height: 170,
                      child: weeklyData.every((d) =>
                              (d['percent'] as double) < 0)
                          ? const Center(
                              child: Text(
                                "No data yet.\nTake or miss medications to see trends.",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: Colors.white54, fontSize: 13),
                              ),
                            )
                          : _rangeDays <= 7
                              ? _buildLineChart(weeklyData)
                              : _buildBarChart(weeklyData),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              /// ═════════ STATS ROW ═════════
              _buildStatsRow(recentHistory, email, appState),

              const SizedBox(height: 24),

              /// ═════════ TIMELINE HEADER ═════════
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    const Text(
                      "Adherence Timeline",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    if (recentHistory.isNotEmpty)
                      Text(
                        "${recentHistory.length} entries",
                        style: const TextStyle(
                            color: Colors.grey, fontSize: 12),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              /// ═════════ TIMELINE LIST ═════════
              if (displayDays.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.history,
                            size: 60, color: Colors.grey.shade300),
                        const SizedBox(height: 12),
                        const Text(
                          "No history yet",
                          style: TextStyle(
                            color: Colors.grey,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          "Take medications to start building your history",
                          style: TextStyle(
                              color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...displayDays.map((day) {
                  final entries = grouped[day]!;
                  final taken = entries
                      .where((e) =>
                          e.status == 'taken' || e.status == 'delayed')
                      .length;
                  final dayAdherence = entries.isNotEmpty
                      ? (taken / entries.length * 100)
                      : 0.0;

                  return _buildDayGroup(day, entries, dayAdherence);
                }),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  /// ═════════ RANGE CHIP ═════════
  Widget _rangeChip(String label, int days) {
    final isSelected = _rangeDays == days;
    return GestureDetector(
      onTap: () => setState(() => _rangeDays = days),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF4A6CF7)
              : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey.shade700,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  /// ═════════ LINE CHART (7 days) ═════════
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
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= data.length) return const SizedBox();
                final date = data[idx]['date'] as DateTime;
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _dayLetters[date.weekday - 1],
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                    ),
                  ),
                );
              },
              reservedSize: 22,
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (spots) => spots.map((spot) {
              final d = data[spot.x.toInt()];
              final total = d['total'] as int;
              final taken = d['taken'] as int;
              return LineTooltipItem(
                total > 0
                    ? '$taken/$total (${spot.y.toStringAsFixed(0)}%)'
                    : 'No data',
                const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              );
            }).toList(),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            isCurved: true,
            color: Colors.white,
            barWidth: 3,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                final pct = data[index]['percent'] as double;
                return FlDotCirclePainter(
                  radius: 4,
                  color: pct < 0
                      ? Colors.white38
                      : pct >= 80
                          ? Colors.greenAccent
                          : pct >= 50
                              ? Colors.orangeAccent
                              : Colors.redAccent,
                  strokeWidth: 2,
                  strokeColor: Colors.white,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  Colors.white.withOpacity(0.3),
                  Colors.white.withOpacity(0.05),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            spots: List.generate(
              data.length,
              (i) {
                final pct = data[i]['percent'] as double;
                return FlSpot(
                  i.toDouble(),
                  pct < 0 ? 0 : pct, // no data → show at 0
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// ═════════ BAR CHART (30 days) ═════════
  Widget _buildBarChart(List<Map<String, dynamic>> data) {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: 100,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIdx, rod, rodIdx) {
              final d = data[groupIdx];
              final total = d['total'] as int;
              final taken = d['taken'] as int;
              final date = d['date'] as DateTime;
              return BarTooltipItem(
                '${date.day} ${_monthNames[date.month - 1]}\n'
                '$taken/$total',
                const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= data.length) return const SizedBox();
                final date = data[idx]['date'] as DateTime;
                // Show label every 5 days
                if (idx % 5 != 0) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${date.day}/${date.month}',
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 9,
                    ),
                  ),
                );
              },
              reservedSize: 22,
            ),
          ),
        ),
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
        barGroups: List.generate(data.length, (i) {
          final pct = data[i]['percent'] as double;
          final val = pct < 0 ? 0.0 : pct;
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: val,
                width: 6,
                borderRadius: BorderRadius.circular(3),
                color: val >= 80
                    ? Colors.greenAccent
                    : val >= 50
                        ? Colors.orangeAccent
                        : val > 0
                            ? Colors.redAccent
                            : Colors.white24,
              ),
            ],
          );
        }),
      ),
    );
  }

  /// ═════════ STATS ROW ═════════
  Widget _buildStatsRow(
      List<MedicationLogEntry> history, String email, AppState appState) {
    final totalTaken =
        history.where((h) => h.status == 'taken').length;
    final totalMissed =
        history.where((h) => h.status == 'missed').length;
    final totalDelayed =
        history.where((h) => h.status == 'delayed').length;

    // Current streak: consecutive days (from today backward) with >=1 taken and 0 missed
    int streak = 0;
    final now = DateTime.now();
    for (int i = 0; i < 365; i++) {
      final day = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: i));
      final dayEntries = history.where((h) =>
          h.scheduledTime.year == day.year &&
          h.scheduledTime.month == day.month &&
          h.scheduledTime.day == day.day);
      if (dayEntries.isEmpty) {
        if (i == 0) continue; // today may not have entries yet
        break;
      }
      final missed = dayEntries.where((h) => h.status == 'missed').length;
      if (missed > 0) break;
      streak++;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _statCard("Taken", "$totalTaken", Colors.green, Icons.check_circle),
          const SizedBox(width: 8),
          _statCard("Missed", "$totalMissed", Colors.red, Icons.cancel),
          const SizedBox(width: 8),
          _statCard("Delayed", "$totalDelayed", Colors.orange, Icons.schedule),
          const SizedBox(width: 8),
          _statCard(
              "Streak", "${streak}d", const Color(0xFF4A6CF7), Icons.local_fire_department),
        ],
      ),
    );
  }

  Widget _statCard(
      String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.grey.shade100, blurRadius: 6),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style:
                  const TextStyle(color: Colors.grey, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  /// ═════════ DAY GROUP ═════════
  Widget _buildDayGroup(
      DateTime day, List<MedicationLogEntry> entries, double dayAdherence) {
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Day header
          Row(
            children: [
              Text(
                dayLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: dayAdherence >= 80
                      ? Colors.green.withOpacity(0.1)
                      : dayAdherence >= 50
                          ? Colors.orange.withOpacity(0.1)
                          : Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "${dayAdherence.toStringAsFixed(0)}%",
                  style: TextStyle(
                    color: dayAdherence >= 80
                        ? Colors.green
                        : dayAdherence >= 50
                            ? Colors.orange
                            : Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Entries
          ...entries.map((entry) => _buildTimelineEntry(entry)),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  /// ═════════ TIMELINE ENTRY ═════════
  Widget _buildTimelineEntry(MedicationLogEntry entry) {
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
        final diff = entry.takenTime!
            .difference(entry.scheduledTime)
            .inMinutes;
        statusText = "Taken $diff min late";
        break;
      case 'missed':
      default:
        color = Colors.red;
        icon = Icons.cancel;
        statusText = "Missed";
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(color: Colors.grey.shade50, blurRadius: 4),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.medName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  "${entry.dosage}  •  Scheduled ${_fmtTime(entry.scheduledTime)}",
                  style:
                      const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              statusText,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getAdherenceLabel(double adherence) {
    if (adherence >= 90) return "Excellent adherence!";
    if (adherence >= 75) return "Good adherence";
    if (adherence >= 50) return "Needs improvement";
    if (adherence > 0) return "Low adherence";
    return "No data yet";
  }
}