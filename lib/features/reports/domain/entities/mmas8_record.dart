class Mmas8Record {
  final String id;
  final DateTime date;
  final Map<int, int> answers; // Question index (1-8) -> Answer selection value
  final double score; // Standardized score sum between 0.0 and 8.0
  final String adherenceLevel; // Low (<6), Medium (6 to <8), High (8)

  const Mmas8Record({
    required this.id,
    required this.date,
    required this.answers,
    required this.score,
    required this.adherenceLevel,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'answers': answers.map((k, v) => MapEntry(k.toString(), v)),
      'score': score,
      'adherenceLevel': adherenceLevel,
    };
  }

  factory Mmas8Record.fromJson(Map<String, dynamic> json) {
    final rawAnswers = json['answers'] as Map;
    final Map<int, int> answersMap = {};
    rawAnswers.forEach((key, val) {
      answersMap[int.parse(key.toString())] = val as int;
    });

    return Mmas8Record(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      answers: answersMap,
      score: (json['score'] as num).toDouble(),
      adherenceLevel: json['adherenceLevel'] as String,
    );
  }
}
