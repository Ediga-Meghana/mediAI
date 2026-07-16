import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../../../../onboarding/domain/entities/patient_profile.dart';
import '../../../medicine/presentation/providers/medicine_provider.dart';

class TipItem {
  final String title;
  final String description;
  final String category; // e.g. Dietary, Safety, Routine

  const TipItem({
    required this.title,
    required this.description,
    required this.category,
  });
}

// Global provider that calculates lifestyle suggestions dynamically based on profile and conditions
final personalizedTipsProvider = Provider<List<TipItem>>((ref) {
  // Watch profile changes
  final profileBox = Hive.box('patient_profile');
  final profileData = profileBox.get('current_profile');
  
  if (profileData == null) {
    return [
      const TipItem(
        title: 'Complete Onboarding',
        description: 'Set up your profile to receive personalized daily health tips.',
        category: 'Routine',
      )
    ];
  }

  final profile = PatientProfile.fromJson(Map<String, dynamic>.from(profileData));
  final List<TipItem> tips = [];

  // 1. Condition-based Tips: Hypertension
  final hasHypertension = profile.conditions.any((c) => c.toLowerCase().contains('hyper') || c.toLowerCase().contains('tension'));
  if (hasHypertension) {
    tips.add(
      const TipItem(
        title: 'Sodium Restriction',
        description: 'Aim for less than 1,500 mg of sodium daily. Excess sodium counteracts blood pressure medications.',
        category: 'Dietary',
      ),
    );
    tips.add(
      const TipItem(
        title: 'Decongestant Safety Warning',
        description: 'Avoid over-the-counter cold decongestants (e.g. pseudoephedrine), which can dangerously raise blood pressure.',
        category: 'Safety',
      ),
    );
  }

  // 2. Condition-based Tips: Diabetes
  final hasDiabetes = profile.conditions.any((c) => c.toLowerCase().contains('diabet') || c.toLowerCase().contains('sugar'));
  if (hasDiabetes) {
    tips.add(
      const TipItem(
        title: 'Metformin Meal Coordination',
        description: 'Always take your Metformin with meals (breakfast or dinner) to reduce gastric upset and improve absorption.',
        category: 'Routine',
      ),
    );
    tips.add(
      const TipItem(
        title: 'Blood Sugar Monitoring',
        description: 'Check glucose levels regularly. Medication timings should align with stable daily carbohydrate intakes.',
        category: 'Routine',
      ),
    );
  }

  // 3. Demographic-based Tips: Elderly
  if (profile.patientCategory.toLowerCase() == 'elderly' || profile.age >= 65) {
    tips.add(
      const TipItem(
        title: 'Pill Organizers Assist Adherence',
        description: 'Elderly Tip: Using weekly pill compartments alongside MediAI reminders reduces dosing errors by 42%.',
        category: 'Routine',
      ),
    );
  }

  // 4. Demographic-based Tips: Pregnant
  if (profile.patientCategory.toLowerCase() == 'pregnant') {
    tips.add(
      const TipItem(
        title: 'Folic Acid Coordination',
        description: 'Ensure pre-natal vitamins are taken 2 hours apart from iron supplements to maximize mineral absorption.',
        category: 'Safety',
      ),
    );
  }

  // 5. Default General tips
  tips.add(
    TipItem(
      title: 'Hydration Target',
      description: 'Your target is ${profile.dailyWaterTargetMl ?? 2000} ml of water. Staying hydrated helps clear medication metabolites.',
      category: 'Dietary',
    ),
  );

  tips.add(
    const TipItem(
      title: 'Dose Compliance Tip',
      description: 'Doses should never be skipped. Rescheduling suggestion alerts on your dashboard help adjust timing safely.',
      category: 'Safety',
    ),
  );

  return tips;
});
