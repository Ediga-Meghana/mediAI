import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'uuid_helper.dart'; // We'll create this to generate IDs
import '../../domain/entities/medicine.dart';
import '../../domain/entities/medicine_reminder.dart';
import '../../domain/repositories/medicine_repository.dart';
import '../../data/repositories/medicine_repository_impl.dart';
import '../usecases/schedule_generator.dart';
import '../../../../onboarding/domain/entities/patient_profile.dart';
import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/services/notification_service.dart';

// Provides local notification service instance
final notificationServiceProvider = Provider<NotificationService>((ref) {
  final service = NotificationService();
  service.init();
  return service;
});

// Provides Medicine Repository instance
final medicineRepositoryProvider = Provider<MedicineRepository>((ref) {
  final medBox = Hive.box('medicines');
  final remBox = Hive.box('medicine_reminders');
  FirebaseFirestore? firestore;
  String? uid;
  try {
    if (Firebase.apps.isNotEmpty) {
      firestore = FirebaseFirestore.instance;
      uid = ref.watch(currentUserProvider)?.uid;
    }
  } catch (_) {}
  return MedicineRepositoryImpl(
    medicineBox: medBox,
    reminderBox: remBox,
    firestore: firestore,
    uid: uid,
  );
});

// Exposes current list of registered medications
final medicinesListProvider = FutureProvider<List<Medicine>>((ref) {
  final repo = ref.watch(medicineRepositoryProvider);
  return repo.getMedicines();
});

// Exposes current list of scheduled reminders
final remindersListProvider = FutureProvider<List<MedicineReminder>>((ref) {
  final repo = ref.watch(medicineRepositoryProvider);
  return repo.getReminders();
});

// State notifier for modifying medicine lists and saving schedules
class MedicineNotifier extends StateNotifier<AsyncValue<void>> {
  final MedicineRepository _repository;
  final NotificationService _notificationService;
  final Ref _ref;

  MedicineNotifier(this._repository, this._notificationService, this._ref)
      : super(const AsyncValue.data(null));

  Future<void> addMedicine({
    required String name,
    required String dosage,
    required String frequency,
    required int durationDays,
    required DateTime startDate,
    String? doctorName,
    required int stockCount,
    required int refillThreshold,
  }) async {
    state = const AsyncValue.loading();
    try {
      final medId = UuidHelper.generate();
      final medicine = Medicine(
        id: medId,
        name: name,
        dosage: dosage,
        frequency: frequency,
        durationDays: durationDays,
        startDate: startDate,
        doctorName: doctorName,
        stockCount: stockCount,
        refillThreshold: refillThreshold,
        createdDate: DateTime.now(),
      );

      // Fetch Patient Profile details from Hive to align reminder timings
      final profileBox = Hive.box('patient_profile');
      final profileData = profileBox.get('current_profile');
      if (profileData == null) {
        throw Exception('Patient profile not found. Please complete profile setup first.');
      }
      final profile = PatientProfile.fromJson(Map<String, dynamic>.from(profileData));

      // 1. Generate schedule of reminders adapted to patient shifts and sleepcycle
      final reminders = ScheduleGenerator.generateSchedule(medicine, profile);

      // 2. Persist medicine & reminder schedules
      await _repository.saveMedicine(medicine, reminders);

      // 3. Schedule notification alarms
      for (final reminder in reminders) {
        await _notificationService.scheduleMedReminder(
          reminderId: reminder.id,
          medicineName: medicine.name,
          dosage: medicine.dosage,
          scheduledTime: reminder.scheduledTime,
        );
      }

      // Check if medicine initial stock is already low
      if (stockCount <= refillThreshold) {
        await _notificationService.triggerRefillAlert(medicine.name, stockCount);
      }

      // Refresh list providers
      _ref.invalidate(medicinesListProvider);
      _ref.invalidate(remindersListProvider);

      state = const AsyncValue.data(null);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> logReminderStatus(MedicineReminder reminder, String newStatus, {String? reason}) async {
    try {
      final updatedReminder = reminder.copyWith(
        status: newStatus,
        reason: reason,
        takenTime: newStatus == 'taken' ? DateTime.now() : null,
      );
      
      // Update reminder in repository
      await _repository.updateReminder(updatedReminder);

      // If marked as taken, decrease tablet stock count
      if (newStatus == 'taken') {
        final medList = await _repository.getMedicines();
        final medicine = medList.firstWhere((m) => m.id == reminder.medicineId);
        
        final updatedStock = medicine.stockCount - 1;
        await _repository.updateMedicineStock(reminder.medicineId, updatedStock);

        // Check if remaining pills drop below refill threshold
        if (updatedStock <= medicine.refillThreshold) {
          await _notificationService.triggerRefillAlert(medicine.name, updatedStock);
        }
      }

      _ref.invalidate(remindersListProvider);
      _ref.invalidate(medicinesListProvider);
    } catch (_) {}
  }

  Future<void> deleteMedicine(String id) async {
    try {
      // Cancel notifications first
      await _notificationService.cancelNotificationsForMedicine(id);
      
      // Delete from repo
      await _repository.deleteMedicine(id);

      _ref.invalidate(medicinesListProvider);
      _ref.invalidate(remindersListProvider);
    } catch (_) {}
  }
}

// Global provider for Medicine actions
final medicineNotifierProvider = StateNotifierProvider<MedicineNotifier, AsyncValue<void>>((ref) {
  final repo = ref.watch(medicineRepositoryProvider);
  final notify = ref.watch(notificationServiceProvider);
  return MedicineNotifier(repo, notify, ref);
});
