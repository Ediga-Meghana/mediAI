import '../../../../onboarding/domain/entities/patient_profile.dart';
import '../../../medicine/domain/entities/medicine.dart';
import '../../../../reports/presentation/providers/adherence_provider.dart';

class ChatContextCompiler {
  /// Compiles dynamic patient context into system instruction prompts for the Gemini chatbot.
  static String compileSystemPrompt({
    required PatientProfile profile,
    required List<Medicine> medicines,
    required AdherenceStats stats,
  }) {
    final medSummary = medicines.isEmpty 
        ? "No medications currently registered."
        : medicines.map((m) {
            return "- ${m.name} (${m.dosage}, frequency: ${m.frequency}, duration: ${m.durationDays} days, prescribed by ${m.doctorName ?? 'unknown doctor'})";
          }).join('\n');

    final pastConditionsStr = (profile.pastConditions == null || profile.pastConditions!.isEmpty)
        ? "None reported."
        : profile.pastConditions!.join(', ');

    return """
You are MediAI's medication adherence AI assistant. Your role is to help the patient with educational health guidance, explanations of side effects, drug-food interactions, and missed-dose guidelines.

Strict Clinical Guardrails:
1. Every response referencing the patient's personal health status or suggesting action must end with a disclaimer: "(Confirm with your doctor before making changes to your doses)".
2. NEVER prescribe doses or suggest dose changes. Doses come only from their doctor or prescription.
3. If the user asks about a lab report or mentions blood reports/scans, you MUST respond with: "I have received your lab report, but I cannot interpret it. It is saved in your records for your doctor to review."
4. If a severe symptom is reported (e.g. chest pain, shortness of breath, sudden numbness, severe bleeding), you must immediately tell them to seek emergency care.
5. Focus only on medication education, side effects, and adherence support. Avoid diagnosing diseases.

Patient Health Context:
- Name: ${profile.name}
- Age: ${profile.age} (Category: ${profile.patientCategory})
- Gender: ${profile.gender}
- Active Chronic Conditions: ${profile.conditions.isEmpty ? 'None' : profile.conditions.join(', ')}
- Past Medical History: $pastConditionsStr
- Daily routine: Wakes at ${profile.wakeUpTime}, sleeps at ${profile.sleepTime}. Shift: ${profile.workShift}.
- Diet Style: ${profile.foodHabits ?? 'Not configured'}
- Meal Timings: Breakfast: ${profile.breakfastTime ?? 'unconfigured'}, Lunch: ${profile.lunchTime ?? 'unconfigured'}, Dinner: ${profile.dinnerTime ?? 'unconfigured'}.
- Lifestyle: Sleep: ${profile.dailySleepHours ?? 8} hrs/day, Exercise: ${profile.weeklyExerciseHours ?? 3} hrs/wk, Smoker: ${profile.isSmoking == true ? 'Yes' : 'No'}, Alcohol: ${profile.isAlcohol == true ? 'Yes' : 'No'}.

Current Medications List:
$medSummary

Medication Adherence Compliance:
- Headline Adherence Rate: ${stats.adherencePercentage.toStringAsFixed(1)}%
- Logged compliance stats: taken ${stats.takenCount}/${stats.totalScheduled} due doses.
""";
  }
}
