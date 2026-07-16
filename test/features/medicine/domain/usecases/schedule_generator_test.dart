import 'package:flutter_test/flutter_test.dart';
import 'package:mediai/features/medicine/domain/entities/medicine.dart';
import 'package:mediai/features/medicine/domain/entities/medicine_reminder.dart';
import 'package:mediai/features/medicine/domain/usecases/schedule_generator.dart';
import 'package:mediai/features/onboarding/domain/entities/patient_profile.dart';

void main() {
  group('ScheduleGenerator Testing', () {
    late PatientProfile mockProfile;
    late DateTime startDate;

    setUp(() {
      startDate = DateTime(2026, 7, 13);
      
      mockProfile = const PatientProfile(
        name: 'John Doe',
        age: 45,
        gender: 'Male',
        patientCategory: 'general adult',
        conditions: ['Hypertension'],
        wakeUpTime: '07:00',
        sleepTime: '22:00',
        workShift: 'day',
      );
    });

    test('generate once daily schedule', () {
      final medicine = Medicine(
        id: 'med_123',
        name: 'Lisinopril',
        dosage: '1 tablet',
        frequency: 'once daily',
        durationDays: 5,
        startDate: startDate,
        doctorName: 'Dr. Sarah Jenkins',
        stockCount: 30,
        refillThreshold: 5,
        createdDate: DateTime.now(),
      );

      final reminders = ScheduleGenerator.generateSchedule(medicine, mockProfile);

      expect(reminders.length, 5);
      
      // Check first reminder details
      final first = reminders[0];
      expect(first.medicineId, 'med_123');
      expect(first.medicineName, 'Lisinopril');
      expect(first.status, 'pending');
      // Scheduled at 08:00 (wakeUpTime 07:00 + 1 hour)
      expect(first.scheduledTime, DateTime(2026, 7, 13, 8, 0));

      // Check last reminder is scheduled 4 days later
      final last = reminders[4];
      expect(last.scheduledTime, DateTime(2026, 7, 17, 8, 0));
    });

    test('generate twice daily schedule', () {
      final medicine = Medicine(
        id: 'med_456',
        name: 'Amoxicillin',
        dosage: '1 capsule',
        frequency: 'twice daily',
        durationDays: 3,
        startDate: startDate,
        stockCount: 10,
        refillThreshold: 2,
        createdDate: DateTime.now(),
      );

      final reminders = ScheduleGenerator.generateSchedule(medicine, mockProfile);

      expect(reminders.length, 6); // 2 doses per day * 3 days

      // Day 1 Morning dose (wake + 1 hr)
      expect(reminders[0].scheduledTime, DateTime(2026, 7, 13, 8, 0));
      // Day 1 Evening dose (sleep - 2 hrs)
      expect(reminders[1].scheduledTime, DateTime(2026, 7, 13, 20, 0));

      // Day 3 Evening dose
      expect(reminders[5].scheduledTime, DateTime(2026, 7, 15, 20, 0));
    });

    test('generate three times daily schedule', () {
      final medicine = Medicine(
        id: 'med_789',
        name: 'Metformin',
        dosage: '1 pill',
        frequency: 'three times daily',
        durationDays: 2,
        startDate: startDate,
        stockCount: 60,
        refillThreshold: 10,
        createdDate: DateTime.now(),
      );

      final reminders = ScheduleGenerator.generateSchedule(medicine, mockProfile);

      expect(reminders.length, 6); // 3 doses per day * 2 days

      // Day 1 Morning
      expect(reminders[0].scheduledTime, DateTime(2026, 7, 13, 8, 0));
      // Day 1 Midday (midpoint between 08:00 and 20:00 is 14:00)
      expect(reminders[1].scheduledTime, DateTime(2026, 7, 13, 14, 0));
      // Day 1 Evening
      expect(reminders[2].scheduledTime, DateTime(2026, 7, 13, 20, 0));
    });

    test('generate schedule with midnight wrap wake/sleep times', () {
      final nightShiftProfile = const PatientProfile(
        name: 'Jane Night',
        age: 28,
        gender: 'Female',
        patientCategory: 'general adult',
        conditions: [],
        wakeUpTime: '23:00', // Wakes up at 11 PM
        sleepTime: '14:00', // Sleeps at 2 PM
        workShift: 'night',
      );

      final medicine = Medicine(
        id: 'med_night',
        name: 'Melatonin',
        dosage: '1 chewable',
        frequency: 'twice daily',
        durationDays: 1,
        startDate: startDate,
        stockCount: 30,
        refillThreshold: 5,
        createdDate: DateTime.now(),
      );

      final reminders = ScheduleGenerator.generateSchedule(medicine, nightShiftProfile);

      expect(reminders.length, 2);
      
      // Dose 1: 1 hour after wake (23:00 + 1 hr = 24:00 i.e. 00:00 of next day)
      expect(reminders[0].scheduledTime, DateTime(2026, 7, 14, 0, 0));
      
      // Dose 2: 2 hours before sleep (14:00 - 2 hrs = 12:00 of the base day)
      expect(reminders[1].scheduledTime, DateTime(2026, 7, 13, 12, 0));
    });
  });
}
