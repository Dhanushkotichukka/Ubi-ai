import 'package:intl/intl.dart';

class UbiSecurityUtils {
  /// Generates the dynamic last digit based on the current time.
  /// Morning (6:00 AM – 12:00 PM) → 1
  /// Afternoon (12:00 PM – 5:00 PM) → 2
  /// Evening/Night (5:00 PM – 5:59 AM) → 3
  static int getDynamicTimeDigit() {
    final now = DateTime.now();
    final hour = now.hour;

    if (hour >= 6 && hour < 12) {
      return 1;
    } else if (hour >= 12 && hour < 17) {
      return 2;
    } else {
      return 3;
    }
  }

  /// Verifies a 5-digit PIN where the first 4 are the base PIN 
  /// and the 5th is the dynamic time digit.
  static bool verifyDynamicPin(String enteredPin, String storedBasePin) {
    if (enteredPin.length != 5) return false;

    final enteredBase = enteredPin.substring(0, 4);
    final enteredDynamic = int.tryParse(enteredPin[4]);
    final expectedDynamic = getDynamicTimeDigit();

    return enteredBase == storedBasePin && enteredDynamic == expectedDynamic;
  }
}
