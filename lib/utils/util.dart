class Util {

  static String formatElapsedTime(int milliseconds) {
    final int totalHundredths = milliseconds ~/ 10;
    final int hundredths = totalHundredths % 100;
    final int totalSeconds = totalHundredths ~/ 100;
    final int seconds = totalSeconds % 60;
    final int totalMinutes = totalSeconds ~/ 60;
    final String fraction = hundredths.toString().padLeft(2, '0');

    if (totalMinutes > 0) return '$totalMinutes분 $seconds초 $fraction';
    return '$totalSeconds초 $fraction';
  }

}