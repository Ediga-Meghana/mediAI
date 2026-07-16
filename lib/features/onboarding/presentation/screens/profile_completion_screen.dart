import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import '../../../../core/theme/colors.dart';
import '../../../auth/presentation/providers/language_provider.dart';
import '../providers/onboarding_provider.dart';
import '../../domain/entities/patient_profile.dart';

class ProfileCompletionScreen extends ConsumerStatefulWidget {
  const ProfileCompletionScreen({super.key});

  @override
  ConsumerState<ProfileCompletionScreen> createState() => _ProfileCompletionScreenState();
}

class _ProfileCompletionScreenState extends ConsumerState<ProfileCompletionScreen> {
  final _formKey = GlobalKey<FormState>();
  
  String? _selectedFoodHabits;
  final _breakfastController = TextEditingController(text: '08:00');
  final _lunchController = TextEditingController(text: '13:00');
  final _dinnerController = TextEditingController(text: '19:30');
  final _sleepHoursController = TextEditingController(text: '8');
  final _exerciseHoursController = TextEditingController(text: '3');
  final _waterTargetController = TextEditingController(text: '2000');
  final _pastConditionsController = TextEditingController();

  bool _isSmoking = false;
  bool _isAlcohol = false;

  final List<String> _foodHabitOptions = [
    'Vegetarian',
    'Vegan',
    'Non-Vegetarian',
    'Halal',
    'Kosher',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    _loadExistingProfile();
  }

  void _loadExistingProfile() {
    final box = Hive.box('patient_profile');
    final data = box.get('current_profile');
    if (data != null) {
      final profile = PatientProfile.fromJson(Map<String, dynamic>.from(data));
      setState(() {
        _selectedFoodHabits = profile.foodHabits;
        if (profile.breakfastTime != null) _breakfastController.text = profile.breakfastTime!;
        if (profile.lunchTime != null) _lunchController.text = profile.lunchTime!;
        if (profile.dinnerTime != null) _dinnerController.text = profile.dinnerTime!;
        if (profile.dailySleepHours != null) _sleepHoursController.text = profile.dailySleepHours!.toString();
        if (profile.weeklyExerciseHours != null) _exerciseHoursController.text = profile.weeklyExerciseHours!.toString();
        if (profile.dailyWaterTargetMl != null) _waterTargetController.text = profile.dailyWaterTargetMl!.toString();
        _isSmoking = profile.isSmoking ?? false;
        _isAlcohol = profile.isAlcohol ?? false;
        if (profile.pastConditions != null) {
          _pastConditionsController.text = profile.pastConditions!.join(', ');
        }
      });
    }
  }

  @override
  void dispose() {
    _breakfastController.dispose();
    _lunchController.dispose();
    _dinnerController.dispose();
    _sleepHoursController.dispose();
    _exerciseHoursController.dispose();
    _waterTargetController.dispose();
    _pastConditionsController.dispose();
    super.dispose();
  }

  void _onSave() async {
    if (!_formKey.currentState!.validate()) return;

    final repo = ref.read(profileRepositoryProvider);
    final box = Hive.box('patient_profile');
    final data = box.get('current_profile');
    if (data == null) return;

    final profile = PatientProfile.fromJson(Map<String, dynamic>.from(data));

    // Parse past conditions
    List<String> pastConditions = [];
    final pastText = _pastConditionsController.text.trim();
    if (pastText.isNotEmpty) {
      pastConditions = pastText
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }

    final updatedProfile = profile.copyWith(
      foodHabits: _selectedFoodHabits,
      breakfastTime: _breakfastController.text.trim(),
      lunchTime: _lunchController.text.trim(),
      dinnerTime: _dinnerController.text.trim(),
      dailySleepHours: double.tryParse(_sleepHoursController.text),
      weeklyExerciseHours: double.tryParse(_exerciseHoursController.text),
      isSmoking: _isSmoking,
      isAlcohol: _isAlcohol,
      dailyWaterTargetMl: int.tryParse(_waterTargetController.text),
      pastConditions: pastConditions,
    );

    // Save profile to repository
    await repo.saveProfile(updatedProfile);

    // Show success snackbar
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lifestyle profile updated successfully!'),
          backgroundColor: AppColors.taken,
        ),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Complete Your Profile'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Lifestyle & Habits (Optional)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
                const SizedBox(height: 6),
                const Text(
                  'This information is optional and can be filled gradually. It helps personalize your food-drug interaction safety guidelines and lifestyle reminders.',
                  style: TextStyle(color: Colors.grey, fontSize: 13, height: 1.3),
                ),
                const SizedBox(height: 24),

                // Food Habits
                Text('Dietary Style', style: theme.textTheme.titleLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _selectedFoodHabits,
                  hint: const Text('Select dietary style'),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.restaurant_menu_rounded),
                  ),
                  items: _foodHabitOptions.map((opt) {
                    return DropdownMenuItem(value: opt, child: Text(opt));
                  }).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedFoodHabits = val;
                    });
                  },
                ),
                const SizedBox(height: 20),

                // Meal Timings
                Text('Meal Timings', style: theme.textTheme.titleLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _breakfastController,
                        decoration: const InputDecoration(labelText: 'Breakfast', hintText: '08:00'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _lunchController,
                        decoration: const InputDecoration(labelText: 'Lunch', hintText: '13:00'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _dinnerController,
                        decoration: const InputDecoration(labelText: 'Dinner', hintText: '19:30'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Sleep & Exercise
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Sleep (hrs/day)', style: theme.textTheme.titleLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _sleepHoursController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(hintText: 'e.g. 8'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Exercise (hrs/week)', style: theme.textTheme.titleLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _exerciseHoursController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(hintText: 'e.g. 3'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Water Target
                Text('Daily Water Intake Target (ml)', style: theme.textTheme.titleLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _waterTargetController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    hintText: 'e.g. 2000, 3000',
                    prefixIcon: Icon(Icons.water_drop_outlined),
                  ),
                ),
                const SizedBox(height: 20),

                // Smoking & Alcohol Switches
                Row(
                  children: [
                    Expanded(
                      child: SwitchListTile(
                        title: const Text('Smoking', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                        value: _isSmoking,
                        onChanged: (val) {
                          setState(() {
                            _isSmoking = val;
                          });
                        },
                      ),
                    ),
                    Expanded(
                      child: SwitchListTile(
                        title: const Text('Alcohol', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                        value: _isAlcohol,
                        onChanged: (val) {
                          setState(() {
                            _isAlcohol = val;
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Past Medical Conditions
                Text('Past Medical Conditions', style: theme.textTheme.titleLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _pastConditionsController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Appendicitis, Kidney stones (separated by commas)',
                    prefixIcon: Icon(Icons.history_edu_rounded),
                  ),
                ),
                const SizedBox(height: 36),

                // Save Button
                ElevatedButton(
                  onPressed: _onSave,
                  child: const Text('Save Profile Details'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
