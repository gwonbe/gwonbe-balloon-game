import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:pangteojyo/l10n/app_localizations.dart';
import 'package:pangteojyo/service/admob_service.dart';
import 'package:pangteojyo/utils/app_bgm.dart';
import 'package:pangteojyo/utils/app_const.dart';
import 'package:pangteojyo/utils/bgm_player.dart';
import 'package:pangteojyo/utils/game_storage.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:pangteojyo/utils/vibration_feedback.dart';
import 'package:pangteojyo/widgets/balloon_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

// ════════════════════════════════════════════════════════════════
// 게임 화면 공통 State
// ════════════════════════════════════════════════════════════════

/// 게임 화면 공통 부모 State.
/// - BGM 재생/정지/일시정지/재개/해제
/// - 일시정지 버튼(확인창) 및 공용 다이얼로그 UI
abstract class BaseGameState<T extends StatefulWidget> extends State<T> with WidgetsBindingObserver {
  late final BgmPlayer _bgm = createBgmPlayer();
  final AudioPlayer _popSfxPlayer = AudioPlayer();
  final AudioPlayer _bombSfxPlayer = AudioPlayer();
  late final Future<void> _popSfxReady = _popSfxPlayer.setAudioContext(
    AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
  );
  late final Future<void> _bombSfxReady = _bombSfxPlayer.setAudioContext(
    AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
  );
  int _sfxRequestId = 0;
  bool _popSfxDisposed = false;
  bool _isPaused = false;
  bool _isDialogOpen = false;
  bool _isFinishingGame = false;
  bool _adShownForResult = false;
  Future<void> _completionRegistration = Future<void>.value();
  bool _appWasBackgrounded = false;

  /// 광고 횟수 기준
  static const int kAdThreshold = 5;

  /// dispose 이후에도 안전하게 광고창을 띄우기 위해 Navigator를 미리 잡아둔다.
  NavigatorState? _navigator;

  /// 일시정지 중인지 여부 (일시정지 확인창이 떠 있는 동안 true)
  bool get isPaused => _isPaused;

  // ───────── 자식 클래스가 구현해야 하는 부분 ─────────

  /// 최고 기록 저장용 SharedPreferences 키
  String get bestScoreKey;

  /// Override when a game needs a different background music repeat point.
  BgmPlayer createBgmPlayer() => BgmPlayer(
    startPosition: const Duration(seconds: 16),
    replayPosition: const Duration(seconds: 16),
  );

  /// 이 게임에서 전달할 현재 기록
  int get currentScore;

  /// 지금 게임이 진행 중인가? (일시정지 가능한 상태인가)
  bool get isPlaying;

  /// 이 게임에서 쓰는 모든 타이머를 취소한다.
  void cancelAllTimers();

  /// 현재 상태(점수, 남은 시간 등)는 그대로 두고 타이머만 (다시) 시작한다.
  void startTimers();

  /// 일시정지 직전에 추가로 처리할 것이 있으면 override (setState 안에서 호출됨)
  void onPause() {}

