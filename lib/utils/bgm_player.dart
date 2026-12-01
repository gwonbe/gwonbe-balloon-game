import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:pangteojyo/utils/app_const.dart';

/// 게임 공통 배경음악 플레이어.
/// - 음악이 끝나면 [repeatDelay] 후 자동으로 다시 재생
class BgmPlayer {
  final String assetPath;
  final Duration repeatDelay;
  final Duration startPosition;
  final Duration replayPosition;

  BgmPlayer({
    this.assetPath = AppConst.fileNameBgmGame,
    this.repeatDelay = const Duration(seconds: 2),
    this.startPosition = Duration.zero,
    this.replayPosition = Duration.zero,
  });

  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _completeSub;
  Timer? _repeatTimer;
  Timer? _positionTimer;

  bool _active = false; // 시작된 상태 여부
  bool _waitingReplay = false; // 곡이 끝나고 2초 대기 중인지
  bool _disposed = false;
  Duration? _pausedPosition;
  Duration _lastPosition = Duration.zero;

  /// 재생 시작. 이미 시작된 상태면 아무것도 하지 않음
  /// (단계가 바뀔 때마다 호출해도 음악이 처음부터 다시 시작되지 않음).
  Future<void> start() async {
    if (_active || _disposed) return;
    _active = true;
    await _player.setReleaseMode(ReleaseMode.stop);
    _completeSub ??= _player.onPlayerComplete.listen((_) => _scheduleReplay());
    await _play(position: startPosition);
  }

  Future<void> _play({Duration? position}) async {
    _waitingReplay = false;
    _positionTimer?.cancel();
    _lastPosition = position ?? Duration.zero;
    await _player.play(AssetSource(assetPath), position: position);
    _positionTimer = Timer.periodic(const Duration(milliseconds: 250), (_) async {
      if (!_active || _disposed || _waitingReplay) return;
      final current = await _player.getCurrentPosition();
      if (current != null) _lastPosition = current;
    });
  }

  void _scheduleReplay() {
    if (!_active || _disposed) return;
    _waitingReplay = true;
    _positionTimer?.cancel();
    _repeatTimer?.cancel();
    _repeatTimer = Timer(repeatDelay, () {
      if (_active && !_disposed) _play(position: replayPosition);
    });
  }

  /// 일시정지 (2초 대기 중이어도 안전하게 처리)
  Future<void> pause() async {
    if (!_active || _disposed) return;
    _repeatTimer?.cancel();
    _positionTimer?.cancel();
    if (!_waitingReplay) {
      final current = await _player.getCurrentPosition();
      _pausedPosition = current == null || (current == Duration.zero && _lastPosition > Duration.zero) ? _lastPosition : current;
      await _player.pause();
    }
  }

  /// 일시정지 해제
  Future<void> resume() async {
    if (!_active || _disposed) return;
    if (_waitingReplay) {
      _scheduleReplay(); // 대기 중이었다면 다시 2초 뒤 재생
    } else {
      final position = _pausedPosition;
      _pausedPosition = null;
      await _play(position: position ?? startPosition);
    }
  }

  /// 완전 정지 (다음 start()는 설정된 시작 위치에서 재생)
  Future<void> stop() async {
    _active = false;
    _waitingReplay = false;
    _pausedPosition = null;
    _repeatTimer?.cancel();
    _positionTimer?.cancel();
    if (!_disposed) await _player.stop();
  }

  /// 화면 dispose 시 반드시 호출
  Future<void> dispose() async {
    _disposed = true;
    _active = false;
    _repeatTimer?.cancel();
    _positionTimer?.cancel();
    await _completeSub?.cancel();
    await _player.dispose();
  }
}
