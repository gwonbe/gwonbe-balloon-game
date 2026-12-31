import 'dart:async';
import 'dart:math';
import 'package:pangteojyo/l10n/app_localizations.dart';
import 'package:pangteojyo/utils/app_const.dart';
import 'package:pangteojyo/utils/base_game_state.dart';
import 'package:pangteojyo/utils/game_status.dart';
import 'package:pangteojyo/utils/bgm_player.dart';
import 'package:pangteojyo/utils/game_storage.dart';
import 'package:pangteojyo/widgets/balloon_painter.dart';
import 'package:pangteojyo/screens/game01/game01_effect_painters.dart';
import 'package:pangteojyo/screens/game01/game01_life_heart.dart';
import 'package:pangteojyo/screens/game01/game01_recovery_balloon_painter.dart';
import 'package:pangteojyo/screens/game01/game01_sky.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

class Game01Screen extends StatefulWidget {
  const Game01Screen({super.key});

  @override
  State<Game01Screen> createState() => _Game01ScreenState();
}

// ───────── 상수 / 설정 ─────────

const double touchPadding = 20; // 풍선 및 폭탄 터치 판정 여유 공간
const int kMaxMiss = 3; // 게임에서 허용되는 최대 미스 횟수

// 시즌 디자인과 생성 확률을 한 곳에서 관리한다.
const RecoveryBalloonDesign _recoveryDesign = StarRecoveryBalloonDesign();
const double _recoverySpawnChance = 0.05;

// 풍선 크기 설정
const double kBalloonMinSize = 45; // 풍선의 최소 크기
const double kBalloonMaxSize = 75; // 풍선의 최대 크기
const double _kMinimumBalloonSizeMultiplier = 0.72; // 최고 난이도에서 풍선 크기 감소 비율

// 난이도 설정
const int _kMaxDifficultyStage = 10; // 최대 난이도 단계
const double _kMaximumSpeedMultiplier = 1.69; // 난이도에 따른 최대 풍선 속도 배율
const double _kSpeedScale = 1.875; // 풍선과 폭탄의 기본 이동 속도 배율
const double _kBalloonSpeedScale = 1.72; // 풍선의 기본 이동 속도 배율

// 풍선 생성 간격 설정
const double _kInitialBalloonSpawnInterval = 1.4; // 게임 시작 시 풍선 생성 간격(초)
const double _kFinalBalloonSpawnInterval = 0.5; // 최고 난이도에서 풍선 생성 간격(초)

// 폭탄 생성 간격 설정
const double _kInitialBombSpawnInterval = 6.0; // 게임 시작 시 폭탄 생성 간격(초)
const double _kFinalBombSpawnInterval = 3.8; // 최고 난이도에서 폭탄 생성 간격(초)

// 게임 상태
enum BalloonMovement { straight, zigzag }

sealed class Game01Item {
  int get id;
}

// ───────── 모델 ─────────

class Balloon extends Game01Item {
  @override
  final int id;
  double x;
  double y;
  final double size;
  final Color color;
  final double speed;
  final BalloonMovement movement;
  final double swayCenterX;
  final double swayRange;
  final double swaySpeed;
  double swayDirection;
  bool isPopping = false;

  Balloon({
    required this.id,
    required this.x,
    required this.y,
    required this.size,
    required this.color,
    required this.speed,
    required this.movement,
    required this.swayCenterX,
    required this.swayRange,
    required this.swaySpeed,
    required this.swayDirection,
  });
}

class Bomb extends Game01Item {
  @override
  final int id;
  double x;
  double y;
  final double size;
  final double speed;
  bool isExploding = false;

  Bomb({
    required this.id,
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
  });
}

class RecoveryBalloon extends Game01Item {
  @override
  final int id;
  final double x;
  double y;
  final double size;
  final double speed;
  final Color color;

  RecoveryBalloon({
    required this.id,
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.color,
  });
}

class _ConfettiBurst {
  final int id;
  final double centerX;
  final double centerY;
  final double balloonSize;
  final List<Color> colors;

  const _ConfettiBurst({
    required this.id,
    required this.centerX,
    required this.centerY,
    required this.balloonSize,
    required this.colors,
  });
}

/// 풍선 레이어만 다시 그리게 하기 위한 알림 객체
class _FrameNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

// ───────── State ─────────

class _Game01ScreenState extends BaseGameState<Game01Screen> with SingleTickerProviderStateMixin {
  // 다국어 및 랜덤   설정
  late AppLocalizations l10n; // 화면에 표시할 다국어 문자열 관리
  final Random _random = Random(); // 게임 객체의 무작위 생성에 사용

