import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';
import '../../domain/entities/medicine.dart';
import '../../domain/entities/medicine_reminder.dart';
import '../../domain/repositories/medicine_repository.dart';

class MedicineRepositoryImpl implements MedicineRepository {
  final Box _medicineBox;
  final Box _reminderBox;
  final FirebaseFirestore? _firestore;
  final String? _uid;

  MedicineRepositoryImpl({
    required Box medicineBox,
    required Box reminderBox,
    FirebaseFirestore? firestore,
    String? uid,
  })  : _medicineBox = medicineBox,
        _reminderBox = reminderBox,
        _firestore = firestore,
        _uid = uid;

  @override
  Future<void> saveMedicine(Medicine medicine, List<MedicineReminder> reminders) async {
    // 1. Persist locally to Hive first (Offline-First strategy)
    await _medicineBox.put(medicine.id, medicine.toJson());
    for (final reminder in reminders) {
      await _reminderBox.put(reminder.id, reminder.toJson());
    }

    // 2. Upload to Cloud Firestore using a Batch Transaction if connected
    if (_firestore != null && _uid != null) {
      try {
        final batch = _firestore!.batch();
        
        // Save medicine document under subcollection 'medicines'
        final medDoc = _firestore!
            .collection('users')
            .doc(_uid)
            .collection('medicines')
            .doc(medicine.id);
        batch.set(medDoc, medicine.toJson());

        // Save reminders under subcollection 'medicine_logs'
        for (final reminder in reminders) {
          final remDoc = _firestore!
              .collection('users')
              .doc(_uid)
              .collection('medicine_logs')
              .doc(reminder.id);
          batch.set(remDoc, reminder.toJson());
        }

        await batch.commit();
      } catch (_) {
        // Fail silently to remain functional in sandbox sandbox/offline mode
      }
    }
  }

  @override
  Future<List<Medicine>> getMedicines() async {
    final List<Medicine> list = [];
    for (final key in _medicineBox.keys) {
      final data = _medicineBox.get(key);
      if (data != null) {
        list.add(Medicine.fromJson(Map<String, dynamic>.from(data)));
      }
    }
    return list;
  }

  @override
  Future<List<MedicineReminder>> getReminders() async {
    final List<MedicineReminder> list = [];
    for (final key in _reminderBox.keys) {
      final data = _reminderBox.get(key);
      if (data != null) {
        list.add(MedicineReminder.fromJson(Map<String, dynamic>.from(data)));
      }
    }
    return list;
  }

  @override
  Future<void> updateReminder(MedicineReminder reminder) async {
    // 1. Update local cache
    await _reminderBox.put(reminder.id, reminder.toJson());

    // 2. Sync to cloud Firestore
    if (_firestore != null && _uid != null) {
      try {
        await _firestore!
            .collection('users')
            .doc(_uid)
            .collection('medicine_logs')
            .doc(reminder.id)
            .update(reminder.toJson());
      } catch (_) {}
    }
  }

  @override
  Future<void> updateMedicineStock(String medicineId, int newStock) async {
    // 1. Update local cache
    final data = _medicineBox.get(medicineId);
    if (data != null) {
      final medicine = Medicine.fromJson(Map<String, dynamic>.from(data));
      final updated = medicine.copyWith(stockCount: newStock);
      await _medicineBox.put(medicineId, updated.toJson());

      // 2. Sync to Firestore
      if (_firestore != null && _uid != null) {
        try {
          await _firestore!
              .collection('users')
              .doc(_uid)
              .collection('medicines')
              .doc(medicineId)
              .update({'stockCount': newStock});
        } catch (_) {}
      }
    }
  }

  @override
  Future<void> deleteMedicine(String id) async {
    // 1. Delete from local cache
    await _medicineBox.delete(id);
    
    // Clear corresponding scheduled reminders
    final keysToDelete = [];
    for (final key in _reminderBox.keys) {
      final data = _reminderBox.get(key);
      if (data != null) {
        final reminder = MedicineReminder.fromJson(Map<String, dynamic>.from(data));
        if (reminder.medicineId == id) {
          keysToDelete.add(key);
        }
      }
    }
    for (final key in keysToDelete) {
      await _reminderBox.delete(key);
    }

    // 2. Sync deletion to cloud Firestore
    if (_firestore != null && _uid != null) {
      try {
        final batch = _firestore!.batch();
        batch.delete(_firestore!.collection('users').doc(_uid).collection('medicines').doc(id));
        
        // (Firestore cleanup of subcollection logs is usually done via cloud function or manual queries.
        // We will perform a simple doc delete for the medicine itself in this batch).
        await batch.commit();
      } catch (_) {}
    }
  }
}
