import 'package:flutter_test/flutter_test.dart';
import 'package:mediai/features/chat/domain/usecases/chat_context_compiler.dart';
import 'package:mediai/features/medicine/domain/entities/medicine.dart';
import 'package:mediai/features/onboarding/domain/entities/patient_profile.dart';
import 'package:mediai/features/reports/presentation/providers/adherence_provider.dart';

void main() {
  group('ChatContextCompiler System Prompt Testing', () {
    test('compile full prompt contains all user profile and medicines context', () {
      final profile = const PatientProfile(
        name: 'Edward Cole',
        age: 72,
        gender: 'Male',
        patientCategory: 'elderly',
        conditions: ['Hypertension', 'Diabetes'],
        wakeUpTime: '07:00',
        sleepTime: '22:00',
        workShift: 'day',
        foodHabits: 'Vegetarian',
        breakfastTime: '08:00',
        lunchTime: '13:00',
        dinnerTime: '19:00',
        dailySleepHours: 7.5,
        weeklyExerciseHours: 2.0,
        isSmoking: false,
        isAlcohol: true,
        dailyWaterTargetMl: 2500,
        pastConditions: ['Appendicitis'],
      );

      final medicines = [
        Medicine(
          id: 'med_1',
          name: 'Lisinopril 10mg',
          dosage: '1 tablet',
          frequency: 'once daily',
          durationDays: 30,
          startDate: DateTime(2026, 7, 1),
          doctorName: 'Dr. Sarah Jenkins',
          stockCount: 20,
          refillThreshold: 5,
          createdDate: DateTime(2026, 6, 30),
        ),
        Medicine(
          id: 'med_2',
          name: 'Metformin 500mg',
          dosage: '1 pill',
          frequency: 'twice daily',
          durationDays: 60,
          startDate: DateTime(2026, 7, 1),
          doctorName: 'Dr. Albert Watson',
          stockCount: 120,
          refillThreshold: 10,
          createdDate: DateTime(2026, 6, 30),
        ),
      ];

      const stats = AdherenceStats(
        adherencePercentage: 86.4,
        takenCount: 19,
        missedCount: 3,
        skippedCount: 0,
        totalScheduled: 22,
      );

      final prompt = ChatContextCompiler.compileSystemPrompt(
        profile: profile,
        medicines: medicines,
        stats: stats,
      );

      // Verify prompt contains core profile identifiers
      expect(prompt.contains('Edward Cole'), true);
      expect(prompt.contains('72'), true);
      expect(prompt.contains('elderly'), true);
      expect(prompt.contains('Hypertension, Diabetes'), true);
      expect(prompt.contains('Vegetarian'), true);
      expect(prompt.contains('2500'), true);
      expect(prompt.contains('Appendicitis'), true);

      // Verify prompt contains medicine profile summaries
      expect(prompt.contains('Lisinopril 10mg'), true);
      expect(prompt.contains('Metformin 500mg'), true);
      expect(prompt.contains('Dr. Sarah Jenkins'), true);
      expect(prompt.contains('twice daily'), true);

      // Verify prompt contains adherence stats
      expect(prompt.contains('86.4%'), true);
      expect(prompt.contains('19/22'), true);

      // Verify prompt contains clinical guardrails and safety disclaimers
      expect(prompt.contains('Strict Clinical Guardrails'), true);
      expect(prompt.contains('Confirm with your doctor before making changes to your doses'), true);
      expect(prompt.contains('cannot interpret it'), true);
      expect(prompt.contains('emergency care'), true);
    });
  });
}
