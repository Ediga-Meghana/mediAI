import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../usecases/adaptive_reminder_service.dart';
import '../entities/medicine_reminder.dart';
import '../entities/medicine.dart';
import 'medicine_provider.dart';
import '../../../../core/services/notification_service.dart';

// Provides an instance of AdaptiveReminderService
final adaptiveReminderServiceProvider = Provider<AdaptiveReminderService>((ref) {
  return AdaptiveReminderService();
});

// Exposes active routine reschedule suggestions
final adaptiveSuggestionsProvider = FutureProvider<List<AdaptiveSuggestion>>((ref) async {
  final reminders = await ref.watch(remindersListProvider.future);
  final service = ref.watch(adaptiveReminderServiceProvider);
  
  // 1. Get raw suggestions from logs analyzer
  final rawSuggestions = await service.analyzeLogs(reminders);
  
  // 2. Filter out suggestions previously approved or dismissed by user
  final settingsBox = Hive.box('settings');
  final statuses = Map<String, String>.from(settingsBox.get('suggestion_statuses', defaultValue: <String, String>{}));

  final filtered = rawSuggestions.where((s) {
    final status = statuses[s.id];
    return status == null; // only include unhandled suggestions
  }).toList();

  return filtered;
});

// State notifier controlling user approval or dismissal commands
class AdaptiveReminderNotifier extends StateNotifier<void> {
  final Ref _ref;

  AdaptiveReminderNotifier(this._ref) : super(null);

  /// Approves a suggested timing shift and reschedules future reminders
  Future<void> approveSuggestion(AdaptiveSuggestion suggestion) async {
    final repo = _ref.read(medicineRepositoryProvider);
    final notificationService = _ref.read(notificationServiceProvider);

    // 1. Persist approval status to settings
    final settingsBox = Hive.box('settings');
    final statuses = Map<String, String>.from(settingsBox.get('suggestion_statuses', defaultValue: <String, String>{}));
    statuses[suggestion.id] = 'approved';
    await settingsBox.put('suggestion_statuses', statuses);

    // 2. Get all medicine reminders
    final reminders = await repo.getReminders();
    final medList = await repo.getMedicines();
    
    final targetMed = medList.firstWhere((m) => m.id == suggestion.medicineId);

    // 3. Shift the times of future PENDING reminders
    final now = DateTime.now();
    final timeParts = suggestion.suggestedTime.split(':');
    final targetHour = int.parse(timeParts[0]);
    final targetMinute = int.parse(timeParts[1]);

    final List<MedicineReminder> updatedReminders = [];

    for (final r in reminders) {
      if (r.medicineId == suggestion.medicineId && r.status == 'pending' && r.scheduledTime.isAfter(now)) {
        // If suggestion is specific to a day of week
        if (suggestion.dayOfWeek != null && r.scheduledTime.weekday != suggestion.dayOfWeek) {
          // Skip if day doesn't match
          continue;
        }

        // Reschedule reminder time
        final originalTime = r.scheduledTime;
        final newTime = DateTime(
          originalTime.year,
          originalTime.month,
          originalTime.day,
          targetHour,
          targetMinute,
        );

        // Cancel old notification and schedule new one
        await notificationService.cancelNotificationsForMedicine(r.id);
        await notificationService.scheduleMedReminder(
          reminderId: r.id,
          medicineName: r.medicineName,
          dosage: targetMed.dosage,
          scheduledTime: newTime,
        );

        updatedReminders.add(r.copyWith(scheduledTime: newTime));
      }
    }

    // Save shifted reminders
    for (final updated in updatedReminders) {
      await repo.updateReminder(updated);
    }

    // Invalidate providers to refresh dashboard
    _ref.invalidate(remindersListProvider);
    _ref.invalidate(adaptiveSuggestionsProvider);
  }

  /// Dismisses a suggested routine timing shift
  Future<void> dismissSuggestion(String id) async {
    final settingsBox = Hive.box('settings');
    final statuses = Map<String, String>.from(settingsBox.get('suggestion_statuses', defaultValue: <String, String>{}));
    statuses[id] = 'dismissed';
    await settingsBox.put('suggestion_statuses', statuses);

    _ref.invalidate(adaptiveSuggestionsProvider);
  }

  /// SEEDING UTILITY FOR TESTING:
  /// Seeds the database with 3 missed doses on Friday evenings to simulate routine schedule conflicts.
  Future<void> seedMockMissedDosesForTesting() async {
    final repo = _ref.read(medicineRepositoryProvider);
    final medList = await repo.getMedicines();
    if (medList.isEmpty) return;

    final targetMed = medList.first;
    
    // Find the last 3 Friday dates
    final now = DateTime.now();
    final List<DateTime> fridays = [];
    
    DateTime searchDate = now.subtract(const Duration(days: 1));
    while (fridays.length < 3) {
      if (searchDate.weekday == 5) { // Friday
        fridays.add(DateTime(searchDate.year, searchDate.month, searchDate.day, 20, 0)); // 8:00 PM
      }
      searchDate = searchDate.subtract(const Duration(days: 1));
    }

    // Create 3 missed reminders
    final List<MedicineReminder> mockMisses = [];
    for (int i = 0; i < fridays.length; i++) {
      final date = fridays[i];
      final r = MedicineReminder(
        id: 'mock_missed_${targetMed.id}_friday_$i',
        medicineId: targetMed.id,
        medicineName: targetMed.name,
        scheduledTime: date,
        status: 'missed',
        reason: 'Too busy working shift',
      );
      mockMisses.add(r);
    }

    // Save to repository
    for (final miss in mockMisses) {
      await repo.updateReminder(miss);
    }

    _ref.invalidate(remindersListProvider);
    _ref.invalidate(adaptiveSuggestionsProvider);
  }
}

final adaptiveReminderNotifierProvider = StateNotifierProvider<AdaptiveReminderNotifier, void>((ref) {
  return AdaptiveReminderNotifier(ref);
});