  /// 재개 직전에 추가로 처리할 것이 있으면 override (setState 안에서 호출됨)
  void onResume() {}

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _navigator = Navigator.of(context);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final bool showPauseDialog = _appWasBackgrounded && isPlaying && _isPaused;
      _appWasBackgrounded = false;
      if (showPauseDialog) unawaited(this.showPauseDialog());
      return;
    }

    if (state != AppLifecycleState.inactive && state != AppLifecycleState.hidden && state != AppLifecycleState.paused) {
      return;
    }

    if (_appWasBackgrounded) return;
    _appWasBackgrounded = true;
    if (!isPlaying || _isPaused) return;

    cancelAllTimers();
    _bgm.pause();
    if (mounted) {
      setState(() {
        onPause();
        _isPaused = true;
      });
    }
  }

  // ───────── 게임 시작 횟수 / 광고 ─────────

  /// 게임이 정상적으로 끝났을 때만 광고 횟수를 올린다.
  Future<void> registerGameCompletion() {
    _adShownForResult = false;
    return _completionRegistration = _registerGameCompletion();
  }

  Future<void> _registerGameCompletion() async {
    try {
      await GameStorage.incrementAdCount();
    } catch (_) {
      // 저장소 오류가 게임 종료를 막지 않도록 한다.
    }
  }

  /// 결과 화면 버튼을 처음 누르면 광고를 표시하고, 광고가 끝난 뒤에도
  /// 결과 화면을 유지한다. 버튼을 다시 누르면 원래 동작을 실행한다.
  Future<void> handleGameOverAction(VoidCallback action) async {
    if (_isFinishingGame) return;
    if (_adShownForResult) {
      action();
      return;
    }

    if (mounted) setState(() => _isFinishingGame = true);
    bool adFlowStarted = false;
    try {
      await _completionRegistration;
      final int count = await GameStorage.getAdCount();
      if (count >= kAdThreshold && (kDebugMode || await _hasNetworkConnection())) {
        adFlowStarted = true;
        bool adShown = false;
        for (int attempt = 0; attempt < 3; attempt++) {
          if (await (kDebugMode ? _showDebugAdFeedback() : AdmobService.showInterstitialAd())) {
            adShown = true;
            break;
          }
        }
        await GameStorage.setAdCount(adShown ? 0 : count + 1);
      }
      _adShownForResult = true;
    } catch (_) {
      _adShownForResult = true;
    } finally {
      if (mounted) setState(() => _isFinishingGame = false);
    }

    // 실제 광고 흐름이 시작되지 않은 경우 버튼 동작을 그대로 실행한다.
    if (!adFlowStarted) action();
  }

  static Future<bool> _hasNetworkConnection() async {
    final connectivity = await Connectivity().checkConnectivity();
    return connectivity.any((result) => result != ConnectivityResult.none);
  }

  Future<bool> _showDebugAdFeedback() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await Fluttertoast.showToast(msg: 'Debugging mode');
    return true;
  }

  // ───────── BGM ─────────

  /// 홈 BGM을 끄고 게임 BGM 시작.
  /// 재생 중이면 무시되고, stopBgm()으로 멈춘 뒤라면 처음부터 재생된다.
  Future<void> startBgm() async {
    AppBgm.home.stop();
    if (await GameStorage.getGameBGM()) {
      await _bgm.start();
    } else {
      await _bgm.stop();
    }
  }

  /// 진동 설정이 켜져 있을 때 실수 피드백을 전달한다.
  Future<void> vibrateForMistake({int count = 1}) async {
    if (!await GameStorage.getVibration()) return;
    for (var i = 0; i < count; i++) {
      await VibrationFeedback.vibrate(durationMs: 300);
      if (i + 1 < count) await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  /// 게임 BGM 정지. 다음 startBgm()은 설정된 시작 위치에서 재생한다.
  void stopBgm() {
    _bgm.stop();
  }

  /// 기존 효과음을 멈춘 뒤 풍선 효과음을 재생한다.
  void playBalloonPopSfx() {
    unawaited(_playSfx(
      player: _popSfxPlayer,
      ready: _popSfxReady,
      asset: AppConst.fileNameSfxPang,
    ));
  }

  /// 폭탄을 눌렀을 때 폭탄 효과음을 재생한다.
  void playBombTapSfx() {
    unawaited(_playSfx(
      player: _bombSfxPlayer,
      ready: _bombSfxReady,
      asset: AppConst.fileNameSfxBomb,
    ));
  }

  /// 새 효과음이 요청되면 현재 효과음을 멈추고 새 요청만 재생한다.
  Future<void> _playSfx({
    required AudioPlayer player,
    required Future<void> ready,
    required String asset,
  }) async {
    if (_popSfxDisposed || !mounted) return;
    final int requestId = ++_sfxRequestId;
    try {
      await Future.wait([_popSfxPlayer.stop(), _bombSfxPlayer.stop()]);
      await ready;
      if (_popSfxDisposed || !mounted || requestId != _sfxRequestId) return;
      await player.play(AssetSource(asset));
    } catch (_) {
      // 효과음 재생 실패가 게임 진행을 막지 않도록 한다.
    }
  }

  // ───────── 일시정지 / 재개 ─────────

  void _pauseGame() {
    if (!isPlaying || _isPaused) return;
    cancelAllTimers();
    _bgm.pause();
    setState(() {
      onPause();
      _isPaused = true;
    });
  }

  void _resumeGame() {
    if (!_isPaused) return;
    setState(() {
      onResume();
      _isPaused = false;
    });
    _bgm.resume();
    startTimers();
  }

  /// 일시정지 버튼을 눌렀을 때 호출.
  Future<void> showPauseDialog() async {
    if (_isDialogOpen) return;
    _isDialogOpen = true;

    final bool alreadyPaused = isPlaying && _isPaused;
    final bool pausedByDialog = isPlaying && !_isPaused;
    if (pausedByDialog) _pauseGame();

    final navigator = _navigator;

    if (navigator == null || !navigator.mounted) {
      _isDialogOpen = false;
      if ((pausedByDialog || alreadyPaused) && mounted) {
        _resumeGame();
      }
      return;
    }

    final l10n = AppLocalizations.of(navigator.context)!;

    // 계속하기가 유도 버튼(메인 색), 게임 중단은 흰색 버튼.
    final bool? quit = await GameDialog.show<bool>(
      context: navigator.context,
      title: l10n.baseGameStatePauseTitle,
      message: l10n.baseGameStatePauseMessage,
      buttonsBuilder: (ctx) => [
        GameDialogButton(
          label: l10n.baseGameStateQuitButton,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
        GameDialogButton(
          label: l10n.baseGameStateContinueButton,
          isPrimary: true,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
      ],
    );

    _isDialogOpen = false;

    if (!mounted || !navigator.mounted) return;

    if (quit == true) {
      navigator.pop();
      return;
    }

    if (pausedByDialog || alreadyPaused) _resumeGame();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cancelAllTimers();
    _bgm.dispose();
    _popSfxDisposed = true;
    unawaited(_popSfxPlayer.dispose());
    unawaited(_bombSfxPlayer.dispose());

    super.dispose();
  }

  // ───────── 공용 UI ─────────

  Widget circleButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.white.withValues(alpha: 0.85),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: Colors.black87),
        ),
      ),
    );
  }

  /// 일시정지(⏸) 버튼. 누르면 일시정지 확인창을 띄운다.
  Widget buildPauseButton() {
    return circleButton(Icons.pause, showPauseDialog);
  }

  /// 게임 진행 중에는 시스템 뒤로가기를 일시정지로 처리한다.
  /// 게임이 종료되면 PopScope가 화면 이동을 허용한다.
  Widget withSystemBackPause(Widget child) {
    return PopScope<Object?>(
      canPop: !isPlaying && !_isFinishingGame,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        // 이미 화면 이동이 완료됐거나 게임이 종료된 경우 무시
        if (didPop || _isFinishingGame || !isPlaying) return;

        // 게임 진행 중일 때만 일시정지 창 표시
        showPauseDialog();
      },
      child: Stack(
        children: [
          child,
          if (_isFinishingGame) ...[
            const Positioned.fill(
              child: ModalBarrier(dismissible: false, color: Color(0x66000000)),
            ),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }

  /// 게임 화면 위에 띄우는 결과 다이얼로그.
  /// 배경은 항상 흰색/글자는 검은색이고, [primaryLabel] 버튼만 메인 색으로 채운다.
  /// [showQuitButton]이 false면 '게임 중단' 버튼 없이 확인 버튼 하나만 보여준다.
  Widget buildDialogCard({
    required String title,
    required String message,
    required String primaryLabel,
    required VoidCallback onPrimaryAction,
    bool showQuitButton = true,
    String? secondaryLabel,
    VoidCallback? onSecondaryAction,
  }) {
    final l10n = AppLocalizations.of(context)!;

    return GameDialogOverlay(
      title: title,
      message: message,
      buttons: [
        if (secondaryLabel != null && onSecondaryAction != null)
          GameDialogButton(
            label: secondaryLabel,
            onPressed: () => handleGameOverAction(onSecondaryAction),
          )
        else if (showQuitButton)
          GameDialogButton(
            label: l10n.baseGameStateQuitButton,
            onPressed: () => handleGameOverAction(
              () => Navigator.of(context).maybePop(),
            ),
          ),
        GameDialogButton(
          label: primaryLabel,
          isPrimary: true,
          onPressed: () => handleGameOverAction(onPrimaryAction),
        ),
      ],
    );
  }

  Future<void> saveBestScore() async {
    await GameStorage.saveBestScoreIfHigher(bestScoreKey, currentScore);
  }
}

// ════════════════════════════════════════════════════════════════
// 공용 다이얼로그
// ════════════════════════════════════════════════════════════════

class GameDialogButton {
  final String label;
  final VoidCallback onPressed;

  /// true: 사용자가 눌렀으면 하는 버튼 (메인 색으로 채움)
  /// false: 그 외 버튼 (흰색 배경 + 테두리)
  final bool isPrimary;

  const GameDialogButton({
    required this.label,
    required this.onPressed,
    this.isPrimary = false,
  });
}

/// 앱 공용 다이얼로그 카드. 배경은 흰색, 글자는 검은색.
class GameDialog extends StatelessWidget {
  final String title;
  final String message;
  final List<GameDialogButton> buttons;

  const GameDialog({
    super.key,
    required this.title,
    required this.message,
    required this.buttons,
  });

  /// showDialog로 띄우는 형태 (일시정지, 광고 등)
  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required String message,
    required List<GameDialogButton> Function(BuildContext dialogContext)
    buttonsBuilder,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 40),
        child: GameDialog(
          title: title,
          message: message,
          buttons: buttonsBuilder(ctx),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 모든 다이얼로그 버튼은 같은 크기를 사용한다. 버튼 두 개가 나란히
    // 들어가도록 화면 너비에 맞춰 폭을 정하고, 한 개만 있어도 같은 폭을 쓴다.
    final double contentWidth = (MediaQuery.sizeOf(context).width - 136).clamp(
      0.0,
      504.0,
    );
    final double buttonWidth = ((contentWidth - 12) / 2).clamp(96.0, 160.0);

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppConst.dialogBackground,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: AppConst.dialogText,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: AppConst.dialogText),
          ),
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [for (final b in buttons) _buildButton(b, buttonWidth)],
          ),
        ],
      ),
    );
  }

  Widget _buildButton(GameDialogButton b, double width) {
    return _PressableDialogButton(
      label: b.label,
      isPrimary: b.isPrimary,
      onPressed: b.onPressed,
      width: width,
    );
  }
}

