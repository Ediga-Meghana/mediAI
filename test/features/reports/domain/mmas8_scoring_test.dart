import 'package:flutter_test/flutter_test.dart';
import 'package:mediai/features/reports/presentation/providers/adherence_provider.dart';

void main() {
  group('MMAS-8 Clinical Scoring Testing', () {
    test('calculate perfect score (High Adherence)', () {
      final answers = {
        1: 1, // No (1 pt)
        2: 1, // No (1 pt)
        3: 1, // No (1 pt)
        4: 1, // No (1 pt)
        5: 0, // Yes (yesterday compliance, reverse coded, 1 pt)
        6: 1, // No (1 pt)
        7: 1, // No (1 pt)
        8: 0, // Never/Rarely (1 pt)
      };

      final results = Mmas8Scoring.calculate(answers);
      
      expect(results['score'], 8.0);
      expect(results['level'], 'High');
    });

    test('calculate moderate score (Medium Adherence)', () {
      final answers = {
        1: 0, // Yes forgot (0 pt)
        2: 1, // No (1 pt)
        3: 1, // No (1 pt)
        4: 1, // No (1 pt)
        5: 0, // Yes (1 pt)
        6: 1, // No (1 pt)
        7: 1, // No (1 pt)
        8: 2, // Sometimes (0.5 pt)
      };

      final results = Mmas8Scoring.calculate(answers);
      
      // Expected score: 1(Q2)+1(Q3)+1(Q4)+1(Q5)+1(Q6)+1(Q7) + 0.5(Q8) = 6.5
      expect(results['score'], 6.5);
      expect(results['level'], 'Medium');
    });

    test('calculate low score (Low Adherence)', () {
      final answers = {
        1: 0, // Yes (0 pt)
        2: 0, // Yes (0 pt)
        3: 0, // Yes (0 pt)
        4: 0, // Yes (0 pt)
        5: 1, // No (yesterday miss, reverse coded, 0 pt)
        6: 0, // Yes (0 pt)
        7: 0, // Yes (0 pt)
        8: 4, // All the time (0 pt)
      };

      final results = Mmas8Scoring.calculate(answers);
      
      expect(results['score'], 0.0);
      expect(results['level'], 'Low');
    });

    test('calculate partial score with Likert variations', () {
      final answers = {
        1: 1, // No (1 pt)
        2: 1, // No (1 pt)
        3: 1, // No (1 pt)
        4: 1, // No (1 pt)
        5: 0, // Yes (1 pt)
        6: 1, // No (1 pt)
        7: 1, // No (1 pt)
        8: 1, // Once in a while (0.75 pt)
      };

      final results1 = Mmas8Scoring.calculate(answers);
      expect(results1['score'], 7.75);
      expect(results1['level'], 'Medium');

      // Test Q8 choice 'Usually' (3 = 0.25 pt)
      answers[8] = 3;
      final results2 = Mmas8Scoring.calculate(answers);
      expect(results2['score'], 7.25);
    });
  });
}
