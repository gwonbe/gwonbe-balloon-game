import 'dart:async';
import 'dart:math';
import 'package:pangteojyo/l10n/app_localizations.dart';
import 'package:pangteojyo/utils/app_const.dart';
import 'package:pangteojyo/utils/base_game_state.dart';
import 'package:pangteojyo/utils/bgm_player.dart';
import 'package:pangteojyo/utils/game_storage.dart';
import 'package:pangteojyo/widgets/balloon_painter.dart';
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

// 풍선 크기 설정
const double kBalloonMinSize = 45; // 풍선의 최소 크기
const double kBalloonMaxSize = 75; // 풍선의 최대 크기
const double _kMinimumBalloonSizeMultiplier = 0.72; // 최고 난이도에서 풍선 크기 감소 비율

// 난이도 설정
const int _kMaxDifficultyStage = 10; // 최대 난이도 단계
const double _kMaximumSpeedMultiplier = 2.17; // 난이도에 따른 최대 이동 속도 배율
const double _kSpeedScale = 1.875; // 풍선과 폭탄의 기본 이동 속도 배율
const double _kBalloonSpeedScale = 1.72; // 풍선의 기본 이동 속도 배율

// 풍선 생성 간격 설정
const double _kInitialBalloonSpawnInterval = 1.4; // 게임 시작 시 풍선 생성 간격(초)
const double _kFinalBalloonSpawnInterval = 0.5; // 최고 난이도에서 풍선 생성 간격(초)

// 폭탄 생성 간격 설정
const double _kInitialBombSpawnInterval = 6.0; // 게임 시작 시 폭탄 생성 간격(초)
const double _kFinalBombSpawnInterval = 3.8; // 최고 난이도에서 폭탄 생성 간격(초)

// 게임 상태
enum _GameStatus { ready, playing, gameOver }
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

// ───────── 폭탄 그리기 ─────────

class _BombPainter extends CustomPainter {
  const _BombPainter();

  @override
  void paint(Canvas canvas, Size size) {

    // 폭탄 몸체의 중심 좌표와 반지름 설정
    final Offset center = Offset(size.width * 0.48, size.height * 0.59);
    final double radius = size.width * 0.32;

    // 폭탄 그림자 : 폭탄 아래쪽에 반투명한 원을 그려 입체감 표현
    canvas.drawCircle(
      center + const Offset(1.5, 2.5),
      radius,
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );

    // 폭탄 몸체 : 어두운 회색에서 검은색으로 이어지는 그라데이션 적용
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4A4A4A), Color(0xFF171717)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    // 폭탄 왼쪽 위에 타원형 반사광을 그려 광택 표현
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(-radius * 0.32, -radius * 0.35),
        width: radius * 0.48,
        height: radius * 0.28,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );

    // 폭탄 심지 : 폭탄 몸체에서 시작해 오른쪽 위로 이어지는 심지 경로 생성
    final Path fuse = Path()
      ..moveTo(center.dx + radius * 0.55, center.dy - radius * 0.62)
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height * 0.24,
        size.width * 0.72,
        size.height * 0.12,
      );

    // 생성한 경로에 갈색 선을 적용해 심지 그리기
    canvas.drawPath(
      fuse,
      Paint()
        ..color = const Color(0xFF795548)
        ..style = PaintingStyle.stroke // PaintingStyle.stroke: 내부를 채우지 않고 테두리 선만 그림
        ..strokeWidth = size.width * 0.09
        ..strokeCap = StrokeCap.round, // StrokeCap.round: 선의 끝부분을 둥글게 처리
    );

    // 불꽃의 중심 좌표 설정
    final Offset spark = Offset(size.width * 0.74, size.height * 0.12);

    // 불꽃을 그릴 때 사용할 노란색 페인트 설정
    final Paint sparkPaint = Paint()
      ..color = const Color(0xFFFFB300)
      ..strokeWidth = size.width * 0.055
      ..strokeCap = StrokeCap.round;

    // 불꽃 중심을 기준으로 4개의 방향 좌표를 순회
    for (final Offset ray in const [
      Offset(-0.10, -0.04),
      Offset(0.08, -0.09),
      Offset(0.13, 0.05),
      Offset(-0.02, 0.11),
    ]) {

      // 각 방향 좌표를 이용해 불꽃 중심에서 바깥쪽으로 선을 그린다. 선의 시작점과 끝점을 계산해 불꽃이 퍼지는 모양을 표현한다.
      canvas.drawLine(
        spark + Offset(ray.dx * size.width * 0.55, ray.dy * size.height * 0.55),
        spark + Offset(ray.dx * size.width, ray.dy * size.height),
        sparkPaint,
      );
    }
  }

  @override
  // 폭탄은 고정된 그림이므로 다시 그릴 필요가 없음을 반환
  bool shouldRepaint(covariant _BombPainter oldDelegate) => false;
}

