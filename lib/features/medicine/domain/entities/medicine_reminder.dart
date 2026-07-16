class MedicineReminder {
  final String id;
  final String medicineId;
  final String medicineName;
  final DateTime scheduledTime;
  final String status; // taken, missed, pending, skipped
  final String? reason;
  final DateTime? takenTime;

  const MedicineReminder({
    required this.id,
    required this.medicineId,
    required this.medicineName,
    required this.scheduledTime,
    required this.status,
    this.reason,
    this.takenTime,
  });

  MedicineReminder copyWith({
    String? id,
    String? medicineId,
    String? medicineName,
    DateTime? scheduledTime,
    String? status,
    String? reason,
    DateTime? takenTime,
  }) {
    return MedicineReminder(
      id: id ?? this.id,
      medicineId: medicineId ?? this.medicineId,
      medicineName: medicineName ?? this.medicineName,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      status: status ?? this.status,
      reason: reason ?? this.reason,
      takenTime: takenTime ?? this.takenTime,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'medicineId': medicineId,
      'medicineName': medicineName,
      'scheduledTime': scheduledTime.toIso8601String(),
      'status': status,
      'reason': reason,
      'takenTime': takenTime?.toIso8601String(),
    };
  }

  factory MedicineReminder.fromJson(Map<String, dynamic> json) {
    return MedicineReminder(
      id: json['id'] as String,
      medicineId: json['medicineId'] as String,
      medicineName: json['medicineName'] as String,
      scheduledTime: DateTime.parse(json['scheduledTime'] as String),
      status: json['status'] as String,
      reason: json['reason'] as String?,
      takenTime: json['takenTime'] != null ? DateTime.parse(json['takenTime'] as String) : null,
    );
  }
}