  // 게임 객체 관리
  final List<Balloon> _balloons = []; // 현재 화면에 존재하는 풍선 목록
  final List<_ConfettiBurst> _confettiBursts = []; // 풍선 터치 시 생성되는 폭죽 효과 목록
  final List<Bomb> _bombs = []; // 현재 화면에 존재하는 폭탄 목록
  final List<RecoveryBalloon> _recoveryBalloons = [];
  final _FrameNotifier _frameNotifier = _FrameNotifier(); // 게임 객체 레이어의 화면 갱신 알림
  int _nextId = 0; // 게임 객체마다 고유 ID를 부여하기 위한 번호

  // 게임 시간 및 프레임 관리
  late final Ticker _ticker; // 매 프레임마다 게임 로직을 실행하는 Ticker
  Duration _lastTick = Duration.zero; // 이전 프레임의 실행 시간 기록
  double _balloonSpawnElapsed = 0; // 풍선 생성 이후 누적된 시간
  double _bombSpawnElapsed = 0; // 폭탄 생성 이후 누적된 시간

  // 점수 및 생명 관리
  int _score = 0; // 현재 게임 점수
  // 난이도가 최대에 도달한 뒤에도 2단계마다 하늘을 순환한다.
  SkyPeriod get _skyPeriod {
    final int stageIndex = _score == 0 ? 0 : (_score - 1) ~/ 10;
    return SkyPeriod.values[(stageIndex ~/ 2) % SkyPeriod.values.length];
  }
  int _lives = kMaxMiss; // 현재 남아 있는 생명 수
  int? _restoredHeartIndex;
  int _heartEffectRevision = 0;

  // 난이도 관리
  int get _difficultyStage => switch (_score) {
    <= 10 => 1,
    <= 20 => 2,
    <= 30 => 3,
    <= 40 => 4,
    <= 50 => 5,
    <= 60 => 6,
    <= 70 => 7,
    <= 80 => 8,
    <= 90 => 9,
    _ => _kMaxDifficultyStage,
  };
  double get _difficultySpeedMultiplier {
    if (_difficultyStage <= 2) return 1 + (_difficultyStage - 1) * 0.13; // 1~2 단계
    return min(_kMaximumSpeedMultiplier, 1.13 + (_difficultyStage - 2) * 0.07); // 나머지 단계
  }
  double get _bombSpeedMultiplier => min(2.35, 1 + (_difficultyStage - 1) * 0.15).toDouble();
  double get _difficultyProgress => (_difficultyStage - 1) / (_kMaxDifficultyStage - 1); // 전체 난이도 중 현재 진행 비율

  // 풍선 생성 시 단계별 확률로 더블 풍선을 결정한다.
  double get _doubleBalloonChance {
    return switch (_difficultyStage) {
      1 => 0.00,
      2 => 0.02,
      3 => 0.04,
      4 => 0.06,
      5 => 0.08,
      6 => 0.10,
      7 => 0.12,
      8 => 0.14,
      9 => 0.16,
      _ => 0.18,
    };
  }

  // 화면 및 터치 설정
  double get _currentTouchPadding => touchPadding; // 현재 적용할 터치 판정 여유 공간
  Size _screenSize = Size.zero; // 게임 화면의 너비와 높이

  // 게임 상태 관리
  GameStatus _status = GameStatus.ready; // 현재 게임 상태 (대기, 진행, 종료)

