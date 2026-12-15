import 'dart:async';
import 'dart:io' show Platform;

import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

import 'audio_engine.dart';

/// [AudioEngine] auf Basis von just_audio (Android: ExoPlayer/Media3,
/// iOS: AVPlayer, Windows: Windows Media Player über just_audio_windows) und
/// audio_session (AVAudioSession / AudioFocus – nur Android und iOS).
///
/// * Tempo: `setSpeed` – ExoPlayer hält die Tonhöhe über
///   `PlaybackParameters(speed, pitch: 1)`, AVPlayer über den
///   Time-Domain-Pitch-Algorithmus.
/// * Unterbrechungen werden selbst behandelt (`handleInterruptions: false`):
///   Beginn → Pause; Ende → **kein** automatisches Fortsetzen. Im Gottesdienst
///   darf nach einem Anruf o. Ä. nie unerwartet Musik einsetzen.
/// * Kopfhörer/Bluetooth getrennt („becoming noisy“) → Pause.
/// * Windows: audio_session hat dort keine Umsetzung; Anrufe und Audio-Fokus
///   gibt es nicht. Die Sitzung wird daher nur auf Android/iOS eingerichtet.
class JustAudioEngine implements AudioEngine {
  JustAudioEngine()
    : _player = AudioPlayer(
        handleInterruptions: false,
        handleAudioSessionActivation: _usesAudioSession,
      ) {
    _subscriptions.add(
      _player.processingStateStream.listen((state) {
        if (state == ProcessingState.completed) {
          _events.add(const AudioCompleted());
        }
      }),
    );
    _subscriptions.add(
      _player.playbackEventStream.listen(
        (_) {},
        onError: (Object e, StackTrace _) {
          _events.add(AudioFailed('$e'));
        },
      ),
    );
  }

  final AudioPlayer _player;
  final _events = StreamController<AudioEngineEvent>.broadcast();
  final _subscriptions = <StreamSubscription<Object?>>[];
  bool _sessionConfigured = false;
  bool _ducked = false;

  /// Von der App gewünschte Lautstärke (Ausblenden). Ducking wird darauf
  /// multipliziert, damit sich beide nie gegenseitig überschreiben.
  double _volume = 1;

  Future<void> _applyVolume() =>
      _player.setVolume((_volume * (_ducked ? 0.3 : 1)).clamp(0, 1));

  /// Audio-Sitzung (Kategorie, Unterbrechungen, Ducking) nur auf Mobilgeräten.
  static bool get _usesAudioSession => Platform.isAndroid || Platform.isIOS;

  Future<void> _configureSession() async {
    if (_sessionConfigured || !_usesAudioSession) return;
    _sessionConfigured = true;
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    _subscriptions.add(
      session.interruptionEventStream.listen((event) async {
        if (event.begin) {
          if (event.type == AudioInterruptionType.duck) {
            if (_player.playing) {
              _ducked = true;
              await _applyVolume();
            }
            return;
          }
          if (_player.playing) {
            await _player.pause();
            _events.add(
              const AudioInterrupted('Unterbrechung durch das System'),
            );
          }
        } else if (_ducked) {
          _ducked = false;
          await _applyVolume();
        }
        // Ende einer Pause-Unterbrechung: bewusst kein Fortsetzen.
      }),
    );
    _subscriptions.add(
      session.becomingNoisyEventStream.listen((_) async {
        if (_player.playing) {
          await _player.pause();
          _events.add(const AudioInterrupted('Audioausgang getrennt'));
        }
      }),
    );
  }

  @override
  Stream<AudioEngineEvent> get events => _events.stream;

  @override
  Stream<Duration> get positionStream => _player.positionStream;

  @override
  Duration get position => _player.position;

  @override
  Future<Duration?> load(String filePath, {required double rate}) async {
    await _configureSession();
    final duration = await _player.setFilePath(filePath, preload: true);
    await _player.setSpeed(rate);
    await _player.setLoopMode(LoopMode.off);
    _volume = 1;
    await _applyVolume();
    return duration;
  }

  @override
  Future<void> play() async {
    await _configureSession();
    // play() kehrt erst bei Pause/Ende zurück – daher nicht abwarten.
    unawaited(
      _player.play().catchError((Object e) {
        _events.add(AudioFailed('$e'));
      }),
    );
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() async {
    await _player.pause();
    await _player.setLoopMode(LoopMode.off);
    await _player.seek(Duration.zero);
    _volume = 1;
    await _applyVolume();
  }

  @override
  Future<void> setLooping(bool looping) =>
      _player.setLoopMode(looping ? LoopMode.one : LoopMode.off);

  @override
  Future<void> setVolume(double volume) {
    _volume = volume.clamp(0, 1);
    return _applyVolume();
  }

  @override
  Future<void> dispose() async {
    for (final s in _subscriptions) {
      await s.cancel();
    }
    await _player.dispose();
    await _events.close();
  }
}
