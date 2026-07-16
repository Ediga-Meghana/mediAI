import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../entities/medicine_reminder.dart';

class AdaptiveSuggestion {
  final String id;
  final String medicineId;
  final String medicineName;
  final String explanation;
  final String suggestedTime; // HH:mm format
  final int? dayOfWeek; // 1-7 (Mon-Sun) or null if everyday change
  final bool isApproved;
  final bool isDismissed;

  const AdaptiveSuggestion({
    required this.id,
    required this.medicineId,
    required this.medicineName,
    required this.explanation,
    required this.suggestedTime,
    this.dayOfWeek,
    this.isApproved = false,
    this.isDismissed = false,
  });

  AdaptiveSuggestion copyWith({
    String? id,
    String? medicineId,
    String? medicineName,
    String? explanation,
    String? suggestedTime,
    int? dayOfWeek,
    bool? isApproved,
    bool? isDismissed,
  }) {
    return AdaptiveSuggestion(
      id: id ?? this.id,
      medicineId: medicineId ?? this.medicineId,
      medicineName: medicineName ?? this.medicineName,
      explanation: explanation ?? this.explanation,
      suggestedTime: suggestedTime ?? this.suggestedTime,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      isApproved: isApproved ?? this.isApproved,
      isDismissed: isDismissed ?? this.isDismissed,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'medicineId': medicineId,
      'medicineName': medicineName,
      'explanation': explanation,
      'suggestedTime': suggestedTime,
      'dayOfWeek': dayOfWeek,
      'isApproved': isApproved,
      'isDismissed': isDismissed,
    };
  }

  factory AdaptiveSuggestion.fromJson(Map<String, dynamic> json) {
    return AdaptiveSuggestion(
      id: json['id'] as String,
      medicineId: json['medicineId'] as String,
      medicineName: json['medicineName'] as String,
      explanation: json['explanation'] as String,
      suggestedTime: json['suggestedTime'] as String,
      dayOfWeek: json['dayOfWeek'] as int?,
      isApproved: json['isApproved'] as bool? ?? false,
      isDismissed: json['isDismissed'] as bool? ?? false,
    );
  }
}

class AdaptiveReminderService {
  GenerativeModel? _geminiModel;

  AdaptiveReminderService() {
    const apiKey = String.fromEnvironment('GEMINI_API_KEY');
    if (apiKey.isNotEmpty) {
      _geminiModel = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: apiKey,
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
        ),
      );
    }
  }

  /// Scans medication reminder logs to find repeating missed dose patterns and suggest adjustments.
  Future<List<AdaptiveSuggestion>> analyzeLogs(List<MedicineReminder> logs) async {
    if (logs.isEmpty) return [];

    if (_geminiModel != null) {
      return await _analyzeWithGemini(logs);
    } else {
      return _analyzeWithRuleEngine(logs);
    }
  }

  Future<List<AdaptiveSuggestion>> _analyzeWithGemini(List<MedicineReminder> logs) async {
    // Standardize logs summary for Gemini context
    final logsSummary = logs.map((l) {
      return 'Medicine: ${l.medicineName}, Date: ${l.scheduledTime.toIso8601String().substring(0, 10)}, '
          'Time: ${l.scheduledTime.hour}:${l.scheduledTime.minute}, Weekday: ${l.scheduledTime.weekday}, '
          'Status: ${l.status}, Reason: ${l.reason ?? "none"}';
    }).join('\n');

    final prompt = """
You are a medical adherence analyst. Analyze these medication logs for a patient.
Identify if there are any repeating patterns of missed doses (e.g. consistently missing on Friday evenings, or during weekends).
If a pattern is found, recommend a shift in their reminder schedule (e.g., pushing it 1 hour later or attaching it to a different meal).
Note: Rescheduling suggestion must be specific and safe. Doses should not be skipped, just shifted to match user routine.

Output in JSON format with a list of suggestions under key "suggestions".

JSON Output format:
{
  "suggestions": [
    {
      "id": "unique_string_id",
      "medicineId": "med_123",
      "medicineName": "Lisinopril",
      "explanation": "You missed your Lisinopril dose 3 times on Friday evenings.",
      "suggestedTime": "21:00",
      "dayOfWeek": 5 // 1-7 for Mon-Sun (5 = Friday)
    }
  ]
}

Medication Logs:
$logsSummary

JSON Output:
""";

    try {
      final response = await _geminiModel!.generateContent([Content.text(prompt)]);
      final text = response.text;
      if (text == null) throw Exception("Empty suggestion response");
      
      final parsed = jsonDecode(text) as Map<String, dynamic>;
      final rawList = parsed['suggestions'] as List;
      return rawList.map((item) => AdaptiveSuggestion.fromJson(Map<String, dynamic>.from(item))).toList();
    } catch (_) {
      // Fallback if network/Gemini fails
      return _analyzeWithRuleEngine(logs);
    }
  }

  List<AdaptiveSuggestion> _analyzeWithRuleEngine(List<MedicineReminder> logs) {
    final List<AdaptiveSuggestion> suggestions = [];
    final missedLogs = logs.where((l) => l.status.toLowerCase() == 'missed').toList();
    if (missedLogs.isEmpty) return [];

    // Group missed logs by (medicineId, dayOfWeek, hour)
    final Map<String, List<MedicineReminder>> groupedMisses = {};
    for (final l in missedLogs) {
      final key = '${l.medicineId}_${l.scheduledTime.weekday}_${l.scheduledTime.hour}';
      if (!groupedMisses.containsKey(key)) {
        groupedMisses[key] = [];
      }
      groupedMisses[key]!.add(l);
    }

    // Check if any group has >= 2 misses
    groupedMisses.forEach((key, list) {
      if (list.length >= 2) {
        final sample = list.first;
        final weekday = sample.scheduledTime.weekday;
        final hour = sample.scheduledTime.hour;
        final min = sample.scheduledTime.minute;
        
        // Suggest moving the reminder 1 hour later
        final suggestedHour = (hour + 1) % 24;
        final suggestedTime = '${suggestedHour.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}';
        
        final weekdaysName = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
        final dayName = weekdaysName[weekday - 1];

        suggestions.add(
          AdaptiveSuggestion(
            id: 'suggest_${sample.medicineId}_$weekday',
            medicineId: sample.medicineId,
            medicineName: sample.medicineName,
            explanation: 'I noticed you repeatedly miss your ${sample.medicineName} dose at '
                '${hour.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')} on ${dayName}s.',
            suggestedTime: suggestedTime,
            dayOfWeek: weekday,
          ),
        );
      }
    });

    return suggestions;
  }
}