class _ExplosionPainter extends CustomPainter {
  final double progress;

  const _ExplosionPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double fade = (1 - progress).clamp(0.0, 1.0);
    final double radius = size.width * (0.19 + progress * 0.48);

    canvas.drawCircle(
      center,
      radius * 0.78,
      Paint()
        ..color = const Color(0xFFFF5722).withValues(alpha: fade * 0.52)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    // 불이 폭발 주위로 퍼지며 폭탄과 함께 사라진다.
    for (int i = 0; i < 14; i++) {
      final double angle = (i * 2 * pi / 14) + progress * 0.22;
      final double innerRadius = radius * (0.4 + (i.isEven ? 0.12 : 0));
      final double outerRadius = radius * (1.0 + (i % 3) * 0.14);
      final double halfWidth = radius * (i.isEven ? 0.18 : 0.14);
      final Offset direction = Offset(cos(angle), sin(angle));
      final Offset tangent = Offset(-direction.dy, direction.dx);
      final Offset base = center + direction * innerRadius;
      final Offset tip = center + direction * outerRadius;
      final double curveRadius = (innerRadius + outerRadius) * 0.42;
      final Path flame = Path()
        ..moveTo(
          base.dx - tangent.dx * halfWidth,
          base.dy - tangent.dy * halfWidth,
        )
        ..quadraticBezierTo(
          center.dx + direction.dx * curveRadius - tangent.dx * halfWidth * 0.45,
          center.dy + direction.dy * curveRadius - tangent.dy * halfWidth * 0.45,
          tip.dx,
          tip.dy,
        )
        ..quadraticBezierTo(
          center.dx + direction.dx * curveRadius + tangent.dx * halfWidth * 0.45,
          center.dy + direction.dy * curveRadius + tangent.dy * halfWidth * 0.45,
          base.dx + tangent.dx * halfWidth,
          base.dy + tangent.dy * halfWidth,
        )
        ..close();
      canvas.drawPath(
        flame,
        Paint()
          ..color = (i.isEven ? const Color(0xFFFF5722) : const Color(0xFFFF9800)).withValues(alpha: fade),
      );
    }

    canvas.drawCircle(
      center,
      radius * 0.72,
      Paint()
        ..color = const Color(0xFFFFC107).withValues(alpha: fade * 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5 * fade,
    );
    canvas.drawCircle(
      center,
      radius * 0.34,
      Paint()
        ..color = const Color(0xFFFFF176).withValues(alpha: fade * 0.95)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
  }

  @override
  bool shouldRepaint(covariant _ExplosionPainter oldDelegate) =>
      oldDelegate.progress != progress;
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

class _ConfettiPainter extends CustomPainter {
  final double progress;
  final List<Color> colors;

  const _ConfettiPainter(this.progress, this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final double travel = Curves.easeOutCubic.transform(progress);
    final double fade = (1 - progress).clamp(0.0, 1.0);
    final Offset origin = Offset(size.width / 2, size.height * 0.56);
    final Paint paint = Paint();

    for (int i = 0; i < 32; i++) {
      final int spreadTier = i % 4;
      final int colorIndex = colors.length <= 4 ? min(colors.length - 1, 3 - spreadTier) : i % colors.length;
      paint.color = colors[colorIndex].withValues(alpha: fade);
      final double angle = -pi / 2 + (2 * pi * i / 32);
      final double distance = size.shortestSide * (0.28 + spreadTier * 0.045);
      final double x = cos(angle) * distance * travel;
      final double y = sin(angle) * distance * travel + size.height * 0.035 * progress * progress;
      final Offset center = origin + Offset(x, y);
      final double particleSize = 7 + spreadTier * 2.2;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate((i.isEven ? 1 : -1) * progress * (2 + i % 3));
      if (i % 3 == 0) {
        canvas.drawCircle(Offset.zero, particleSize * 0.55, paint);
      } else {
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: particleSize, height: particleSize * 0.62),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => oldDelegate.progress != progress;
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
  final _FrameNotifier _frameNotifier = _FrameNotifier(); // 게임 객체 레이어의 화면 갱신 알림
  int _nextId = 0; // 게임 객체마다 고유 ID를 부여하기 위한 번호

  // 게임 시간 및 프레임 관리
  late final Ticker _ticker; // 매 프레임마다 게임 로직을 실행하는 Ticker
  Duration _lastTick = Duration.zero; // 이전 프레임의 실행 시간 기록
  double _balloonSpawnElapsed = 0; // 풍선 생성 이후 누적된 시간
  double _bombSpawnElapsed = 0; // 폭탄 생성 이후 누적된 시간

  // 점수 및 생명 관리
  int _score = 0; // 현재 게임 점수
  int _lives = kMaxMiss; // 현재 남아 있는 생명 수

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
  double get _difficultySpeedMultiplier => min(_kMaximumSpeedMultiplier, 1 + (_difficultyStage - 1) * 0.13).toDouble(); // 난이도에 따른 이동 속도 배율
  double get _bombSpeedMultiplier => min(2.35, 1 + (_difficultyStage - 1) * 0.15).toDouble();
  double get _difficultyProgress => (_difficultyStage - 1) / (_kMaxDifficultyStage - 1); // 전체 난이도 중 현재 진행 비율

  // 풍선 생성 시 단계별 확률로 더블 풍선을 결정한다.
  double get _doubleBalloonChance {
    return switch (_difficultyStage) {
      1 => 0.00,
      2 => 0.03,
      3 => 0.06,
      4 => 0.09,
      5 => 0.12,
      6 => 0.16,
      7 => 0.19,
      8 => 0.22,
      9 => 0.25,
      _ => 0.28,
    };
  }

  // 화면 및 터치 설정
  double get _currentTouchPadding => touchPadding; // 현재 적용할 터치 판정 여유 공간
  Size _screenSize = Size.zero; // 게임 화면의 너비와 높이

  // 게임 상태 관리
  _GameStatus _status = _GameStatus.ready; // 현재 게임 상태 (대기, 진행, 종료)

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
      GameStorage.getInt(GameStorage.balloonEffectType, defaultValue: AppConst.balloonEffectTypeConfetti),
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
  bool get isPlaying => _status == _GameStatus.playing;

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
      _status = _GameStatus.playing;
      _balloons.clear();
      _confettiBursts.clear();
      _bombs.clear();
    });

    // 정지된 상태에서 시작하면 처음부터 재생된다.
    startBgm();
    startTimers();
  }

  /// 매 프레임 호출: 풍선 이동 -> 미스 판정 -> 스폰 -> 남은 시간 갱신
  void _onTick(Duration elapsed) {
    if (_status != _GameStatus.playing) return;

    // 프레임 간격(초). 앱이 잠깐 멈췄다 돌아왔을 때 풍선이 튀지 않도록 상한을 둔다.
    final double dt = ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.0, 0.05).toDouble();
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
      for (var i = 0; i < count; i++) {
        _spawnBalloon();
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
    final double rightBoundary = min(maxLeft, balloon.swayCenterX + balloon.swayRange);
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
    setState(() => _status = _GameStatus.gameOver);
    unawaited(registerGameCompletion());
    unawaited(saveBestScore());
  }

  /// 풍선 생성 (프레임 루프 안에서 호출되므로 setState를 쓰지 않는다)
  void _spawnBalloon() {
    if (_screenSize == Size.zero) return;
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
        color: AppConst.balloonColors[_random.nextInt(AppConst.balloonColors.length)],
        speed: speed,
        movement: movement,
        swayCenterX: startX,
        swayRange: swayRange,
        swaySpeed: 45 + _random.nextDouble() * 75,
        swayDirection: _random.nextBool() ? 1 : -1,
      ),
    );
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
    if (_status != _GameStatus.playing || isPaused || balloon.isPopping) return;
    balloon.isPopping = true;
    if (_balloonEffectEnabled && _balloonEffectType == AppConst.balloonEffectTypeConfetti) {
      _confettiBursts.add(_ConfettiBurst(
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
      ));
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
    if (_status != _GameStatus.playing || isPaused || bomb.isExploding) return;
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
    });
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
            return GameBackground(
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
                            for (final burst in _confettiBursts) _buildConfettiBurst(burst),
                            for (final bomb in _bombs) _buildGameItem(bomb),
                          ],
                        );
                      },
                    ),
                  ),
                  _buildTopBar(),
                  if (_status == _GameStatus.ready)
                    StartOverlay(
                      message: l10n.game01ScreenStartMessage(kMaxMiss),
                      buttonLabel: l10n.game01ScreenStartButton,
                      onStart: _startGame,
                    ),
                  if (_status == _GameStatus.gameOver) _buildGameOverOverlay(),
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
    };
  }

  Widget _buildBalloon(Balloon b) {
    final double left = b.x.clamp(0.0, max(0, _screenSize.width - b.size)).toDouble();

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
          builder: (context, progress, _) => CustomPaint(painter: _ConfettiPainter(progress, burst.colors)),
        ),
      ),
    );
  }

  Widget _buildBomb(Bomb bomb) {
    final double maxLeft = (_screenSize.width - bomb.size).clamp(0, double.infinity).toDouble();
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
                        child: CustomPaint(painter: _ExplosionPainter(progress: progress)),
                      ),
                    Transform.scale(
                      scale: 1 + progress * 0.8,
                      child: Opacity(
                        opacity: 1 - progress,
                        child: SizedBox(width: bomb.size, height: bomb.size, child: const CustomPaint(painter: _BombPainter())),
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
              child: Icon(
                Icons.favorite_rounded,
                size: 32,
                color: i >= kMaxMiss - _lives ? AppConst.infoChipIcon : Colors.transparent,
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
