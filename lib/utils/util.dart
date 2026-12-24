class Util {
  static String formatRecordTime(int milliseconds, {String locale = 'ko'}) {
    final bool english = locale.startsWith('en');
    final int totalSeconds = milliseconds ~/ 1000;
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;
    final String hundredths = ((milliseconds ~/ 10) % 100).toString().padLeft(2, '0');
    final String minuteText = minutes > 0 ? '$minutes${english ? 'm' : '분'} ' : '';
    return '$minuteText$seconds${english ? 's' : '초'} $hundredths';
  }

  static String formatElapsedTime(int milliseconds, {String locale = 'ko', int fractionDigits = 2}) {
    final int totalSeconds = milliseconds ~/ 1000;
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;
    final bool english = locale.startsWith('en');
    if (fractionDigits == 1) {
      final String minuteText = minutes > 0 ? '$minutes${english ? 'm' : '분'} ' : '';
      return '$minuteText$seconds${english ? 's' : '초'} ${(milliseconds ~/ 100) % 10}';
    }
    final String fraction = '.${((milliseconds ~/ 10) % 100).toString().padLeft(2, '0')}';
    final String secondText = '$seconds$fraction${english ? 's' : '초'}';
    if (minutes == 0) return secondText;
    return '$minutes${english ? 'm' : '분'} $secondText';
  }
}
