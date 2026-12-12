import 'package:flutter/cupertino.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences
class GameStorage {
  GameStorage._();

  static const String adCountKey = 'adCount';
  static const String bestScoreGame01 = 'bestScoreGame01';
  static const String bestScoreGame02 = 'bestScoreGame02';
  static const String bestScoreGame03 = 'bestScoreGame03';
  static const String bestScoreGame04 = 'bestScoreGame04';
  static const String settingBackgroundMusic = 'settingBackgroundMusic';
  static const String settingVibration = 'settingVibration';
  static const String settingBalloonEffect = 'settingBalloonEffect';
  static const String balloonEffectType = 'balloonEffectType';
  static const String balloonEffectTypeConfettiMode = 'balloonEffectTypeConfettiMode';
  static const String balloonEffectTypeConfettiColor = 'balloonEffectTypeConfettiColor';
  static const String balloonEffectTypeConfettiColor1 = 'balloonEffectTypeConfettiColor1';
  static const String balloonEffectTypeConfettiColor2 = 'balloonEffectTypeConfettiColor2';
  static const String balloonEffectTypeAnimalSpecies = 'balloonEffectTypeAnimalSpecies';
  static const String balloonEffectTypeAnimalColor = 'balloonEffectTypeAnimalColor';
  static const String balloonEffectTypeAnimalSize = 'balloonEffectTypeAnimalSize';
  static const String settingLanguage = 'settingLanguage';

  static Future<int> getLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getInt(settingLanguage) ?? 0;
    return value >= 0 && value <= 2 ? value : 0;
  }

  static Future<void> setLanguage(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(settingLanguage, value);
  }

  static Future<bool> getBool(String key, {required bool defaultValue}) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(key) ?? defaultValue;
  }

  static Future<void> setBool(String key, bool value) async {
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

  /// 최고 기록이 저장될 때마다 값이 바뀐다. 목록 화면이 이를 듣고 다시 읽는다.
  static final ValueNotifier<int> bestScoreChanged = ValueNotifier<int>(0);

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

  // ───────── 최고 기록 ─────────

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
}
