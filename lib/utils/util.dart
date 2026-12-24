class Util {
  static String formatElapsedTime(int milliseconds, {String locale = 'ko', int fractionDigits = 2}) {
    final int totalSeconds = milliseconds ~/ 1000;
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;
    final bool english = locale.startsWith('en');
    final String fraction = fractionDigits == 1
        ? '.${(milliseconds ~/ 100) % 10}'
        : '.${((milliseconds ~/ 10) % 100).toString().padLeft(2, '0')}';
    final String secondText = '$seconds$fraction${english ? 's' : '초'}';
    if (minutes == 0) return secondText;
    return '$minutes${english ? 'm' : '분'} $secondText';
  }
}
