// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get updateDialogTitle => '새 버전 출시!';

  @override
  String get updateDialogMessage => '여러분의 의견을 반영해 게임을 개선했어요. 업데이트를 진행할까요?';

  @override
  String get updateDialogLater => '나중에';

  @override
  String get updateDialogUpdate => '업데이트';

  @override
  String get settingsScreenTitle => '설정';

  @override
  String get settingsLanguageTitle => '언어';

  @override
  String get settingsSystemLanguage => '시스템 언어';

  @override
  String get settingsBackgroundMusicTitle => '배경 음악';

  @override
  String get settingsBackgroundMusicDescription => '게임 플레이 중 배경 음악을 재생해요.';

  @override
  String get settingsVibrationTitle => '진동';

  @override
  String get settingsVibrationDescription => '게임 중 실수 발생 시 진동을 울려요.';

  @override
  String get settingsBalloonEffectTitle => '풍선 효과';

  @override
  String get settingsBalloonEffectDescription => '풍선이 터질 때 효과를 재생해요.';

  @override
  String get balloonEffectSettingsTitle => '풍선 효과 설정';

  @override
  String get balloonEffectTypeTitle => '효과 종류';

  @override
  String get balloonEffectConfetti => '컨페티';

  @override
  String get balloonEffectConfettiMode => '컨페티 종류';

  @override
  String get balloonEffectBasic => '기본';

  @override
  String get balloonEffectSingle => '단일 색상';

  @override
  String get balloonEffectMix => '색상 믹스';

  @override
  String get balloonEffectRainbow => '무지개';

  @override
  String get balloonEffectColorSelection => '색상 선택';

  @override
  String get balloonEffectColor => '색상';

  @override
  String get balloonEffectColor1 => '색상 1';

  @override
  String get balloonEffectColor2 => '색상 2';

  @override
  String get balloonEffectColor3 => '색상 3';

  @override
  String get balloonEffectColor4 => '색상 4';

  @override
  String get balloonEffectDuplicateColorsMessage => '중복없이 색상을 골라주세요';

  @override
  String balloonEffectSelectColorNumberMessage(int colorNumber) {
    return '색상 $colorNumber번을 선택해주세요';
  }

  @override
  String get balloonEffectSize => '크기';

  @override
  String get balloonEffectSave => '저장';

  @override
  String get balloonEffectSavedToast => '풍선 효과를 저장했습니다.';

  @override
  String get balloonEffectUnsavedTitle => '저장하시겠습니까?';

  @override
  String get balloonEffectUnsavedMessage => '변경한 풍선 효과 설정을 저장할까요?';

  @override
  String get balloonEffectKeepEditing => '계속 편집';

  @override
  String get balloonEffectDiscard => '저장 안 함';

  @override
  String get homeScreenTapToStart => '터치하세요!';

  @override
  String get gameListScreenTitle => '게임 목록';

  @override
  String get game01Title => '둥실둥실';

  @override
  String get game01Description => '폭탄을 피해 풍선을 터뜨리세요!';

  @override
  String game01BestScore(int score) {
    return '풍선 $score개';
  }

  @override
  String get game02Title => '구구단을 외자';

  @override
  String get game02Description => '구구단 정답 풍선을 터뜨리세요!';

  @override
  String game02BestScore(int score) {
    return '$score개 정답';
  }

  @override
  String get game03Title => '사칙연산';

  @override
  String get game03Description => '정답 갯수만큼 풍선을 옮겨주세요!';

  @override
  String game03BestScore(int score) {
    return '$score개 정답';
  }

  @override
  String get gameListScreenNoRecord => '기록 없음';

  @override
  String get baseGameStateAdTimeTitle => '^_^';

  @override
  String get baseGameStateAdTimeMessage => '당신의 하루를 응원합니다!';

  @override
  String get baseGameStateConfirmButton => '확인';

  @override
  String get baseGameStateListButton => '목록으로';

  @override
  String get baseGameStateNewGameButton => '새로 시작';

  @override
  String get baseGameStatePauseTitle => '일시정지';

  @override
  String get baseGameStatePauseMessage => '게임을 중단하시겠습니까?';

  @override
  String get baseGameStateQuitButton => '중단하기';

  @override
  String get baseGameStateContinueButton => '계속하기';

  @override
  String get game01ScreenSecondUnit => '초';

  @override
  String get game01ScreenMissUnit => '개';

  @override
  String get game01ScreenBalloonUnit => '개';

  @override
  String game01ScreenStartMessage(int maxMiss) {
    return '풍선을 놓치거나 폭탄을 터치하면 생명이 줄어요!\n생명 $maxMiss개를 모두 잃으면 게임 종료!\n시간이 지날수록 풍선이 더 빠르고 자주 나와요!';
  }

  @override
  String get game01ScreenStartButton => '게임 시작';

  @override
  String get game01ScreenGameOverTitle => '게임 종료!';

  @override
  String game01ScreenGameOverMessage(int maxMiss, int score) {
    return '생명 $maxMiss개를 모두 잃었어요!\n이번 기록: 풍선 $score개';
  }

  @override
  String get game01ScreenRetryButton => '다시 시도';

  @override
  String get game01ScreenAllClearedTitle => '전체 클리어!';

  @override
  String game01ScreenAllClearedMessage(int levelCount) {
    return '$levelCount개 단계를 모두 완료했어요!\n정말 대단해요!';
  }

  @override
  String get game01ScreenConfirmButton => '확인';

  @override
  String get game02ScreenScoreUnit => '점';

  @override
  String get game02ScreenSecondUnit => '초';

  @override
  String get game02ScreenCorrectFeedback => '딩동댕!';

  @override
  String get game02ScreenIncorrectFeedback => '땡!';

  @override
  String get game02ScreenStartMessage => '구구단의 정답을 찾아 터뜨리세요!';

  @override
  String get game02ScreenStartButton => '게임 시작';

  @override
  String get game02ScreenGameOverTitle => '시간 종료!';

  @override
  String game02ScreenGameOverMessage(int score) {
    return '맞힌 개수 : $score';
  }

  @override
  String get game02ScreenConfirmButton => '확인';

  @override
  String get game03ScreenScoreUnit => '점';

  @override
  String get game03ScreenSecondUnit => '초';

  @override
  String get game03ScreenCorrectFeedback => '딩동댕!';

  @override
  String get game03ScreenIncorrectFeedback => '땡!';

  @override
  String get game03ScreenDropPrompt => '같은 색 풍선을 이곳으로 옮기세요!';

  @override
  String get game03ScreenStartMessage => '정답 갯수만큼 풍선을 옮기세요!';

  @override
  String get game03ScreenStartButton => '게임 시작';

  @override
  String get game03ScreenGameOverTitle => '시간 종료!';

  @override
  String game03ScreenGameOverMessage(int score) {
    return '최종 점수 : $score';
  }

  @override
  String get game03ScreenConfirmButton => '확인';

  @override
  String get game04Title => '스피드 챌린지';

  @override
  String get game04Description => '색상 미션에 맞춰 풍선 100개를 빠르게 터뜨리세요!';

  @override
  String game04BestTime(String time) {
    return '$time초';
  }

  @override
  String get game04ScreenBalloonsUnit => '개';

  @override
  String get game04ScreenSecondsUnit => '초';

  @override
  String get game04ScreenColorRule => '이 색 풍선을 터뜨려요';

  @override
  String get game04ScreenStartMessage =>
      '색상 미션에 맞춰 풍선 100개를 최대한 빠르게 터뜨리세요!\n10개를 터뜨릴 때마다 목표 색상이 바뀝니다.';

  @override
  String get game04ScreenStartButton => '게임 시작';

  @override
  String get game04ScreenCompleteTitle => '스피드 챌린지 완료!';

  @override
  String game04ScreenCompleteMessage(String time) {
    return '걸린 시간: $time';
  }

  @override
  String get game04ScreenTimeoutTitle => '시간 초과!';

  @override
  String game04ScreenTimeoutMessage(String time) {
    return '타임아웃: $time';
  }

  @override
  String get game04ScreenRuleChangeFeedback => '룰 체인지!';
}
