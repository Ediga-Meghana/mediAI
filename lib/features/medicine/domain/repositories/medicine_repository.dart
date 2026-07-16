import '../entities/medicine.dart';
import '../entities/medicine_reminder.dart';

abstract class MedicineRepository {
  Future<void> saveMedicine(Medicine medicine, List<MedicineReminder> reminders);
  Future<List<Medicine>> getMedicines();
  Future<List<MedicineReminder>> getReminders();
  Future<void> updateReminder(MedicineReminder reminder);
  Future<void> updateMedicineStock(String medicineId, int newStock);
  Future<void> deleteMedicine(String id);
}
