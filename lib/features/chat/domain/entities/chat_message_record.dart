class ChatMessageRecord {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final bool disclaimerAttached; // True if response references personal health details & requires warning banners

  const ChatMessageRecord({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.disclaimerAttached = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'isUser': isUser,
      'timestamp': timestamp.toIso8601String(),
      'disclaimerAttached': disclaimerAttached,
    };
  }

  factory ChatMessageRecord.fromJson(Map<String, dynamic> json) {
    return ChatMessageRecord(
      id: json['id'] as String,
      text: json['text'] as String,
      isUser: json['isUser'] as bool,
      timestamp: DateTime.parse(json['timestamp'] as String),
      disclaimerAttached: json['disclaimerAttached'] as bool? ?? false,
    );
  }
}