  // 풍선 효과 설정
  bool _balloonEffectEnabled = true; // 풍선 터치 효과 활성화 여부
  int _balloonEffectType = AppConst.balloonEffectTypeConfetti; // 풍선 터치 시 적용할 효과 종류
  int _confettiMode = AppConst.confettiModeBasic; // 폭죽 효과의 색상 모드
  List<Color> _confettiColors = const []; // 사용자가 선택한 폭죽 색상 목록
  late final Future<void> _balloonEffectSettingsLoaded; // 저장된 풍선 효과 설정을 불러오는 작업

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _balloonEffectSettingsLoaded = _loadBalloonEffectSettings();
  }

  Future<void> _loadBalloonEffectSettings() async {
    final settings = await Future.wait([
      GameStorage.getBalloonEffect(),
      GameStorage.getInt(
        GameStorage.balloonEffectType,
        defaultValue: AppConst.balloonEffectTypeConfetti,
      ),
      GameStorage.getConfettiMode(),
      GameStorage.getConfettiColors(),
    ]);
    if (!mounted) return;
    _balloonEffectEnabled = settings[0] as bool;
    _balloonEffectType = settings[1] as int;
    _confettiMode = settings[2] as int;
    _confettiColors = (settings[3] as List<int>)
        .where((value) => value != 0)
        .map((value) => Color(value))
        .toList();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frameNotifier.dispose();
    super.dispose();
  }

  // ───────── BaseGameState 구현부 ─────────

  @override
  bool get isPlaying => _status == GameStatus.playing;

  @override
  String get bestScoreKey => GameStorage.bestScoreGame01;

  @override
  int get currentScore => _score;

  @override
  void cancelAllTimers() {
    if (_ticker.isActive) _ticker.stop();
  }

  /// 현재 게임 상태를 유지하고 Ticker만 재시작한다.
  @override
  void startTimers() {
    _lastTick = Duration.zero; // Ticker는 시작할 때마다 elapsed가 0부터 시작
    if (!_ticker.isActive) _ticker.start();
  }

  @override
  BgmPlayer createBgmPlayer() => BgmPlayer(
    repeatDelay: const Duration(seconds: 3),
    startPosition: const Duration(seconds: 16),
    replayPosition: const Duration(seconds: 16),
  );

  // ───────── 게임 로직 ─────────

  Future<void> _startGame() async {
    await _balloonEffectSettingsLoaded;
    if (!mounted) return;
    cancelAllTimers();

    setState(() {
      _lives = kMaxMiss;
      _score = 0;
      _balloonSpawnElapsed = 0;
      _bombSpawnElapsed = 0;
      _status = GameStatus.playing;
      _balloons.clear();
      _confettiBursts.clear();
      _bombs.clear();
      _recoveryBalloons.clear();
      _restoredHeartIndex = null;
    });

    // 정지된 상태에서 시작하면 처음부터 재생된다.
    startBgm();
    startTimers();
  }

  /// 매 프레임 호출: 풍선 이동 -> 미스 판정 -> 스폰 -> 남은 시간 갱신
  void _onTick(Duration elapsed) {
    if (_status != GameStatus.playing) return;

    // 프레임 간격(초). 앱이 잠깐 멈췄다 돌아왔을 때 풍선이 튀지 않도록 상한을 둔다.
    final double dt = ((elapsed - _lastTick).inMicroseconds / 1e6)
        .clamp(0.0, 0.05)
        .toDouble();
    _lastTick = elapsed;
    _balloonSpawnElapsed += dt;
    _bombSpawnElapsed += dt;

    // 풍선 속도는 기존 계산을 유지하고 폭탄도 같은 단계 속도 범위로 이동한다.
    for (final b in _balloons) {
      _moveBalloon(b, dt);
    }
    for (final bomb in _bombs) {
      if (!bomb.isExploding) {
        bomb.y -= bomb.speed * _kSpeedScale * _bombSpeedMultiplier * dt;
      }
    }
    for (final balloon in _recoveryBalloons) {
      balloon.y -= balloon.speed * _kBalloonSpeedScale * _difficultySpeedMultiplier * dt;
    }
    // 회복 풍선을 놓쳐도 생명은 줄지 않는다.
    _recoveryBalloons.removeWhere((b) => b.y + b.size * 1.3 < 0);

    // 놓친 풍선은 생명을 줄이고, 화면 위로 지나간 폭탄은 사라진다.
    final int before = _balloons.length;
    _balloons.removeWhere((b) => !b.isPopping && b.y + b.size < 0);
    final int missed = before - _balloons.length;
    _bombs.removeWhere((bomb) => !bomb.isExploding && bomb.y + bomb.size < 0);

    // 일정 간격으로 풍선을 생성하고, 난이도 단계에 따라 간격을 완만하게 줄인다.
    final double difficultyProgress = _difficultyProgress;
    final double balloonInterval = _kInitialBalloonSpawnInterval - (_kInitialBalloonSpawnInterval - _kFinalBalloonSpawnInterval) * difficultyProgress;
    while (_balloonSpawnElapsed >= balloonInterval) {
      _balloonSpawnElapsed -= balloonInterval;
      final int count = _random.nextDouble() < _doubleBalloonChance ? 2 : 1;
      Color? previousColor;
      for (var i = 0; i < count; i++) {
        previousColor = _spawnBalloon(excludingColor: previousColor);
      }
    }

    final double bombInterval = _kInitialBombSpawnInterval - (_kInitialBombSpawnInterval - _kFinalBombSpawnInterval) * difficultyProgress;
    while (_bombSpawnElapsed >= bombInterval) {
      _bombSpawnElapsed -= bombInterval;
      _spawnBomb();
    }

    // 풍선 레이어만 다시 그린다 (화면 전체 setState 아님)
    _frameNotifier.notify();

    // 미스가 바뀐 경우에만 화면 전체 갱신
    if (missed > 0) {
      _loseLives(missed);
      if (_lives <= 0) {
        _failLevel();
        return;
      }
    }
  }

  // ───────── 객체 이동 ─────────

  void _moveBalloon(Balloon balloon, double dt) {
    balloon.y -= balloon.speed * _kBalloonSpeedScale * _difficultySpeedMultiplier * dt;
    switch (balloon.movement) {
      case BalloonMovement.straight:
        break;
      case BalloonMovement.zigzag:
        _moveBalloonZigzag(balloon, dt);
        break;
    }
  }

  void _moveBalloonZigzag(Balloon balloon, double dt) {
    final double maxLeft = max(0, _screenSize.width - balloon.size);
    final double leftBoundary = max(0, balloon.swayCenterX - balloon.swayRange);
    final double rightBoundary = min(maxLeft, balloon.swayCenterX + balloon.swayRange,);
    final double boundary = balloon.swayDirection > 0 ? rightBoundary : leftBoundary;
    final double nextX = balloon.x + balloon.swaySpeed * dt * balloon.swayDirection;
    if ((balloon.swayDirection > 0 && nextX >= boundary) || (balloon.swayDirection < 0 && nextX <= boundary)) {
      balloon.x = boundary;
      balloon.swayDirection *= -1;
    } else {
      balloon.x = nextX;
    }
  }

  /// 생명을 모두 잃으면 타이머와 음악을 멈추고 기록을 저장한다.
  void _failLevel() {
    cancelAllTimers();
    stopBgm();
    setState(() => _status = GameStatus.gameOver);
    unawaited(registerGameCompletion());
    unawaited(saveBestScore());
  }

  /// 풍선 생성 (프레임 루프 안에서 호출되므로 setState를 쓰지 않는다)
  Color? _spawnBalloon({Color? excludingColor}) {
    if (_screenSize == Size.zero) return null;
    final availableColors = AppConst.balloonColors
        .where((color) => color != excludingColor)
        .toList();
    final color = availableColors[_random.nextInt(availableColors.length)];
    if (_lives > 0 && _lives < kMaxMiss && _recoveryBalloons.isEmpty && _random.nextDouble() < _recoverySpawnChance) {
      const double size = 76;
      _recoveryBalloons.add(
        RecoveryBalloon(
          id: _nextId++,
          x: _random.nextDouble() * max(0, _screenSize.width - size),
          y: _screenSize.height,
          size: size,
          speed: 145,
          color: color,
        ),
      );
      return color;
    }
    final double sizeMultiplier = 1 - (1 - _kMinimumBalloonSizeMultiplier) * _difficultyProgress;
    final double size = kBalloonMinSize + _random.nextDouble() * (kBalloonMaxSize - kBalloonMinSize);
    final double scaledSize = size * sizeMultiplier;
    final double speed = 130 + _random.nextDouble() * 60;
    final BalloonMovement movement = _random.nextBool() ? BalloonMovement.zigzag : BalloonMovement.straight;
    // 생성 위치를 중심으로 좌우 각각 풍선 크기 1배 이내에서 왕복한다.
    final double swayRange = movement == BalloonMovement.zigzag ? scaledSize : 0;
    final double maxLeft = max(0, _screenSize.width - scaledSize);
    final double startX = _random.nextDouble() * maxLeft;
    _balloons.add(
      Balloon(
        id: _nextId++,
        x: startX,
        y: _screenSize.height,
        size: scaledSize,
        color: color,
        speed: speed,
        movement: movement,
        swayCenterX: startX,
        swayRange: swayRange,
        swaySpeed: 45 + _random.nextDouble() * 75,
        swayDirection: _random.nextBool() ? 1 : -1,
      ),
    );
    return color;
  }

  void _spawnBomb() {
    if (_screenSize == Size.zero) return;
    final double speed = 130 + _random.nextDouble() * 60;
    _bombs.add(
      Bomb(
        id: _nextId++,
        x: _random.nextDouble(),
        y: _screenSize.height,
        size: 48,
        speed: speed,
      ),
    );
  }

  void _popBalloon(Balloon balloon) {
    if (_status != GameStatus.playing || isPaused || balloon.isPopping) return;
    balloon.isPopping = true;
    if (_balloonEffectEnabled &&
        _balloonEffectType == AppConst.balloonEffectTypeConfetti) {
      _confettiBursts.add(
        _ConfettiBurst(
          id: balloon.id,
          centerX: balloon.x + balloon.size / 2,
          centerY: balloon.y + balloon.size * 0.46,
          balloonSize: balloon.size,
          colors: switch (_confettiMode) {
            AppConst.confettiModeBasic => [balloon.color],
            AppConst.confettiModeRainbow => AppConst.balloonColors,
            AppConst.confettiModeSelect => _confettiColors.isEmpty ? [AppConst.mainColor] : _confettiColors,
            _ => [balloon.color],
          },
        ),
      );
    }
    setState(() => _score++);
    playBalloonPopSfx();
    _frameNotifier.notify();
  }

  void _removePoppedBalloon(Balloon balloon) {
    if (!mounted || !balloon.isPopping) return;
    _balloons.removeWhere((b) => b.id == balloon.id);
    _frameNotifier.notify();
  }

  void _tapBomb(Bomb bomb) {
    if (_status != GameStatus.playing || isPaused || bomb.isExploding) return;
    bomb.isExploding = true;
    playBombTapSfx();
    _frameNotifier.notify();
    _loseLives(1);
    if (_lives <= 0) _failLevel();
  }

  void _loseLives(int count) {
    vibrateForMistake(count: count);
    setState(() {
      _lives = (_lives - count).clamp(0, kMaxMiss).toInt();
      _restoredHeartIndex = null;
    });
  }

  void _tapRecoveryBalloon(RecoveryBalloon balloon) {
    if (_status != GameStatus.playing || isPaused || !_recoveryBalloons.contains(balloon)) {
      return;
    }
    setState(() {
      _recoveryBalloons.remove(balloon);
      if (_lives > 0 && _lives < kMaxMiss) {
        _lives++;
        _restoredHeartIndex = kMaxMiss - _lives;
        _heartEffectRevision++;
      }
    });
    playBalloonPopSfx();
    _frameNotifier.notify();
  }

  void _removeExplodedBomb(Bomb bomb) {
    if (!mounted || !bomb.isExploding) return;
    _bombs.removeWhere((b) => b.id == bomb.id);
    _frameNotifier.notify();
  }

  // ───────── UI ─────────

  @override
  Widget build(BuildContext context) {
    l10n = AppLocalizations.of(context)!;

    return withSystemBackPause(
      Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            _screenSize = Size(constraints.maxWidth, constraints.maxHeight);
            return Game01Sky(
              period: _skyPeriod,
              child: Stack(
                children: [
                  // 풍선 레이어: _frameNotifier가 알릴 때만 이 부분만 다시 빌드된다.
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _frameNotifier,
                      builder: (context, _) {
                        return Stack(
                          children: [
                            for (final b in _balloons) _buildGameItem(b),
                            for (final b in _recoveryBalloons)_buildGameItem(b),
                            for (final burst in _confettiBursts)_buildConfettiBurst(burst),
                            for (final bomb in _bombs) _buildGameItem(bomb),
                          ],
                        );
                      },
                    ),
                  ),
                  _buildTopBar(),
                  if (_status == GameStatus.ready)
                    StartOverlay(
                      message: l10n.game01ScreenStartMessage(kMaxMiss),
                      buttonLabel: l10n.game01ScreenStartButton,
                      onStart: _startGame,
                    ),
                  if (_status == GameStatus.gameOver) _buildGameOverOverlay(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ───────── 객체별 화면 표시 ─────────

  Widget _buildGameItem(Game01Item item) {
    return switch (item) {
      Balloon balloon => _buildBalloon(balloon),
      Bomb bomb => _buildBomb(bomb),
      RecoveryBalloon balloon => _buildRecoveryBalloon(balloon),
    };
  }

  Widget _buildRecoveryBalloon(RecoveryBalloon balloon) {
    final left = balloon.x.clamp(0.0, max(0, _screenSize.width - balloon.size));
    return Positioned(
      key: ValueKey('recovery-${balloon.id}'),
      left: left - touchPadding,
      top: balloon.y - touchPadding,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _tapRecoveryBalloon(balloon),
        child: Padding(
          padding: const EdgeInsets.all(touchPadding),
          child: SizedBox(
            width: balloon.size,
            height: balloon.size * 1.3,
            child: CustomPaint(
              painter: RecoveryBalloonPainter(
                design: _recoveryDesign,
                color: balloon.color,
                phase: _lastTick.inMicroseconds / 1e6,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBalloon(Balloon b) {
    final double left = b.x
        .clamp(0.0, max(0, _screenSize.width - b.size))
        .toDouble();

    return Positioned(
      key: ValueKey(b.id),
      left: left - _currentTouchPadding,
      top: b.y - _currentTouchPadding,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _popBalloon(b),
        child: Padding(
          padding: EdgeInsets.all(_currentTouchPadding),
          child: AnimatedScale(
            scale: b.isPopping ? 1.45 : 1,
            duration: const Duration(milliseconds: 180),
            child: AnimatedOpacity(
              opacity: b.isPopping ? 0 : 1,
              duration: const Duration(milliseconds: 180),
              onEnd: () => _removePoppedBalloon(b),
              child: RepaintBoundary(
                child: SizedBox(
                  width: b.size,
                  height: b.size * 1.3,
                  child: CustomPaint(painter: BalloonPainter(color: b.color)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConfettiBurst(_ConfettiBurst burst) {
    final double width = burst.balloonSize * 2.5;
    final double height = burst.balloonSize * 1.65;
    return Positioned(
      key: ValueKey('confetti-${burst.id}'),
      left: burst.centerX - width / 2,
      top: burst.centerY - height * 0.68,
      width: width,
      height: height,
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          key: ValueKey('confetti-animation-${burst.id}'),
          tween: Tween<double>(begin: 0, end: 1),
          duration: const Duration(milliseconds: 520),
          onEnd: () {
            _confettiBursts.removeWhere((item) => item.id == burst.id);
            _frameNotifier.notify();
          },
          builder: (context, progress, _) => CustomPaint(painter: ConfettiPainter(progress, burst.colors)),
        ),
      ),
    );
  }

  Widget _buildBomb(Bomb bomb) {
    final double maxLeft = (_screenSize.width - bomb.size)
        .clamp(0, double.infinity)
        .toDouble();
    final double effectSize = bomb.size * 2.5;
    return Positioned(
      key: ValueKey('bomb-${bomb.id}'),
      left: bomb.x * maxLeft - (effectSize - bomb.size) / 2,
      top: bomb.y - (effectSize - bomb.size) / 2,
      width: effectSize,
      height: effectSize,
      child: Center(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _tapBomb(bomb),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: bomb.isExploding ? 1 : 0),
            duration: const Duration(milliseconds: 420),
            onEnd: () => _removeExplodedBomb(bomb),
            builder: (context, progress, _) {
              return SizedBox(
                width: bomb.size + touchPadding * 2,
                height: bomb.size + touchPadding * 2,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    if (bomb.isExploding)
                      Positioned(
                        left: -(effectSize - (bomb.size + touchPadding * 2)) / 2,
                        top: -(effectSize - (bomb.size + touchPadding * 2)) / 2,
                        width: effectSize,
                        height: effectSize,
                        child: CustomPaint(
                          painter: ExplosionPainter(progress: progress),
                        ),
                      ),
                    Transform.scale(
                      scale: 1 + progress * 0.8,
                      child: Opacity(
                        opacity: 1 - progress,
                        child: SizedBox(
                          width: bomb.size,
                          height: bomb.size,
                          child: const CustomPaint(painter: BombPainter()),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return GameTopBar(
      pauseButton: buildPauseButton(),
      center: GameTopBarCenter(value: '$_score'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < kMaxMiss; i++)
            Padding(
              padding: EdgeInsets.only(right: i == kMaxMiss - 1 ? 0 : 3),
              child: LifeHeart(
                visible: i >= kMaxMiss - _lives,
                effectRevision: i == _restoredHeartIndex ? _heartEffectRevision : null,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGameOverOverlay() {
    return buildDialogCard(
      title: l10n.game01ScreenGameOverTitle,
      message: l10n.game01ScreenGameOverMessage(kMaxMiss, _score),
      primaryLabel: l10n.baseGameStateNewGameButton,
      onPrimaryAction: _startGame,
      secondaryLabel: l10n.baseGameStateListButton,
      onSecondaryAction: () => Navigator.of(context).maybePop(),
      showQuitButton: false,
    );
  }
}
