import 'package:flutter/cupertino.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences
class GameStorage {
  GameStorage._();

  static const String adCountKey = 'adCount';
  static const String adBalloonEffectCountKey = 'adBalloonEffectCount';

  static const String bestScoreGame01 = 'bestScoreGame01';
  static const String bestScoreGame02 = 'bestScoreGame02';
  static const String bestScoreGame03 = 'bestScoreGame03';
  static const String bestScoreGame04 = 'bestScoreGame04';

  static const String settingGameBGM = 'settingGameBGM';
  static const String settingVibration = 'settingVibration';
  static const String settingLanguage = 'settingLanguage';
  static const String settingBalloonEffect = 'settingBalloonEffect';

  static const String balloonEffectType = 'balloonEffectType';
  static const String balloonEffectTypeConfettiMode = 'balloonEffectTypeConfettiMode';
  static const String balloonEffectTypeConfettiColor1 = 'balloonEffectTypeConfettiColor1';
  static const String balloonEffectTypeConfettiColor2 = 'balloonEffectTypeConfettiColor2';
  static const String balloonEffectTypeConfettiColor3 = 'balloonEffectTypeConfettiColor3';
  static const String balloonEffectTypeConfettiColor4 = 'balloonEffectTypeConfettiColor4';

  // ───────── 언어 ─────────

  static Future<int> getLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getInt(settingLanguage) ?? 0;
    return value >= 0 && value <= 2 ? value : 0;
  }

  static Future<void> setLanguage(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(settingLanguage, value);
  }

  // ───────── 배경 음악 ─────────

  static Future<bool> getGameBGM() async =>
      _getBool(settingGameBGM, defaultValue: true);

  static Future<void> setGameBGM(bool value) async =>
      _setBool(settingGameBGM, value);

  // ───────── 진동 ─────────

  static Future<bool> getVibration() async =>
      _getBool(settingVibration, defaultValue: true);

  static Future<void> setVibration(bool value) async =>
      _setBool(settingVibration, value);

  // ───────── 풍선 효과 ─────────
  static Future<bool> getBalloonEffect() async =>
      _getBool(settingBalloonEffect, defaultValue: true);

  static Future<void> setBalloonEffect(bool value) async =>
      _setBool(settingBalloonEffect, value);

  // ───────── 광고 카운트 ─────────

  static Future<int> getAdCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(adCountKey) ?? 0;
  }

  static Future<void> setAdCount(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(adCountKey, value);
  }

  static Future<int> incrementAdCount() async {
    final prefs = await SharedPreferences.getInstance();
    final int next = (prefs.getInt(adCountKey) ?? 0) + 1;
    await prefs.setInt(adCountKey, next);
    return next;
  }

  static Future<int> incrementAdBalloonEffectCount() async {
    final prefs = await SharedPreferences.getInstance();
    final next = (prefs.getInt(adBalloonEffectCountKey) ?? 0) + 1;
    await prefs.setInt(adBalloonEffectCountKey, next);
    return next;
  }

  // ───────── 최고 기록 ─────────

  /// 최고 기록이 저장될 때마다 값이 바뀐다. 목록 화면이 이를 듣고 다시 읽는다.
  static final ValueNotifier<int> bestScoreChanged = ValueNotifier<int>(0);

  static Future<int> getBestScore(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(key) ?? 0;
  }

  /// 완료 시간(밀리초)이 기존 기록보다 짧을 때만 저장한다. 첫 기록도 저장한다.
  static Future<bool> saveBestTimeIfLower(String key, int milliseconds) async {
    if (milliseconds <= 0) return false;
    final prefs = await SharedPreferences.getInstance();
    final int best = prefs.getInt(key) ?? 0;
    if (best > 0 && milliseconds >= best) return false;
    await prefs.setInt(key, milliseconds);
    bestScoreChanged.value++;
    return true;
  }

  /// 기존 최고 기록보다 높을 때만 덮어쓴다. 갱신했으면 true.
  static Future<bool> saveBestScoreIfHigher(String key, int score) async {
    if (score <= 0) return false;
    final prefs = await SharedPreferences.getInstance();
    final int best = prefs.getInt(key) ?? 0;
    if (score <= best) return false;
    await prefs.setInt(key, score);
    bestScoreChanged.value++;
    return true;
  }

  // ───────── 자료형 ─────────

  static Future<bool> _getBool(String key, {required bool defaultValue}) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(key) ?? defaultValue;
  }

  static Future<void> _setBool(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  static Future<int> getInt(String key, {required int defaultValue}) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(key) ?? defaultValue;
  }

  static Future<void> setInt(String key, int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(key, value);
  }

  static Future<int> getConfettiMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(balloonEffectTypeConfettiMode) ?? 1;
  }

  static Future<List<int>> getConfettiColors() async {
    final prefs = await SharedPreferences.getInstance();
    return [
      prefs.getInt(balloonEffectTypeConfettiColor1) ?? 0,
      prefs.getInt(balloonEffectTypeConfettiColor2) ?? 0,
      prefs.getInt(balloonEffectTypeConfettiColor3) ?? 0,
      prefs.getInt(balloonEffectTypeConfettiColor4) ?? 0,
    ];
  }

  static Future<void> setConfettiColors(List<int> colors) async {
    if (colors.length != 4) throw ArgumentError.value(colors.length, 'colors.length', 'Must be 4');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(balloonEffectTypeConfettiColor1, colors[0]);
    await prefs.setInt(balloonEffectTypeConfettiColor2, colors[1]);
    await prefs.setInt(balloonEffectTypeConfettiColor3, colors[2]);
    await prefs.setInt(balloonEffectTypeConfettiColor4, colors[3]);
  }

}
