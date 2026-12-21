// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get updateDialogTitle => 'A new version is here!';

  @override
  String get updateDialogMessage =>
      'We\'ve improved the game based on your feedback. Would you like to update?';

  @override
  String get updateDialogLater => 'Later';

  @override
  String get updateDialogUpdate => 'Update';

  @override
  String get settingsScreenTitle => 'Settings';

  @override
  String get settingsLanguageTitle => 'Language';

  @override
  String get settingsSystemLanguage => 'System Language';

  @override
  String get settingsBackgroundMusicTitle => 'Background Music';

  @override
  String get settingsBackgroundMusicDescription =>
      'Play background music during gameplay.';

  @override
  String get settingsVibrationTitle => 'Vibration';

  @override
  String get settingsVibrationDescription =>
      'Vibrate when you make a mistake during a game.';

  @override
  String get settingsBalloonEffectTitle => 'Balloon effects';

  @override
  String get settingsBalloonEffectDescription =>
      'Play an effect when a balloon pops.';

  @override
  String get balloonEffectSettingsTitle => 'Balloon effect settings';

  @override
  String get balloonEffectTypeTitle => 'Effect type';

  @override
  String get balloonEffectConfetti => 'Confetti';

  @override
  String get balloonEffectConfettiMode => 'Confetti style';

  @override
  String get balloonEffectBasic => 'Basic';

  @override
  String get balloonEffectSingle => 'Single color';

  @override
  String get balloonEffectMix => 'Color mix';

  @override
  String get balloonEffectRainbow => 'Rainbow';

  @override
  String get balloonEffectColorSelection => 'Color selection';

  @override
  String get balloonEffectColor => 'Color';

  @override
  String get balloonEffectColor1 => 'Color 1';

  @override
  String get balloonEffectColor2 => 'Color 2';

  @override
  String get balloonEffectColor3 => 'Color 3';

  @override
  String get balloonEffectColor4 => 'Color 4';

  @override
  String get balloonEffectDuplicateColorsMessage =>
      'Please choose colors without duplicates.';

  @override
  String balloonEffectSelectColorNumberMessage(int colorNumber) {
    return 'Please select color $colorNumber.';
  }

  @override
  String get balloonEffectSize => 'Size';

  @override
  String get balloonEffectSave => 'Save';

  @override
  String get balloonEffectSavedToast => 'Balloon effect saved.';

  @override
  String get balloonEffectUnsavedTitle => 'Save changes?';

  @override
  String get balloonEffectUnsavedMessage =>
      'Would you like to save your balloon effect changes?';

  @override
  String get balloonEffectKeepEditing => 'Keep editing';

  @override
  String get balloonEffectDiscard => 'Discard';

  @override
  String get homeScreenTapToStart => 'Tap to Start!';

  @override
  String get gameListScreenTitle => 'Select a Game';

  @override
  String get game01Title => 'Floating Balloons';

  @override
  String get game01Description => 'Pop balloons while avoiding the bombs!';

  @override
  String game01BestScore(int score) {
    return '$score balloons popped';
  }

  @override
  String get game02Title => 'Multiplication Challenge';

  @override
  String get game02Description =>
      'Pop the balloons with the correct multiplication answers!';

  @override
  String game02BestScore(int score) {
    return '$score Correct Answers';
  }

  @override
  String get game03Title => 'Arithmetic Challenge';

  @override
  String get game03Description =>
      'Move the number of balloons matching the answer!';

  @override
  String game03BestScore(int score) {
    return '$score Correct Answers';
  }

  @override
  String get gameListScreenNoRecord => 'No Record';

  @override
  String get baseGameStateAdTimeTitle => '^_^';

  @override
  String get baseGameStateAdTimeMessage => 'We’re cheering you on today!';

  @override
  String get baseGameStateConfirmButton => 'Confirm';

  @override
  String get baseGameStateListButton => 'Back to List';

  @override
  String get baseGameStateNewGameButton => 'New Game';

  @override
  String get baseGameStatePauseTitle => 'Paused ️';

  @override
  String get baseGameStatePauseMessage => 'Do you want to quit the game?';

  @override
  String get baseGameStateQuitButton => 'Quit';

  @override
  String get baseGameStateContinueButton => 'Continue';

  @override
  String get game01ScreenSecondUnit => 'sec';

  @override
  String get game01ScreenMissUnit => '';

  @override
  String get game01ScreenBalloonUnit => 'popped';

  @override
  String game01ScreenStartMessage(int maxMiss) {
    return 'Missing a balloon or tapping a bomb costs a life!\nLose all $maxMiss lives and the game ends.\nBalloons get faster and appear more often over time!';
  }

  @override
  String get game01ScreenStartButton => 'Start Game';

  @override
  String get game01ScreenGameOverTitle => 'Game Over!';

  @override
  String game01ScreenGameOverMessage(int maxMiss, int score) {
    return 'You lost all $maxMiss lives!\nScore: $score balloons popped';
  }

  @override
  String get game01ScreenRetryButton => 'Try Again';

  @override
  String get game01ScreenAllClearedTitle => 'All Levels Cleared!';

  @override
  String game01ScreenAllClearedMessage(int levelCount) {
    return 'You completed all $levelCount levels!\nAmazing job!';
  }

  @override
  String get game01ScreenConfirmButton => 'OK';

  @override
  String get game02ScreenScoreUnit => 'pts';

  @override
  String get game02ScreenSecondUnit => 'sec';

  @override
  String get game02ScreenCorrectFeedback => 'Correct!';

  @override
  String get game02ScreenIncorrectFeedback => 'Incorrect!';

  @override
  String get game02ScreenStartMessage =>
      'Pop the balloon with the correct multiplication answer!';

  @override
  String get game02ScreenStartButton => 'Start Game';

  @override
  String get game02ScreenGameOverTitle => 'Time\'s Up!';

  @override
  String game02ScreenGameOverMessage(int score) {
    return 'Correct Answers: $score';
  }

  @override
  String get game02ScreenConfirmButton => 'OK';

  @override
  String get game03ScreenScoreUnit => 'pts';

  @override
  String get game03ScreenSecondUnit => 'sec';

  @override
  String get game03ScreenCorrectFeedback => 'Correct!';

  @override
  String get game03ScreenIncorrectFeedback => 'Incorrect!';

  @override
  String get game03ScreenDropPrompt => 'Drag matching balloons here!';

  @override
  String get game03ScreenStartMessage =>
      'Move the number of balloons matching the answer!';

  @override
  String get game03ScreenStartButton => 'Start Game';

  @override
  String get game03ScreenGameOverTitle => 'Time\'s Up!';

  @override
  String game03ScreenGameOverMessage(int score) {
    return 'Final Score: $score';
  }

  @override
  String get game03ScreenConfirmButton => 'OK';

  @override
  String get game04Title => 'Speed Challenge';

  @override
  String get game04Description =>
      'Pop 100 balloons according to the color mission as fast as you can!';

  @override
  String game04BestTime(String time) {
    return '${time}s';
  }

  @override
  String get game04ScreenBalloonsUnit => 'popped';

  @override
  String get game04ScreenSecondsUnit => 'sec';

  @override
  String get game04ScreenColorRule => 'Pop this color';

  @override
  String get game04ScreenStartMessage =>
      'Complete the color mission by popping all 100 balloons as fast as you can!\nThe target color changes every 10 balloons.';

  @override
  String get game04ScreenStartButton => 'Start Game';

  @override
  String get game04ScreenCompleteTitle => 'Speed Challenge Complete!';

  @override
  String game04ScreenCompleteMessage(String time) {
    return 'Time: $time';
  }

  @override
  String get game04ScreenTimeoutTitle => 'Time\'s Up!';

  @override
  String game04ScreenTimeoutMessage(String time) {
    return 'Timeout: $time';
  }

  @override
  String get game04ScreenRuleChangeFeedback => 'Rule Change!';
}
