class Medicine {
  final String id;
  final String name;
  final String dosage;
  final String frequency; // once daily, twice daily, three times daily, four times daily, as needed
  final int durationDays;
  final DateTime startDate;
  final String? doctorName;
  final int stockCount;
  final int refillThreshold;
  final DateTime createdDate;

  const Medicine({
    required this.id,
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.durationDays,
    required this.startDate,
    this.doctorName,
    required this.stockCount,
    required this.refillThreshold,
    required this.createdDate,
  });

  Medicine copyWith({
    String? id,
    String? name,
    String? dosage,
    String? frequency,
    int? durationDays,
    DateTime? startDate,
    String? doctorName,
    int? stockCount,
    int? refillThreshold,
    DateTime? createdDate,
  }) {
    return Medicine(
      id: id ?? this.id,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      frequency: frequency ?? this.frequency,
      durationDays: durationDays ?? this.durationDays,
      startDate: startDate ?? this.startDate,
      doctorName: doctorName ?? this.doctorName,
      stockCount: stockCount ?? this.stockCount,
      refillThreshold: refillThreshold ?? this.refillThreshold,
      createdDate: createdDate ?? this.createdDate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'dosage': dosage,
      'frequency': frequency,
      'durationDays': durationDays,
      'startDate': startDate.toIso8601String(),
      'doctorName': doctorName,
      'stockCount': stockCount,
      'refillThreshold': refillThreshold,
      'createdDate': createdDate.toIso8601String(),
    };
  }

  factory Medicine.fromJson(Map<String, dynamic> json) {
    return Medicine(
      id: json['id'] as String,
      name: json['name'] as String,
      dosage: json['dosage'] as String,
      frequency: json['frequency'] as String,
      durationDays: json['durationDays'] as int,
      startDate: DateTime.parse(json['startDate'] as String),
      doctorName: json['doctorName'] as String?,
      stockCount: json['stockCount'] as int,
      refillThreshold: json['refillThreshold'] as int,
      createdDate: DateTime.parse(json['createdDate'] as String),
    );
  }
}