class _PressableDialogButton extends StatefulWidget {
  final String label;
  final bool isPrimary;
  final VoidCallback onPressed;
  final double width;
  final Color? primaryColor;
  final Color? primaryTextColor;
  final Color? primaryShadowColor;
  final bool textShadow;
  final double fontSize;

  const _PressableDialogButton({
    required this.label,
    required this.isPrimary,
    required this.onPressed,
    required this.width,
    this.primaryColor,
    this.primaryTextColor,
    this.primaryShadowColor,
    this.textShadow = false,
    this.fontSize = 16,
  });

  @override
  State<_PressableDialogButton> createState() => _PressableDialogButtonState();
}

class _PressableDialogButtonState extends State<_PressableDialogButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final Color faceColor = widget.isPrimary
        ? (widget.primaryColor ?? AppConst.dialogPrimaryButton)
        : AppConst.dialogSecondaryButton;
    final Color textColor = widget.isPrimary
        ? (widget.primaryTextColor ?? AppConst.dialogPrimaryButtonText)
        : AppConst.dialogSecondaryButtonText;

    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, _pressed ? 4 : 0, 0),
          width: widget.width,
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: faceColor,
            borderRadius: BorderRadius.circular(12),
            border: widget.isPrimary
                ? null
                : Border.all(
                    color: AppConst.dialogSecondaryButtonBorder,
                    width: 1.5,
                  ),
            boxShadow: [
              BoxShadow(
                color: widget.isPrimary
                    ? (widget.primaryShadowColor ?? const Color(0xFF9C1748)).withValues(alpha: 0.65)
                    : Colors.black.withValues(alpha: 0.22),
                offset: Offset(0, _pressed ? 1 : 5),
                blurRadius: _pressed ? 1 : 0,
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              widget.label,
              maxLines: 1,
              style: TextStyle(
                fontSize: widget.fontSize,
                fontWeight: FontWeight.bold,
                color: textColor,
                shadows: widget.textShadow
                    ? const [
                        Shadow(
                          color: Colors.black87,
                          offset: Offset(1, 1),
                          blurRadius: 3,
                        ),
                      ]
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A standalone primary action button styled like the positive dialog button.
class GameDialogActionButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final double width;
  final Color? color;
  final Color? textColor;
  final Color? shadowColor;
  final bool textShadow;
  final double fontSize;

  const GameDialogActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.width = 220,
    this.color,
    this.textColor,
    this.shadowColor,
    this.textShadow = false,
    this.fontSize = 16,
  });

  @override
  Widget build(BuildContext context) => _PressableDialogButton(
        label: label,
        isPrimary: true,
        onPressed: onPressed,
        width: width,
        primaryColor: color,
        primaryTextColor: textColor,
        primaryShadowColor: shadowColor,
        textShadow: textShadow,
        fontSize: fontSize,
      );
}

