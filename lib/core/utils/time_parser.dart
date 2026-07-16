class TimeParser {
  /// Parses natural language times (e.g., "7 AM", "10:30 PM", "22:00") into a standardized "HH:mm" format.
  /// Returns null if parsing fails.
  static String? parseTime(String text) {
    text = text.trim().toLowerCase();
    
    // 1. Try matching "HH:MM AM/PM" or "HH:MM"
    final regex = RegExp(r'(\d{1,2}):(\d{2})\s*(am|pm)?');
    final match = regex.firstMatch(text);
    if (match != null) {
      int hour = int.parse(match.group(1)!);
      final minute = int.parse(match.group(2)!);
      final amPm = match.group(3);
      
      if (amPm == 'pm' && hour < 12) hour += 12;
      if (amPm == 'am' && hour == 12) hour = 0;
      
      if (hour >= 0 && hour <= 23 && minute >= 0 && minute <= 59) {
        return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
      }
      return null;
    }

    // 2. Try matching single hour format like "7 AM" or "22"
    final singleHourRegex = RegExp(r'^(\d{1,2})\s*(am|pm)?$');
    final singleMatch = singleHourRegex.firstMatch(text);
    if (singleMatch != null) {
      int hour = int.parse(singleMatch.group(1)!);
      final amPm = singleMatch.group(2);
      
      if (amPm == 'pm' && hour < 12) hour += 12;
      if (amPm == 'am' && hour == 12) hour = 0;
      
      if (hour >= 0 && hour <= 23) {
        return '${hour.toString().padLeft(2, '0')}:00';
      }
    }

    return null;
  }
}
