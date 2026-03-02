import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:math';
import '../models/user_model.dart';
import '../models/medication_model.dart';
import '../models/alert_model.dart';
import '../models/history_entry.dart';
import '../models/change_request_model.dart';

class AppState extends ChangeNotifier {

  UserModel? currentUser;

  List<MedicationRecord> medications = [];
  List<AlertModel> alerts = [];
  List<MedicationLogEntry> medicationHistory = [];
  List<ChangeRequest> changeRequests = [];

  /// Dashboard tab navigation
  int dashboardTab = 0;
  bool scrollToRefillCalendar = false;

  void switchDashboardTab(int index) {
    dashboardTab = index;
    notifyListeners();
  }

  void goToCalendarRefill() {
    dashboardTab = 1;
    scrollToRefillCalendar = true;
    notifyListeners();
  }

  /// In-memory registry of all users who have signed up / logged in.
  /// Persisted to shared_preferences so links survive restarts.
  Map<String, UserModel> _userRegistry = {};

  /// ================= USER REGISTRY =================

  /// Load the registry from shared_preferences
  Future<void> loadRegistry() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('user_registry');
    if (raw != null) {
      final Map<String, dynamic> decoded = jsonDecode(raw);
      _userRegistry = decoded.map(
        (key, value) => MapEntry(key, UserModel.fromJson(value)),
      );
    }
  }

  /// Save the registry to shared_preferences
  Future<void> _saveRegistry() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      _userRegistry.map((key, user) => MapEntry(key, user.toJson())),
    );
    await prefs.setString('user_registry', encoded);
  }

  /// Register a user in the registry (called on login/signup)
  void registerUser(UserModel user) {
    // If user already exists, merge linking data
    if (_userRegistry.containsKey(user.email)) {
      final existing = _userRegistry[user.email]!;
      // Preserve linked data from existing record
      if (user.linkedCaregiverEmail == null) {
        user.linkedCaregiverEmail = existing.linkedCaregiverEmail;
        user.linkedCaregiverName = existing.linkedCaregiverName;
        user.linkedCaregiverPhone = existing.linkedCaregiverPhone;
        user.linkedCaregiverRelation = existing.linkedCaregiverRelation;
      }
      if (user.linkedPatientEmails.isEmpty) {
        user.linkedPatientEmails = List.from(existing.linkedPatientEmails);
      }
    }
    _userRegistry[user.email] = user;
    _saveRegistry();
  }

  /// Look up any user in the registry by email
  UserModel? findUserByEmail(String email) {
    return _userRegistry[email];
  }

  /// Get all registered users
  Map<String, UserModel> get userRegistry => _userRegistry;

  /// ✅ LOGIN
  void login(UserModel user) {
    currentUser = user;
    registerUser(user);
    notifyListeners();
  }

  /// ✅ LOGOUT
  void logout() {
    currentUser = null;
    notifyListeners();
  }

  /// ✅ GET USER NAME SAFELY
  String get userName {
    return currentUser?.name ?? "User";
  }

  /// ✅ GET USER ROLE SAFELY
  String get userRole {
    return currentUser?.role ?? "patient";
  }

  /// ================= LINKING =================

  /// Patient links to a caregiver by providing caregiver details
  Future<void> linkCaregiver({
    required String caregiverEmail,
    required String caregiverName,
    String? caregiverPhone,
    String? relation,
  }) async {
    if (currentUser == null || currentUser!.role != 'patient') return;

    // Update patient's linked caregiver info
    currentUser!.linkedCaregiverEmail = caregiverEmail;
    currentUser!.linkedCaregiverName = caregiverName;
    currentUser!.linkedCaregiverPhone = caregiverPhone;
    currentUser!.linkedCaregiverRelation = relation;

    // Update registry for the patient
    _userRegistry[currentUser!.email] = currentUser!;

    // If caregiver exists in registry, add this patient to their list
    if (_userRegistry.containsKey(caregiverEmail)) {
      final caregiver = _userRegistry[caregiverEmail]!;
      if (!caregiver.linkedPatientEmails.contains(currentUser!.email)) {
        caregiver.linkedPatientEmails.add(currentUser!.email);
      }
      _userRegistry[caregiverEmail] = caregiver;
    } else {
      // Create a placeholder caregiver entry so if they log in, links are preserved
      final placeholder = UserModel(
        name: caregiverName,
        email: caregiverEmail,
        role: 'caregiver',
        phone: caregiverPhone,
        linkedPatientEmails: [currentUser!.email],
      );
      _userRegistry[caregiverEmail] = placeholder;
    }

    await _saveRegistry();
    notifyListeners();
  }

  /// Remove caregiver link from patient
  Future<void> unlinkCaregiver() async {
    if (currentUser == null || currentUser!.role != 'patient') return;

    final caregiverEmail = currentUser!.linkedCaregiverEmail;

    currentUser!.linkedCaregiverEmail = null;
    currentUser!.linkedCaregiverName = null;
    currentUser!.linkedCaregiverPhone = null;
    currentUser!.linkedCaregiverRelation = null;

    _userRegistry[currentUser!.email] = currentUser!;

    // Remove patient from caregiver's list
    if (caregiverEmail != null && _userRegistry.containsKey(caregiverEmail)) {
      _userRegistry[caregiverEmail]!
          .linkedPatientEmails
          .remove(currentUser!.email);
    }

    await _saveRegistry();
    notifyListeners();
  }

  /// Get the list of linked patients for current caregiver
  List<UserModel> get linkedPatients {
    if (currentUser == null || currentUser!.role != 'caregiver') return [];

    // Refresh from registry in case data changed
    final caregiver = _userRegistry[currentUser!.email];
    if (caregiver == null) return [];

    return caregiver.linkedPatientEmails
        .map((email) => _userRegistry[email])
        .whereType<UserModel>()
        .toList();
  }

  /// Get the linked caregiver for current patient
  UserModel? get linkedCaregiver {
    if (currentUser == null || currentUser!.role != 'patient') return null;
    final email = currentUser!.linkedCaregiverEmail;
    if (email == null) return null;
    return _userRegistry[email];
  }

  /// ================= MEDICATION =================

  /// Load medications from shared_preferences
  Future<void> loadMedications() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('medications_store');
    if (raw != null) {
      final List<dynamic> decoded = jsonDecode(raw);
      medications = decoded
          .map((e) => MedicationRecord.fromJson(e))
          .toList();
    }
    notifyListeners();
  }

  /// Save medications to shared_preferences
  Future<void> _saveMedications() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      medications.map((m) => m.toJson()).toList(),
    );
    await prefs.setString('medications_store', encoded);
  }

  /// Patient adds a medicine → pendingAdd (needs caregiver approval)
  /// Caregiver adds a medicine for a patient → approved immediately
  Future<void> addMedication(MedicationRecord medication) async {
    medications.add(medication);
    await _saveMedications();
    notifyListeners();
  }

  /// Caregiver approves a pending-add medication
  Future<void> approveMedication(String id) async {
    final med = medications.firstWhere((m) => m.id == id);
    med.approvalStatus = MedApprovalStatus.approved;
    await _saveMedications();
    notifyListeners();
  }

  /// Caregiver rejects a pending-add medication (removes it)
  Future<void> rejectMedication(String id) async {
    medications.removeWhere((m) => m.id == id);
    await _saveMedications();
    notifyListeners();
  }

  /// Patient requests deletion → sets pendingDelete (needs caregiver approval)
  Future<void> requestDeleteMedication(String id) async {
    final med = medications.firstWhere((m) => m.id == id);
    med.approvalStatus = MedApprovalStatus.pendingDelete;
    await _saveMedications();
    notifyListeners();
  }

  /// Caregiver approves deletion → removes the medication
  Future<void> approveDeleteMedication(String id) async {
    medications.removeWhere((m) => m.id == id);
    await _saveMedications();
    notifyListeners();
  }

  /// Caregiver rejects deletion request → revert to approved
  Future<void> rejectDeleteMedication(String id) async {
    final idx = medications.indexWhere((m) => m.id == id);
    if (idx != -1) {
      medications[idx].approvalStatus = MedApprovalStatus.approved;
      await _saveMedications();
      notifyListeners();
    }
  }

  /// Caregiver directly deletes a medication (no approval needed)
  Future<void> deleteMedication(String id) async {
    medications.removeWhere((m) => m.id == id);
    await _saveMedications();
    notifyListeners();
  }

  void logMedication(String id) {
    final med = medications.firstWhere((m) => m.id == id);
    med.markAsTaken();

    // Decrease remaining quantity
    if (med.remainingQuantity > 0) {
      med.remainingQuantity--;
    }

    // Record in history
    final status = med.isDelayed ? 'delayed' : 'taken';
    _addHistoryEntry(med, status);

    // If low stock, generate alert for caregiver
    if (med.isLowStock) {
      final alertExists = alerts.any(
        (a) => a.medicationId == id && a.type == 'low_stock' && !a.isResolved,
      );
      if (!alertExists) {
        alerts.add(AlertModel(
          id: 'refill_${DateTime.now().millisecondsSinceEpoch}',
          medicationId: id,
          type: 'low_stock',
          patientEmail: med.patientEmail,
          message:
              '${med.name} is low — ${med.remainingQuantity} doses remaining',
        ));
      }
    }

    _saveMedications();
    notifyListeners();
  }

  /// Patient requests a refill
  Future<void> requestRefill(String medId) async {
    final med = medications.firstWhere((m) => m.id == medId);
    med.refillRequested = true;

    // Create refill request alert for caregiver
    alerts.add(AlertModel(
      id: 'refill_req_${DateTime.now().millisecondsSinceEpoch}',
      medicationId: medId,
      type: 'refill_request',
      patientEmail: med.patientEmail,
      message: '${med.name} refill requested — ${med.remainingQuantity} remaining',
    ));

    await _saveMedications();
    notifyListeners();
  }

  /// Caregiver confirms / approves refill
  Future<void> confirmRefill(String medId) async {
    final med = medications.firstWhere((m) => m.id == medId);
    med.remainingQuantity = med.totalQuantity;
    med.refillRequested = false;

    // Resolve all related refill alerts
    for (final alert in alerts) {
      if (alert.medicationId == medId &&
          (alert.type == 'refill_request' || alert.type == 'low_stock') &&
          !alert.isResolved) {
        alert.isResolved = true;
      }
    }

    await _saveMedications();
    notifyListeners();
  }

  /// Get medications that are low stock for a patient
  List<MedicationRecord> lowStockMedsFor(String patientEmail) {
    return medications
        .where((m) =>
            m.patientEmail == patientEmail &&
            m.isApproved &&
            m.isLowStock)
        .toList();
  }

  /// Get all unresolved refill-related alerts for caregiver's patients
  List<AlertModel> get refillAlerts {
    if (currentUser == null || currentUser!.role != 'caregiver') return [];
    final patientEmails = _userRegistry[currentUser!.email]
            ?.linkedPatientEmails ??
        [];
    return alerts
        .where((a) =>
            patientEmails.contains(a.patientEmail) &&
            (a.type == 'refill_request' || a.type == 'low_stock') &&
            !a.isResolved)
        .toList();
  }

  /// Get approved medications for a specific patient (or current user)
  List<MedicationRecord> approvedMedsFor(String patientEmail) {
    return medications
        .where((m) =>
            m.patientEmail == patientEmail && m.isApproved)
        .toList();
  }

  /// Get all medications for a patient (including pending)
  List<MedicationRecord> allMedsFor(String patientEmail) {
    return medications
        .where((m) => m.patientEmail == patientEmail)
        .toList();
  }

  /// Get all pending requests across all linked patients (for caregiver)
  List<MedicationRecord> get pendingRequests {
    if (currentUser == null || currentUser!.role != 'caregiver') return [];
    final patientEmails = _userRegistry[currentUser!.email]
            ?.linkedPatientEmails ??
        [];
    return medications
        .where((m) =>
            patientEmails.contains(m.patientEmail) &&
            (m.isPendingAdd || m.isPendingDelete))
        .toList();
  }

  double get adherence {
    if (currentUser == null) return 0;
    final email = currentUser!.email;
    final approved = approvedMedsFor(email);
    if (approved.isEmpty) return 0;
    int taken = approved.where((m) => m.isTaken).length;
    return (taken / approved.length) * 100;
  }

  /// ================= ALERT =================

  /// Load alerts from shared_preferences
  Future<void> loadAlerts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('alerts_store');
    if (raw != null) {
      final List<dynamic> decoded = jsonDecode(raw);
      alerts = decoded.map((e) => AlertModel.fromJson(e)).toList();
    }
  }

  /// Save alerts to shared_preferences
  Future<void> _saveAlerts() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(alerts.map((a) => a.toJson()).toList());
    await prefs.setString('alerts_store', encoded);
  }

  void addAlert(AlertModel alert) {
    alerts.add(alert);
    _saveAlerts();
    notifyListeners();
  }

  void resolveAlert(String id) {
    final idx = alerts.indexWhere((a) => a.id == id);
    if (idx != -1) {
      alerts[idx].isResolved = true;
      _saveAlerts();
      notifyListeners();
    }
  }

  /// ═══════════════ AUTO-CHECK ENGINE ═══════════════
  /// Scans all approved medications and generates alerts for:
  /// - Missed doses (scheduled time passed, not taken)
  /// - Delayed doses (taken after scheduled time)
  /// - Low stock (remaining <= threshold)
  /// - Expired medicines (endDate passed)
  /// Only creates an alert if one doesn't already exist for that med+type today.

  void checkAndGenerateAlerts() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    bool changed = false;

    for (final med in medications) {
      if (!med.isApproved) continue;

      // ── MISSED ──
      if (med.takenTime == null && now.isAfter(med.scheduledTime)) {
        if (!_alertExistsToday(med.id, 'missed', today)) {
          alerts.add(AlertModel(
            id: 'missed_${med.id}_${now.millisecondsSinceEpoch}',
            medicationId: med.id,
            type: 'missed',
            patientEmail: med.patientEmail,
            message: '${med.name} (${med.dosage}) was not taken at '
                '${_fmtTime(med.scheduledTime)}',
          ));
          changed = true;
        }
        // Record missed in history (dedup by med+day)
        if (!_historyExistsForDay(med.id, today)) {
          _addHistoryEntry(med, 'missed');
        }
      }

      // ── DELAYED ──
      if (med.takenTime != null &&
          med.takenTime!.isAfter(med.scheduledTime)) {
        if (!_alertExistsToday(med.id, 'delayed', today)) {
          final diff =
              med.takenTime!.difference(med.scheduledTime).inMinutes;
          alerts.add(AlertModel(
            id: 'delayed_${med.id}_${now.millisecondsSinceEpoch}',
            medicationId: med.id,
            type: 'delayed',
            patientEmail: med.patientEmail,
            message: '${med.name} taken $diff min late '
                '(scheduled ${_fmtTime(med.scheduledTime)}, '
                'taken ${_fmtTime(med.takenTime!)})',
          ));
          changed = true;
        }
      }

      // ── LOW STOCK ──
      if (med.isLowStock) {
        final exists = alerts.any((a) =>
            a.medicationId == med.id &&
            a.type == 'low_stock' &&
            !a.isResolved);
        if (!exists) {
          alerts.add(AlertModel(
            id: 'low_${med.id}_${now.millisecondsSinceEpoch}',
            medicationId: med.id,
            type: 'low_stock',
            patientEmail: med.patientEmail,
            message:
                '${med.name} is low — ${med.remainingQuantity}/${med.totalQuantity} doses remaining',
          ));
          changed = true;
        }
      }

      // ── EXPIRED (endDate passed) ──
      if (med.endDate != null && now.isAfter(med.endDate!)) {
        final exists = alerts.any((a) =>
            a.medicationId == med.id &&
            a.type == 'expired' &&
            !a.isResolved);
        if (!exists) {
          alerts.add(AlertModel(
            id: 'expired_${med.id}_${now.millisecondsSinceEpoch}',
            medicationId: med.id,
            type: 'expired',
            patientEmail: med.patientEmail,
            message:
                '${med.name} course ended on '
                '${med.endDate!.day}/${med.endDate!.month}/${med.endDate!.year}',
          ));
          changed = true;
        }
      }
    }

    if (changed) {
      _saveAlerts();
      notifyListeners();
    }
  }

  /// Check if an alert of this type already exists for this med today
  bool _alertExistsToday(String medId, String type, DateTime today) {
    return alerts.any((a) =>
        a.medicationId == medId &&
        a.type == type &&
        a.createdAt.year == today.year &&
        a.createdAt.month == today.month &&
        a.createdAt.day == today.day);
  }

  String _fmtTime(DateTime t) {
    final h = t.hour > 12 ? t.hour - 12 : (t.hour == 0 ? 12 : t.hour);
    final m = t.minute.toString().padLeft(2, '0');
    final p = t.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $p';
  }

  /// Get unresolved alerts for a specific patient
  List<AlertModel> unresolvedAlertsFor(String patientEmail) {
    return alerts
        .where((a) => a.patientEmail == patientEmail && !a.isResolved)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// Get all alerts (including resolved) for a patient, newest first
  List<AlertModel> allAlertsFor(String patientEmail) {
    return alerts
        .where((a) => a.patientEmail == patientEmail)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// Missed/delayed alerts for caregiver's linked patients
  List<AlertModel> get missedDelayedAlerts {
    if (currentUser == null || currentUser!.role != 'caregiver') return [];
    final patientEmails =
        _userRegistry[currentUser!.email]?.linkedPatientEmails ?? [];
    return alerts
        .where((a) =>
            patientEmails.contains(a.patientEmail) &&
            (a.type == 'missed' || a.type == 'delayed' || a.type == 'expired') &&
            !a.isResolved)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// Resolve a medication-based alert by logging it now
  void resolveByLogging(String alertId, String medId) {
    logMedication(medId);
    resolveAlert(alertId);
  }

  /// ================= MEDICATION HISTORY =================

  /// Load history from shared_preferences
  Future<void> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('medication_history');
    if (raw != null) {
      final List<dynamic> decoded = jsonDecode(raw);
      medicationHistory =
          decoded.map((e) => MedicationLogEntry.fromJson(e)).toList();
    }
  }

  /// Save history to shared_preferences
  Future<void> _saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded =
        jsonEncode(medicationHistory.map((e) => e.toJson()).toList());
    await prefs.setString('medication_history', encoded);
  }

  /// Add an entry to medication history
  void _addHistoryEntry(MedicationRecord med, String status) {
    medicationHistory.add(MedicationLogEntry(
      id: 'hist_${med.id}_${DateTime.now().millisecondsSinceEpoch}',
      medicationId: med.id,
      medName: med.name,
      dosage: med.dosage,
      patientEmail: med.patientEmail,
      scheduledTime: med.scheduledTime,
      takenTime: med.takenTime,
      status: status,
    ));
    _saveHistory();
  }

  /// Check if a history entry already exists for this med on this day
  bool _historyExistsForDay(String medId, DateTime day) {
    return medicationHistory.any((h) =>
        h.medicationId == medId &&
        h.scheduledTime.year == day.year &&
        h.scheduledTime.month == day.month &&
        h.scheduledTime.day == day.day);
  }

  /// Get history entries for a patient, newest first
  List<MedicationLogEntry> historyFor(String patientEmail) {
    return medicationHistory
        .where((h) => h.patientEmail == patientEmail)
        .toList()
      ..sort((a, b) => b.scheduledTime.compareTo(a.scheduledTime));
  }

  /// Get daily adherence data for the last N days
  /// Returns a list of maps: {date, taken, total, percent}
  List<Map<String, dynamic>> weeklyAdherenceData(
      String patientEmail, int days) {
    final now = DateTime.now();
    final result = <Map<String, dynamic>>[];

    for (int i = days - 1; i >= 0; i--) {
      final day = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: i));

      final entries = medicationHistory.where((h) =>
          h.patientEmail == patientEmail &&
          h.scheduledTime.year == day.year &&
          h.scheduledTime.month == day.month &&
          h.scheduledTime.day == day.day);

      final total = entries.length;
      final taken =
          entries.where((h) => h.status == 'taken' || h.status == 'delayed').length;
      final percent = total > 0 ? (taken / total) * 100 : -1.0; // -1 = no data

      result.add({
        'date': day,
        'taken': taken,
        'total': total,
        'percent': percent,
      });
    }

    return result;
  }

  /// Overall adherence over last N days for a patient
  double overallAdherence(String patientEmail, int days) {
    final data = weeklyAdherenceData(patientEmail, days);
    int totalTaken = 0;
    int totalMeds = 0;
    for (final d in data) {
      if ((d['percent'] as double) >= 0) {
        totalTaken += d['taken'] as int;
        totalMeds += d['total'] as int;
      }
    }
    if (totalMeds == 0) return 0;
    return (totalTaken / totalMeds) * 100;
  }

  /// ================= AI HEALTH INSIGHTS =================

  /// Generate a dynamic AI insight based on real medication data.
  /// Returns a structured insight string for the current patient.
  String generateAIInsight() {
    if (currentUser == null) return 'Log in to see personalized health insights.';

    final email = currentUser!.email;
    final approved = approvedMedsFor(email);
    if (approved.isEmpty) {
      return 'No medications added yet. Add your first medicine to start receiving personalized AI health insights and adherence tracking.';
    }

    final now = DateTime.now();
    final todayAdh = adherence;
    final missedToday = approved.where((m) => m.isMissed).toList();
    final upcomingToday =
        approved.where((m) => m.isUpcoming).toList();
    final lowStock = lowStockMedsFor(email);
    final weekAdh = overallAdherence(email, 7);

    final parts = <String>[];

    // ── Adherence-based primary insight ──
    if (todayAdh >= 90) {
      parts.add(
        'Excellent adherence today (${todayAdh.toStringAsFixed(0)}%). '
        'Your consistency is building a strong health foundation — keep it up!',
      );
    } else if (todayAdh >= 60) {
      parts.add(
        'Your adherence today is ${todayAdh.toStringAsFixed(0)}%. '
        'You\'re on the right track, but a few doses were missed. '
        'Try setting reminders for your next scheduled times.',
      );
    } else if (todayAdh > 0) {
      parts.add(
        'Adherence alert — only ${todayAdh.toStringAsFixed(0)}% today. '
        'Missing multiple doses can reduce treatment effectiveness. '
        'Consider adjusting your schedule or enabling notifications.',
      );
    } else {
      parts.add(
        'No doses logged today yet. '
        'Staying on schedule is key to your treatment plan — '
        'check your upcoming medications below.',
      );
    }

    // ── Weekly trend comparison ──
    if (weekAdh > 0 && todayAdh > 0) {
      final diff = todayAdh - weekAdh;
      if (diff > 10) {
        parts.add(
          'Today is ${diff.toStringAsFixed(0)}% above your 7-day average — great improvement!',
        );
      } else if (diff < -10) {
        parts.add(
          'Today is ${diff.abs().toStringAsFixed(0)}% below your 7-day average (${weekAdh.toStringAsFixed(0)}%). '
          'Try to catch up on remaining doses.',
        );
      }
    }

    // ── Missed dose advice ──
    if (missedToday.isNotEmpty) {
      final names = missedToday.map((m) => m.name).join(', ');
      parts.add(
        '${missedToday.length} missed dose${missedToday.length > 1 ? "s" : ""} today '
        '($names). Log them now if still within the safe window, or note the skip.',
      );
    }

    // ── Upcoming doses ──
    if (upcomingToday.isNotEmpty) {
      final next = upcomingToday.first;
      final minsLeft = next.scheduledTime.difference(now).inMinutes;
      if (minsLeft > 0 && minsLeft <= 120) {
        parts.add(
          'Next dose: ${next.name} (${next.dosage}) in $minsLeft minutes. '
          'Prepare it now so you don\'t forget.',
        );
      } else if (upcomingToday.length > 1) {
        parts.add(
          '${upcomingToday.length} upcoming doses remaining today. Stay on schedule!',
        );
      }
    }

    // ── Low stock warning ──
    if (lowStock.isNotEmpty) {
      final stockNames = lowStock.map((m) =>
          '${m.name} (${m.remainingQuantity} left)').join(', ');
      parts.add(
        'Refill reminder: $stockNames running low. '
        'Request a refill before you run out.',
      );
    }

    return parts.join('\n\n');
  }

  /// Generate a simulated AI change suggestion for a medication.
  /// Returns a description of the suggested change.
  String generateAIChangeSuggestion(MedicationRecord med) {
    final rng = Random(med.id.hashCode + DateTime.now().day);
    final suggestions = <String>[
      'Shift ${med.name} dose time 30 minutes earlier for better absorption with meals.',
      'Add an evening reminder for ${med.name} to improve adherence consistency.',
      'Adjust ${med.name} timing to ${_fmtTime(med.scheduledTime.subtract(const Duration(hours: 1)))} — '
          'studies suggest this window improves effectiveness.',
      'Split ${med.name} timing: take with breakfast instead of on an empty stomach.',
      'Set a recurring ${med.name} reminder 15 minutes before the scheduled time.',
      'Consider pairing ${med.name} with your most consistent daily routine for better habit formation.',
    ];
    return suggestions[rng.nextInt(suggestions.length)];
  }

  /// ================= CHANGE REQUEST SYSTEM =================

  /// Load change requests from shared_preferences
  Future<void> loadChangeRequests() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('change_requests');
    if (raw != null) {
      final List<dynamic> decoded = jsonDecode(raw);
      changeRequests =
          decoded.map((e) => ChangeRequest.fromJson(e)).toList();
    }
  }

  /// Save change requests to shared_preferences
  Future<void> _saveChangeRequests() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded =
        jsonEncode(changeRequests.map((e) => e.toJson()).toList());
    await prefs.setString('change_requests', encoded);
  }

  /// Request a change for a medication.
  /// - If role == caregiver: applied immediately (auto-approved).
  /// - If role == patient: pending, caregiver notified via alert.
  void requestChange(String medicationId, String description, String role) {
    final med = medications.firstWhere(
      (m) => m.id == medicationId,
      orElse: () => medications.first,
    );

    // Determine change type from description keywords
    String changeType = 'time_change';
    final lower = description.toLowerCase();
    if (lower.contains('reminder')) {
      changeType = 'add_reminder';
    } else if (lower.contains('adjust') || lower.contains('split') || lower.contains('pair')) {
      changeType = 'adjust_timing';
    }

    final req = ChangeRequest(
      id: 'cr_${DateTime.now().millisecondsSinceEpoch}',
      medicationId: medicationId,
      medicationName: med.name,
      patientEmail: med.patientEmail,
      description: description,
      requestedBy: role,
      changeType: changeType,
      isApproved: role == 'caregiver', // auto-approve for caregiver
    );

    changeRequests.add(req);

    if (role == 'patient') {
      // Notify caregiver via alert
      alerts.add(AlertModel(
        id: 'change_${req.id}',
        medicationId: medicationId,
        type: 'change_request',
        patientEmail: med.patientEmail,
        message:
            'AI change request for ${med.name}: $description',
      ));
      _saveAlerts();
    }

    _saveChangeRequests();
    notifyListeners();
  }

  /// Caregiver approves a pending change request
  void approveChange(String requestId) {
    final idx = changeRequests.indexWhere((r) => r.id == requestId);
    if (idx != -1) {
      changeRequests[idx].isApproved = true;
      changeRequests[idx].isRejected = false;

      // Resolve associated alert
      final alertId = 'change_$requestId';
      final alertIdx = alerts.indexWhere((a) => a.id == alertId);
      if (alertIdx != -1) {
        alerts[alertIdx].isResolved = true;
        _saveAlerts();
      }

      _saveChangeRequests();
      notifyListeners();
    }
  }

  /// Caregiver rejects a pending change request
  void rejectChange(String requestId) {
    final idx = changeRequests.indexWhere((r) => r.id == requestId);
    if (idx != -1) {
      changeRequests[idx].isRejected = true;
      changeRequests[idx].isApproved = false;

      // Resolve associated alert
      final alertId = 'change_$requestId';
      final alertIdx = alerts.indexWhere((a) => a.id == alertId);
      if (alertIdx != -1) {
        alerts[alertIdx].isResolved = true;
        _saveAlerts();
      }

      _saveChangeRequests();
      notifyListeners();
    }
  }

  /// Get pending change requests for a patient
  List<ChangeRequest> pendingChangesFor(String patientEmail) {
    return changeRequests
        .where((r) => r.patientEmail == patientEmail && r.isPending)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// Get all change requests for a patient
  List<ChangeRequest> allChangesFor(String patientEmail) {
    return changeRequests
        .where((r) => r.patientEmail == patientEmail)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// Get all pending change requests across caregiver's linked patients
  List<ChangeRequest> get pendingChangeRequests {
    if (currentUser == null || currentUser!.role != 'caregiver') return [];
    final patientEmails =
        _userRegistry[currentUser!.email]?.linkedPatientEmails ?? [];
    return changeRequests
        .where((r) =>
            patientEmails.contains(r.patientEmail) && r.isPending)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// Check if patient has any pending change request for a specific med
  bool hasPendingChangeFor(String medicationId, String patientEmail) {
    return changeRequests.any((r) =>
        r.medicationId == medicationId &&
        r.patientEmail == patientEmail &&
        r.isPending);
  }
}