/// 게임 화면 위에 어두운 배경과 함께 [GameDialog]를 가운데 띄우는 오버레이.
class GameDialogOverlay extends StatelessWidget {
  final String title;
  final String message;
  final List<GameDialogButton> buttons;

  const GameDialogOverlay({
    super.key,
    required this.title,
    required this.message,
    required this.buttons,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppConst.dialogScrim,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: GameDialog(title: title, message: message, buttons: buttons),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// 공용 게임 화면 위젯
// ════════════════════════════════════════════════════════════════

/// 모든 게임 화면 공통 하늘색 그라데이션 배경
class GameBackground extends StatelessWidget {
  final Widget child;

  const GameBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppConst.skyTop, AppConst.skyBottom],
        ),
      ),
      child: child,
    );
  }
}

/// 게임 화면 상단 바: 왼쪽 일시정지, 중앙 주요 정보, 오른쪽 보조 정보
class GameTopBar extends StatelessWidget {
  final Widget pauseButton;
  final Widget center;
  final Widget trailing;
  final Widget? bottom;
  final double leftWidth;
  final double rightWidth;

  const GameTopBar({
    super.key,
    required this.pauseButton,
    required this.center,
    required this.trailing,
    this.bottom,
    this.leftWidth = 110,
    this.rightWidth = 110,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: leftWidth,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: pauseButton,
                  ),
                ),
                Expanded(child: Center(child: center)),
                SizedBox(
                  width: rightWidth,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: trailing,
                  ),
                ),
              ],
            ),
            if (bottom != null) ...[const SizedBox(height: 14), bottom!],
          ],
        ),
      ),
    );
  }
}

