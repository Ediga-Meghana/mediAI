import '../../../onboarding/domain/entities/patient_profile.dart';
import '../entities/medicine.dart';
import '../entities/medicine_reminder.dart';

class ScheduleGenerator {
  /// Generates a list of [MedicineReminder] events for a [Medicine] based on a [PatientProfile].
  static List<MedicineReminder> generateSchedule(
    Medicine medicine,
    PatientProfile profile,
  ) {
    final List<MedicineReminder> reminders = [];
    
    // Parse wake and sleep times
    final wakeParts = profile.wakeUpTime.split(':');
    final sleepParts = profile.sleepTime.split(':');
    
    final wakeHour = int.parse(wakeParts[0]);
    final wakeMin = int.parse(wakeParts[1]);
    
    final sleepHour = int.parse(sleepParts[0]);
    final sleepMin = int.parse(sleepParts[1]);

    // Determine target dose times relative to wake/sleep cycle (in minutes from midnight)
    final List<Map<String, int>> dailyTimes = [];
    final frequency = medicine.frequency.toLowerCase();

    if (frequency.contains('once')) {
      // 1 hour after waking up
      dailyTimes.add({'hour': wakeHour + 1, 'minute': wakeMin});
    } else if (frequency.contains('twice')) {
      // 1 hour after waking up, 2 hours before sleeping
      dailyTimes.add({'hour': wakeHour + 1, 'minute': wakeMin});
      dailyTimes.add({'hour': sleepHour - 2, 'minute': sleepMin});
    } else if (frequency.contains('three')) {
      // 1 hour after waking, midpoint, 2 hours before sleeping
      final morningHour = wakeHour + 1;
      final eveningHour = (sleepHour < morningHour) ? (sleepHour + 24 - 2) : (sleepHour - 2);
      final midHour = (morningHour + eveningHour) ~/ 2;
      
      dailyTimes.add({'hour': morningHour, 'minute': wakeMin});
      dailyTimes.add({'hour': midHour % 24, 'minute': (wakeMin + sleepMin) ~/ 2});
      dailyTimes.add({'hour': eveningHour % 24, 'minute': sleepMin});
    } else if (frequency.contains('four')) {
      // Divide the active waking time window into 4 equal segments
      final morningHour = wakeHour + 1;
      final eveningHour = (sleepHour < morningHour) ? (sleepHour + 24 - 1) : (sleepHour - 1);
      final interval = (eveningHour - morningHour) / 3;

      for (int i = 0; i < 4; i++) {
        final h = morningHour + (interval * i);
        dailyTimes.add({'hour': h.toInt() % 24, 'minute': (wakeMin + (sleepMin - wakeMin) * (i / 3)).toInt()});
      }
    } else {
      // "As needed" or other custom: default to midday (12:00)
      dailyTimes.add({'hour': 12, 'minute': 0});
    }

    // Generate reminders for each day of the duration
    for (int day = 0; day < medicine.durationDays; day++) {
      final baseDate = medicine.startDate.add(Duration(days: day));
      
      for (int t = 0; t < dailyTimes.length; t++) {
        final timeMap = dailyTimes[t];
        final reminderTime = _buildDateTime(baseDate, timeMap['hour']!, timeMap['minute']!);
        
        final reminderId = '${medicine.id}_day${day}_time$t';
        reminders.add(
          MedicineReminder(
            id: reminderId,
            medicineId: medicine.id,
            medicineName: medicine.name,
            scheduledTime: reminderTime,
            status: 'pending',
          ),
        );
      }
    }

    return reminders;
  }

  static DateTime _buildDateTime(DateTime baseDate, int hour, int minute) {
    int finalHour = hour;
    int finalMinute = minute;

    if (finalMinute >= 60) {
      finalHour += finalMinute ~/ 60;
      finalMinute = finalMinute % 60;
    } else if (finalMinute < 0) {
      finalHour -= (finalMinute.abs() ~/ 60) + 1;
      finalMinute = 60 - (finalMinute.abs() % 60);
    }

    int extraDays = 0;
    if (finalHour >= 24) {
      extraDays = finalHour ~/ 24;
      finalHour = finalHour % 24;
    } else if (finalHour < 0) {
      extraDays = (finalHour / 24).floor();
      finalHour = 24 + (finalHour % 24);
    }

    final targetDate = baseDate.add(Duration(days: extraDays));
    return DateTime(
      targetDate.year,
      targetDate.month,
      targetDate.day,
      finalHour,
      finalMinute,
    );
  }
}
