import 'dart:math';

class UuidHelper {
  /// Generates a highly unique string key using high-precision timestamp and random values.
  static String generate() {
    final random = Random();
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final randomValue = random.nextInt(1000000);
    return 'med_${timestamp}_$randomValue';
  }
}