/// 공통 상단 중앙 표시 (점수 또는 경과 시간).
class GameTopBarCenter extends StatelessWidget {
  final String value;

  const GameTopBarCenter({super.key, required this.value});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppConst.mainColor,
            fontSize: 34,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

/// 게임 시작 전 안내 + 시작 버튼
class StartOverlay extends StatelessWidget {
  final String message;
  final String buttonLabel;
  final VoidCallback onStart;

  const StartOverlay({
    super.key,
    required this.message,
    required this.buttonLabel,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.4),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message,
                style: const TextStyle(fontSize: 16, color: Colors.white),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              _PressableStartButton(label: buttonLabel, onPressed: onStart),
            ],
          ),
        ),
      ),
    );
  }
}

class _PressableStartButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;

  const _PressableStartButton({required this.label, required this.onPressed});

  @override
  State<_PressableStartButton> createState() => _PressableStartButtonState();
}

class _PressableStartButtonState extends State<_PressableStartButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, _pressed ? 4 : 0, 0),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
          decoration: BoxDecoration(
            color: AppConst.mainColor,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF9C1748).withValues(alpha: 0.65),
                offset: Offset(0, _pressed ? 1 : 5),
                blurRadius: _pressed ? 1 : 0,
              ),
            ],
          ),
          child: Text(
            widget.label,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

/// 딩동댕! / 땡! 메시지
class FeedbackOverlay extends StatelessWidget {
  final String text;
  final bool correct;

  const FeedbackOverlay({super.key, required this.text, required this.correct});

  @override
  Widget build(BuildContext context) {
    final Color color = correct
        ? AppConst.feedbackCorrect
        : AppConst.feedbackWrong;

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

/// 숫자/기호 텍스트가 표시된 풍선
class LabeledBalloon extends StatelessWidget {
  final double size;
  final Color color;
  final String label;
  final bool withShadow;
  final Color labelShadowColor;
  final double labelFontScale;

  const LabeledBalloon({
    super.key,
    required this.size,
    required this.color,
    required this.label,
    this.withShadow = false,
    this.labelShadowColor = Colors.black38,
    this.labelFontScale = 0.34,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 1.3,
      child: Stack(
        children: [
          CustomPaint(
            size: Size(size, size * 1.3),
            painter: BalloonPainter(color: color, withShadow: withShadow),
          ),
          Align(
            alignment: const Alignment(0, -0.35),
            child: Text(
              label,
              style: TextStyle(
                fontSize: size * labelFontScale,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                shadows: [
                  Shadow(
                    color: labelShadowColor,
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
