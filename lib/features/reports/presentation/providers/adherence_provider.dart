import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../medicine/presentation/providers/uuid_helper.dart';
import '../../../medicine/presentation/providers/medicine_provider.dart';
import '../../domain/entities/mmas8_record.dart';
import '../../domain/repositories/reports_repository.dart';
import '../../data/repositories/reports_repository_impl.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

// Provides Reports Repository instance
final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  final box = Hive.box('mmas8_records');
  FirebaseFirestore? firestore;
  String? uid;
  try {
    if (Firebase.apps.isNotEmpty) {
      firestore = FirebaseFirestore.instance;
      uid = ref.watch(currentUserProvider)?.uid;
    }
  } catch (_) {}
  return ReportsRepositoryImpl(mmasBox: box, firestore: firestore, uid: uid);
});

// Exposes list of completed MMAS-8 assessments
final mmas8RecordsListProvider = FutureProvider<List<Mmas8Record>>((ref) {
  final repo = ref.watch(reportsRepositoryProvider);
  return repo.getMmas8Records();
});

// Adherence Percentage Analytics calculations
class AdherenceStats {
  final double adherencePercentage;
  final int takenCount;
  final int missedCount;
  final int skippedCount;
  final int totalScheduled;

  const AdherenceStats({
    required this.adherencePercentage,
    required this.takenCount,
    required this.missedCount,
    required this.skippedCount,
    required this.totalScheduled,
  });
}

// Global provider to dynamically calculate medication compliance ratios
final adherenceStatsProvider = Provider<AdherenceStats>((ref) {
  final remindersAsync = ref.watch(remindersListProvider);

  return remindersAsync.maybeWhen(
    data: (reminders) {
      int taken = 0;
      int missed = 0;
      int skipped = 0;
      int total = 0;

      for (final r in reminders) {
        final status = r.status.toLowerCase();
        if (status == 'taken') {
          taken++;
          total++;
        } else if (status == 'missed') {
          missed++;
          total++;
        } else if (status == 'skipped') {
          skipped++;
          total++;
        }
        // 'pending' reminders are ignored (scheduled for the future)
      }

      final percentage = total > 0 ? (taken / total) * 100.0 : 100.0;
      return AdherenceStats(
        adherencePercentage: percentage,
        takenCount: taken,
        missedCount: missed,
        skippedCount: skipped,
        totalScheduled: total,
      );
    },
    orElse: () => const AdherenceStats(
      adherencePercentage: 100.0,
      takenCount: 0,
      missedCount: 0,
      skippedCount: 0,
      totalScheduled: 0,
    ),
  );
});

// MMAS-8 Clinical Scoring Helper
class Mmas8Scoring {
  /// Computes the score (0.0 to 8.0) and adherence level ('High', 'Medium', or 'Low')
  /// from a map of question answers (keys 1-8).
  ///
  /// Questions 1-7: 0 = Yes, 1 = No.
  /// (Question 5 is reverse coded: 1 = Yes, 0 = No).
  /// Question 8: Likert choices 0 (Never/Rarely) to 4 (All the time).
  static Map<String, dynamic> calculate(Map<int, int> answers) {
    double score = 0.0;

    // Questions 1-4, 6-7: No (1 point), Yes (0 points)
    final standardQuestions = [1, 2, 3, 4, 6, 7];
    for (final q in standardQuestions) {
      final answer = answers[q] ?? 0;
      if (answer == 1) {
        score += 1.0; // No is positive adherence indicator
      }
    }

    // Question 5 (Reverse coded): Yes yesterday (1 point), No yesterday (0 points)
    final q5Answer = answers[5] ?? 0;
    if (q5Answer == 0) {
      score += 1.0; // 0 represents 'Yes' in our UI mapping for yesterday
    }

    // Question 8: Likert values mapping:
    // 0 (Never/Rarely) = 1.0
    // 1 (Once in a while) = 0.75
    // 2 (Sometimes) = 0.50
    // 3 (Usually) = 0.25
    // 4 (All the time) = 0.0
    final q8Answer = answers[8] ?? 0;
    if (q8Answer == 0) score += 1.0;
    else if (q8Answer == 1) score += 0.75;
    else if (q8Answer == 2) score += 0.50;
    else if (q8Answer == 3) score += 0.25;

    // Determine level
    String level = 'Low';
    if (score == 8.0) {
      level = 'High';
    } else if (score >= 6.0 && score < 8.0) {
      level = 'Medium';
    }

    return {
      'score': score,
      'level': level,
    };
  }
}

// Controller notifier to save completed Morisky questionnaires
class Mmas8Notifier extends StateNotifier<AsyncValue<void>> {
  final ReportsRepository _repository;
  final Ref _ref;

  Mmas8Notifier(this._repository, this._ref) : super(const AsyncValue.data(null));

  Future<void> submitMmas8(Map<int, int> answers) async {
    state = const AsyncValue.loading();
    try {
      final results = Mmas8Scoring.calculate(answers);
      final score = results['score'] as double;
      final level = results['level'] as String;

      final record = Mmas8Record(
        id: UuidHelper.generate(),
        date: DateTime.now(),
        answers: answers,
        score: score,
        adherenceLevel: level,
      );

      await _repository.saveMmas8Record(record);
      _ref.invalidate(mmas8RecordsListProvider);
      state = const AsyncValue.data(null);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
}

final mmas8NotifierProvider = StateNotifierProvider<Mmas8Notifier, AsyncValue<void>>((ref) {
  final repo = ref.watch(reportsRepositoryProvider);
  return Mmas8Notifier(repo, ref);
});
