import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import '../services/app_state.dart';
import '../models/medication_model.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  final CalendarFormat _calendarFormat = CalendarFormat.month;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _refillKey = GlobalKey();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Medications active on a given day
  List<MedicationRecord> _medsForDay(DateTime day, AppState appState) {
    final email = appState.currentUser?.email ?? '';
    final dayOnly = DateTime(day.year, day.month, day.day);

    return appState.medications.where((m) {
      if (m.patientEmail != email || !m.isApproved) return false;
      final startDay = DateTime(
          m.scheduledTime.year, m.scheduledTime.month, m.scheduledTime.day);
      if (dayOnly.isBefore(startDay)) return false;
      if (m.endDate != null) {
        final endDay =
            DateTime(m.endDate!.year, m.endDate!.month, m.endDate!.day);
        if (dayOnly.isAfter(endDay)) return false;
      }
      return true;
    }).toList();
  }

  bool _isToday(DateTime day) {
    final now = DateTime.now();
    return day.year == now.year &&
        day.month == now.month &&
        day.day == now.day;
  }

  String _fmtTime(DateTime t) {
    final hour = t.hour > 12 ? t.hour - 12 : (t.hour == 0 ? 12 : t.hour);
    final amPm = t.hour >= 12 ? 'PM' : 'AM';
    return '${hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} $amPm';
  }

  void _scrollToRefill() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_refillKey.currentContext != null) {
        Scrollable.ensureVisible(
          _refillKey.currentContext!,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final selected = _selectedDay ?? _focusedDay;
    final medsForSelected = _medsForDay(selected, appState);
    final email = appState.currentUser?.email ?? '';
    final allApproved = appState.medications
        .where((m) => m.patientEmail == email && m.isApproved)
        .toList();
    final lowCount = allApproved.where((m) => m.isLowStock).length;

    // Handle scroll-to-refill request from Home
    if (appState.scrollToRefillCalendar) {
      appState.scrollToRefillCalendar = false;
      _scrollToRefill();
    }

    // Day label
    final monthNames = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final dayLabel = _isToday(selected)
        ? "Today's Schedule"
        : "${selected.day} ${monthNames[selected.month - 1]} ${selected.year}";

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _scrollController,
          child: Column(
            children: [
              /// ═════════ HEADER ═════════
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF4A6CF7), Color(0xFF6A5AE0)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(30),
                    bottomRight: Radius.circular(30),
                  ),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Task Calendar",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      "Plan your health schedule",
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              /// ═════════ CALENDAR ═════════
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 10,
                      offset: Offset(0, 5),
                    )
                  ],
                ),
                child: TableCalendar(
                  firstDay: DateTime.utc(2020, 1, 1),
                  lastDay: DateTime.utc(2030, 12, 31),
                  focusedDay: _focusedDay,
                  calendarFormat: _calendarFormat,
                  selectedDayPredicate: (day) =>
                      isSameDay(_selectedDay, day),
                  onDaySelected: (selectedDay, focusedDay) {
                    setState(() {
                      _selectedDay = selectedDay;
                      _focusedDay = focusedDay;
                    });
                  },
                  eventLoader: (day) => _medsForDay(day, appState),
                  headerStyle: const HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                    titleTextStyle: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  calendarStyle: CalendarStyle(
                    todayDecoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      shape: BoxShape.circle,
                    ),
                    selectedDecoration: const BoxDecoration(
                      color: Color(0xFF4A6CF7),
                      shape: BoxShape.circle,
                    ),
                    markerDecoration: const BoxDecoration(
                      color: Color(0xFF6A5AE0),
                      shape: BoxShape.circle,
                    ),
                    markerSize: 6,
                    markersMaxCount: 3,
                  ),
                ),
              ),

              const SizedBox(height: 25),

              /// ═════════ SCHEDULE FOR SELECTED DAY ═════════
              _sectionHeader(dayLabel, medsForSelected.length, null),

              if (medsForSelected.isEmpty)
                _emptyCard(
                  Icons.event_available,
                  "No medications scheduled",
                  "Select another day or add a medication",
                )
              else
                ...medsForSelected
                    .map((med) => _buildMedCard(med, selected)),

              const SizedBox(height: 25),

              /// ═════════ REFILL COUNTER ═════════
              Container(
                key: _refillKey,
                child: _sectionHeader(
                    "Refill Counter", lowCount, Colors.orange),
              ),

              if (allApproved.isEmpty)
                _emptyCard(
                  Icons.inventory_2_outlined,
                  "No medicines to track",
                  "Add medications to see refill status",
                )
              else
                ...allApproved.map((med) => _buildRefillCard(med, appState)),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  /// ═════════ SECTION HEADER ═════════
  Widget _sectionHeader(String title, int count, Color? badgeColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (count > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: (badgeColor ?? const Color(0xFF4A6CF7))
                    .withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                "$count",
                style: TextStyle(
                  color: badgeColor ?? const Color(0xFF4A6CF7),
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// ═════════ EMPTY CARD ═════════
  Widget _emptyCard(IconData icon, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Icon(icon, size: 48, color: Colors.grey.shade300),
            const SizedBox(height: 10),
            Text(title,
                style: const TextStyle(
                    color: Colors.grey, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(subtitle,
                style:
                    TextStyle(color: Colors.grey.shade400, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  /// ═════════ MEDICATION CARD ═════════
  Widget _buildMedCard(MedicationRecord med, DateTime selectedDay) {
    final isSelectedToday = _isToday(selectedDay);

    // Determine status
    Color statusColor;
    String statusText;
    IconData statusIcon;

    if (isSelectedToday) {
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
    } else {
      statusColor = Colors.grey;
      statusText = "SCHEDULED";
      statusIcon = Icons.event_note;
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.grey.shade100, blurRadius: 6),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.medication, color: statusColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  med.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "${med.dosage}  •  ${_fmtTime(med.scheduledTime)}",
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(statusIcon, color: statusColor, size: 14),
                const SizedBox(width: 4),
                Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// ═════════ REFILL CARD ═════════
  Widget _buildRefillCard(MedicationRecord med, AppState appState) {
    final ratio = med.totalQuantity > 0
        ? med.remainingQuantity / med.totalQuantity
        : 0.0;

    Color stockColor;
    String stockLabel;
    if (med.isOutOfStock) {
      stockColor = Colors.red;
      stockLabel = "Out of stock";
    } else if (med.isLowStock) {
      stockColor = Colors.orange;
      stockLabel = "Low stock";
    } else {
      stockColor = Colors.green;
      stockLabel = "In stock";
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: med.isLowStock
            ? Border.all(color: stockColor.withOpacity(0.3))
            : null,
        boxShadow: [
          BoxShadow(color: Colors.grey.shade100, blurRadius: 8),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.inventory_2_outlined,
                  color: stockColor, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  med.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: stockColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  stockLabel,
                  style: TextStyle(
                    color: stockColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            med.dosage,
            style: const TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation(stockColor),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                "${med.remainingQuantity} / ${med.totalQuantity} doses remaining",
                style:
                    const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const Spacer(),
              if (med.isLowStock && !med.refillRequested)
                GestureDetector(
                  onTap: () async {
                    await appState.requestRefill(med.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content:
                              Text("Refill requested for ${med.name}"),
                          backgroundColor: Colors.orange,
                        ),
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      "Request Refill",
                      style: TextStyle(
                        color: Colors.orange,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              if (med.refillRequested)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    "Refill Pending",
                    style: TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}