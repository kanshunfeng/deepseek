import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 原生音频通道：Android 用 MediaPlayer，iOS 用 AVAudioPlayer。
const MethodChannel _audioChannel = MethodChannel('voice_player/audio');

/// 播放时自动设置的音量（50%），原生侧同步使用同一个值。
const double kPlaybackVolume = 0.5;

const Color _bgTop = Color(0xFF0B0D1A);
const Color _bgBottom = Color(0xFF11152B);
const Color _accentStart = Color(0xFF7C6CFF);
const Color _accentEnd = Color(0xFF3FA9FF);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: _bgTop,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const VoicePlayerApp());
}

class VoicePlayerApp extends StatelessWidget {
  const VoicePlayerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '语音播放',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _bgTop,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _accentStart,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const PlayerPage(),
    );
  }
}

enum PlaybackState { playing, paused, completed }

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key});

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage>
    with SingleTickerProviderStateMixin {
  PlaybackState _state = PlaybackState.playing;

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  bool get _isPlaying => _state == PlaybackState.playing;

  @override
  void initState() {
    super.initState();
    _audioChannel.setMethodCallHandler(_handleNativeCall);
    // 打开 App 即自动以 50% 音量从头播放。
    _play();
  }

  @override
  void dispose() {
    _audioChannel.setMethodCallHandler(null);
    _pulse.dispose();
    super.dispose();
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (call.method == 'onCompleted' && mounted) {
      _pulse.stop();
      _pulse.value = 0;
      setState(() => _state = PlaybackState.completed);
    }
    return null;
  }

  void _startPulse() {
    if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  void _stopPulse() {
    _pulse.stop();
    _pulse.animateTo(
      0,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
  }

  Future<void> _play() async {
    setState(() => _state = PlaybackState.playing);
    _startPulse();
    try {
      await _audioChannel.invokeMethod<void>('play');
    } catch (e) {
      _handleFailure(e);
    }
  }

  void _handleFailure(Object error) {
    if (!mounted) return;
    _stopPulse();
    setState(() => _state = PlaybackState.paused);
    final String message;
    if (error is MissingPluginException) {
      message = '当前平台不支持播放';
    } else if (error is PlatformException) {
      message = '播放失败：${error.message ?? error.code}';
    } else {
      message = '播放失败：$error';
    }
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggle() async {
    switch (_state) {
      case PlaybackState.playing:
        _stopPulse();
        setState(() => _state = PlaybackState.paused);
        try {
          await _audioChannel.invokeMethod<void>('pause');
        } catch (e) {
          _handleFailure(e);
        }
      case PlaybackState.paused:
        setState(() => _state = PlaybackState.playing);
        _startPulse();
        try {
          await _audioChannel.invokeMethod<void>('resume');
        } catch (e) {
          _handleFailure(e);
        }
      case PlaybackState.completed:
        await _play();
    }
  }

  String get _statusText {
    switch (_state) {
      case PlaybackState.playing:
        return '正在播放';
      case PlaybackState.paused:
        return '已暂停';
      case PlaybackState.completed:
        return '播放完毕';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgTop,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_bgTop, _bgBottom],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 28),
              const Text(
                '语音播放',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 4,
                  color: Colors.white70,
                ),
              ),
              Expanded(
                child: Center(
                  child: _PlayPauseButton(
                    playing: _isPlaying,
                    pulse: _pulse,
                    onTap: _toggle,
                  ),
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  _statusText,
                  key: ValueKey<PlaybackState>(_state),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const _VolumeBadge(volume: kPlaybackVolume),
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({
    required this.playing,
    required this.pulse,
    required this.onTap,
  });

  final bool playing;
  final Animation<double> pulse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      height: 280,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 播放时的呼吸光晕
          IgnorePointer(
            child: AnimatedBuilder(
              animation: pulse,
              builder: (context, child) {
                final double t = Curves.easeInOut.transform(pulse.value);
                return Transform.scale(
                  scale: 1 + 0.16 * t,
                  child: Opacity(opacity: 0.55 - 0.42 * t, child: child),
                );
              },
              child: Container(
                width: 230,
                height: 230,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _accentStart.withValues(alpha: 0.55),
                      _accentEnd.withValues(alpha: 0.12),
                      _accentEnd.withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.62, 1.0],
                  ),
                ),
              ),
            ),
          ),
          // 外圈细环
          Container(
            width: 216,
            height: 216,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              color: Colors.white.withValues(alpha: 0.03),
            ),
          ),
          // 中间的暂停 / 播放按钮
          Semantics(
            button: true,
            label: playing ? '暂停' : '播放',
            child: Container(
              width: 164,
              height: 164,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _accentStart.withValues(alpha: 0.45),
                    blurRadius: 44,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: Ink(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_accentStart, _accentEnd],
                    ),
                  ),
                  child: InkWell(
                    onTap: onTap,
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        switchInCurve: Curves.easeOutBack,
                        switchOutCurve: Curves.easeIn,
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(scale: animation, child: child),
                        child: Icon(
                          playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          key: ValueKey<bool>(playing),
                          size: 84,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VolumeBadge extends StatelessWidget {
  const _VolumeBadge({required this.volume});

  final double volume;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.volume_up_rounded,
            size: 16,
            color: Colors.white70,
          ),
          const SizedBox(width: 6),
          Text(
            '音量 ${(volume * 100).round()}%',
            style: const TextStyle(
              fontSize: 13,
              color: Colors.white70,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
