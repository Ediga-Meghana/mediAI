class PatientProfile {
  // Required core variables (Stage 1)
  final String name;
  final int age;
  final String gender;
  final String patientCategory; // pregnant / child / elderly / general adult
  final List<String> conditions;
  final String wakeUpTime; // e.g. "07:00"
  final String sleepTime; // e.g. "22:00"
  final String workShift; // day / night / flexible

  // Optional progressive variables (Stage 4)
  final String? foodHabits; // e.g., Vegetarian, Vegan, Non-Vegetarian
  final String? breakfastTime; // e.g. "08:00"
  final String? lunchTime; // e.g. "13:00"
  final String? dinnerTime; // e.g. "19:30"
  final double? dailySleepHours;
  final double? weeklyExerciseHours;
  final bool? isSmoking;
  final bool? isAlcohol;
  final int? dailyWaterTargetMl;
  final List<String>? pastConditions;

  const PatientProfile({
    required this.name,
    required this.age,
    required this.gender,
    required this.patientCategory,
    required this.conditions,
    required this.wakeUpTime,
    required this.sleepTime,
    required this.workShift,
    this.foodHabits,
    this.breakfastTime,
    this.lunchTime,
    this.dinnerTime,
    this.dailySleepHours,
    this.weeklyExerciseHours,
    this.isSmoking,
    this.isAlcohol,
    this.dailyWaterTargetMl,
    this.pastConditions,
  });

  PatientProfile copyWith({
    String? name,
    int? age,
    String? gender,
    String? patientCategory,
    List<String>? conditions,
    String? wakeUpTime,
    String? sleepTime,
    String? workShift,
    String? foodHabits,
    String? breakfastTime,
    String? lunchTime,
    String? dinnerTime,
    double? dailySleepHours,
    double? weeklyExerciseHours,
    bool? isSmoking,
    bool? isAlcohol,
    int? dailyWaterTargetMl,
    List<String>? pastConditions,
  }) {
    return PatientProfile(
      name: name ?? this.name,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      patientCategory: patientCategory ?? this.patientCategory,
      conditions: conditions ?? this.conditions,
      wakeUpTime: wakeUpTime ?? this.wakeUpTime,
      sleepTime: sleepTime ?? this.sleepTime,
      workShift: workShift ?? this.workShift,
      foodHabits: foodHabits ?? this.foodHabits,
      breakfastTime: breakfastTime ?? this.breakfastTime,
      lunchTime: lunchTime ?? this.lunchTime,
      dinnerTime: dinnerTime ?? this.dinnerTime,
      dailySleepHours: dailySleepHours ?? this.dailySleepHours,
      weeklyExerciseHours: weeklyExerciseHours ?? this.weeklyExerciseHours,
      isSmoking: isSmoking ?? this.isSmoking,
      isAlcohol: isAlcohol ?? this.isAlcohol,
      dailyWaterTargetMl: dailyWaterTargetMl ?? this.dailyWaterTargetMl,
      pastConditions: pastConditions ?? this.pastConditions,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'age': age,
      'gender': gender,
      'patientCategory': patientCategory,
      'conditions': conditions,
      'wakeUpTime': wakeUpTime,
      'sleepTime': sleepTime,
      'workShift': workShift,
      'foodHabits': foodHabits,
      'breakfastTime': breakfastTime,
      'lunchTime': lunchTime,
      'dinnerTime': dinnerTime,
      'dailySleepHours': dailySleepHours,
      'weeklyExerciseHours': weeklyExerciseHours,
      'isSmoking': isSmoking,
      'isAlcohol': isAlcohol,
      'dailyWaterTargetMl': dailyWaterTargetMl,
      'pastConditions': pastConditions,
    };
  }

  factory PatientProfile.fromJson(Map<String, dynamic> json) {
    return PatientProfile(
      name: json['name'] as String? ?? '',
      age: json['age'] as int? ?? 30,
      gender: json['gender'] as String? ?? 'General',
      patientCategory: json['patientCategory'] as String? ?? 'general adult',
      conditions: List<String>.from(json['conditions'] ?? const []),
      wakeUpTime: json['wakeUpTime'] as String? ?? '07:00',
      sleepTime: json['sleepTime'] as String? ?? '22:00',
      workShift: json['workShift'] as String? ?? 'day',
      foodHabits: json['foodHabits'] as String?,
      breakfastTime: json['breakfastTime'] as String?,
      lunchTime: json['lunchTime'] as String?,
      dinnerTime: json['dinnerTime'] as String?,
      dailySleepHours: (json['dailySleepHours'] as num?)?.toDouble(),
      weeklyExerciseHours: (json['weeklyExerciseHours'] as num?)?.toDouble(),
      isSmoking: json['isSmoking'] as bool?,
      isAlcohol: json['isAlcohol'] as bool?,
      dailyWaterTargetMl: json['dailyWaterTargetMl'] as int?,
      pastConditions: json['pastConditions'] != null 
          ? List<String>.from(json['pastConditions'] as List) 
          : null,
    );
  }
}
