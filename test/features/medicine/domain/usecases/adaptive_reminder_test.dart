import 'package:flutter_test/flutter_test.dart';
import 'package:mediai/features/medicine/domain/entities/medicine_reminder.dart';
import 'package:mediai/features/medicine/domain/usecases/adaptive_reminder_service.dart';

void main() {
  group('AdaptiveReminderService Log Analyzer Testing', () {
    late AdaptiveReminderService service;
    late DateTime baseDate;

    setUp(() {
      service = AdaptiveReminderService();
      baseDate = DateTime(2026, 7, 13); // Monday
    });

    test('generate suggestion when >= 2 missed doses occur on same day and hour', () async {
      // Setup 3 missed doses on Friday (weekday 5) at 20:00
      final logs = [
        MedicineReminder(
          id: 'rem_1',
          medicineId: 'med_123',
          medicineName: 'Lisinopril',
          scheduledTime: DateTime(2026, 7, 17, 20, 0), // Friday
          status: 'missed',
        ),
        MedicineReminder(
          id: 'rem_2',
          medicineId: 'med_123',
          medicineName: 'Lisinopril',
          scheduledTime: DateTime(2026, 7, 24, 20, 0), // Friday
          status: 'missed',
        ),
        MedicineReminder(
          id: 'rem_3',
          medicineId: 'med_123',
          medicineName: 'Lisinopril',
          scheduledTime: DateTime(2026, 7, 31, 20, 0), // Friday
          status: 'missed',
        ),
        // Add some normal taken logs to verify they don't count as misses
        MedicineReminder(
          id: 'rem_4',
          medicineId: 'med_123',
          medicineName: 'Lisinopril',
          scheduledTime: DateTime(2026, 7, 13, 8, 0), // Monday
          status: 'taken',
        ),
      ];

      final suggestions = await service.analyzeLogs(logs);

      expect(suggestions.length, 1);
      
      final sug = suggestions.first;
      expect(sug.medicineId, 'med_123');
      expect(sug.medicineName, 'Lisinopril');
      expect(sug.dayOfWeek, 5); // Friday
      // Suggested time should be shifted 1 hour later (20:00 -> 21:00)
      expect(sug.suggestedTime, '21:00');
      expect(sug.explanation.contains('miss your Lisinopril'), true);
      expect(sug.explanation.contains('on Fridays'), true);
    });

    test('do not generate suggestion when misses are random or < 2 on same schedule', () async {
      // Setup random misses on different weekdays/hours
      final logs = [
        MedicineReminder(
          id: 'rem_1',
          medicineId: 'med_123',
          medicineName: 'Lisinopril',
          scheduledTime: DateTime(2026, 7, 17, 20, 0), // Friday
          status: 'missed',
        ),
        MedicineReminder(
          id: 'rem_2',
          medicineId: 'med_123',
          medicineName: 'Lisinopril',
          scheduledTime: DateTime(2026, 7, 20, 8, 0), // Monday
          status: 'missed',
        ),
        MedicineReminder(
          id: 'rem_3',
          medicineId: 'med_123',
          medicineName: 'Lisinopril',
          scheduledTime: DateTime(2026, 7, 22, 12, 0), // Wednesday
          status: 'missed',
        ),
      ];

      final suggestions = await service.analyzeLogs(logs);

      // Misses are spread out, no repeating pattern of same day/hour
      expect(suggestions.isEmpty, true);
    });

    test('do not generate suggestion when all doses are taken', () async {
      final logs = [
        MedicineReminder(
          id: 'rem_1',
          medicineId: 'med_123',
          medicineName: 'Lisinopril',
          scheduledTime: DateTime(2026, 7, 17, 20, 0),
          status: 'taken',
        ),
        MedicineReminder(
          id: 'rem_2',
          medicineId: 'med_123',
          medicineName: 'Lisinopril',
          scheduledTime: DateTime(2026, 7, 24, 20, 0),
          status: 'taken',
        ),
      ];

      final suggestions = await service.analyzeLogs(logs);
      expect(suggestions.isEmpty, true);
    });
  });
}
