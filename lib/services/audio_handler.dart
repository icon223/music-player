import 'dart:async';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

import '../models/track.dart';
import '../utils/equalizer.dart';
import 'tts_service.dart';

enum RepeatMode { off, all, one }

class MusicAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  late final AudioPlayer _player1;
  late final AudioPlayer _player2;
  late final TTSService _ttsService;

  bool _isPlayer1Active = true;
  bool _isCrossfading = false;
  bool _djModeEnabled = false;
  EqualizerSettings _equalizerSettings = EqualizerSettings.flat();
  RepeatMode _repeatMode = RepeatMode.off;
  bool _shuffleEnabled = false;
  final List<Track> _history = [];
  Duration _crossfadeDuration = const Duration(seconds: 3);
  double _duckVolume = 0.3;

  Timer? _crossfadeTimer;
  Timer? _duckingTimer;

  Track? _currentTrack;
  Track? _nextTrack;
  List<Track> _queue = [];

  MusicAudioHandler({TTSService? ttsService})
      : _ttsService = ttsService ?? TTSService() {
    _initPlayers();
  }

  void _initPlayers() {
    _player1 = AudioPlayer();
    _player2 = AudioPlayer();

    _player1.playerStateStream.listen(_onPlayer1StateChanged);
    _player2.playerStateStream.listen(_onPlayer2StateChanged);

    _player1.positionStream.listen(_onPlayer1PositionChanged);
    _player2.positionStream.listen(_onPlayer2PositionChanged);
  }

  TTSService get ttsService => _ttsService;

  AudioPlayer get _activePlayer => _isPlayer1Active ? _player1 : _player2;
  AudioPlayer get _inactivePlayer => _isPlayer1Active ? _player2 : _player1;

  @override
  Future<void> play() async {
    await _activePlayer.play();
    _updatePlaybackState();
  }

  @override
  Future<void> pause() async {
    await _activePlayer.pause();
    _updatePlaybackState();
  }

  @override
  Future<void> stop() async {
    await _player1.stop();
    await _player2.stop();
    await _ttsService.stop();
    _crossfadeTimer?.cancel();
    _duckingTimer?.cancel();
    _updatePlaybackState();
  }

  @override
  Future<void> seek(Duration position) async {
    await _activePlayer.seek(position);
  }

  @override
  Future<void> skipToNext() async {
    if (_queue.isEmpty) return;
    if (_repeatMode == RepeatMode.one && _currentTrack != null) {
      await _activePlayer.seek(Duration.zero);
      await _activePlayer.play();
      return;
    }

    Track? next = _nextTrack;
    if (_shuffleEnabled) {
      final random = Random();
      next = _queue[random.nextInt(_queue.length)];
    } else if (next == null && _repeatMode == RepeatMode.all) {
      next = _queue.first;
    }
    if (next != null) await _startCrossfade(next);
  }

  @override
  Future<void> skipToPrevious() async {
    final position = _activePlayer.position;
    if (position.inSeconds > 5) {
      await _activePlayer.seek(Duration.zero);
    } else if (_history.isNotEmpty) {
      final previous = _history.removeLast();
      await _startCrossfade(previous);
    }
  }

  void setRepeatMode(RepeatMode mode) {
    _repeatMode = mode;
  }

  void toggleShuffle() {
    _shuffleEnabled = !_shuffleEnabled;
  }

  bool get shuffleEnabled => _shuffleEnabled;
  RepeatMode get repeatMode => _repeatMode;

  void setCrossfadeDuration(Duration duration) {
    _crossfadeDuration = duration;
  }

  void setDuckVolume(double volume) {
    _duckVolume = volume.clamp(0.0, 1.0);
  }

  Future<void> setPlaybackSpeed(double speed) async {
    await _player1.setSpeed(speed);
    await _player2.setSpeed(speed);
  }

  Future<void> playTrack(Track track) async {
    if (_currentTrack != null && _currentTrack!.id != track.id) {
      _history.add(_currentTrack!);
    }
    _currentTrack = track;
    final index = _queue.indexWhere((item) => item.id == track.id);
    if (index >= 0 && index + 1 < _queue.length) {
      _nextTrack = _queue[index + 1];
    } else if (index >= 0 && _repeatMode == RepeatMode.all) {
      _nextTrack = _queue.first;
    } else {
      _nextTrack = null;
    }
    mediaItem.add(_trackToMediaItem(track));

    try {
      await _activePlayer.setFilePath(track.filePath);
      await _activePlayer.play();
      _updatePlaybackState();
    } catch (e) {
      print('Error playing track: $e');
    }
  }

  Future<void> setQueue(List<Track> tracks, {int startIndex = 0}) async {
    if (tracks.isEmpty) return;

    _queue = tracks;
    queue.add(tracks.map(_trackToMediaItem).toList());

    if (startIndex < tracks.length) {
      _currentTrack = tracks[startIndex];
      _nextTrack = startIndex + 1 < tracks.length ? tracks[startIndex + 1] : null;
      mediaItem.add(_trackToMediaItem(_currentTrack!));
    }
  }

  void enableDjMode(bool enable) {
    _djModeEnabled = enable;
  }

  void setEqualizer(EqualizerSettings settings) {
    _equalizerSettings = settings;
  }

  EqualizerSettings get equalizerSettings => _equalizerSettings;

  Future<void> _startCrossfade(Track nextTrack) async {
    if (_isCrossfading) return;
    _isCrossfading = true;
    if (_currentTrack != null && _currentTrack!.id != nextTrack.id) {
      _history.add(_currentTrack!);
    }

    _nextTrack = nextTrack;
    mediaItem.add(_trackToMediaItem(nextTrack));

    if (_djModeEnabled) {
      await _performDjTransition(nextTrack);
    } else {
      await _performSimpleCrossfade(nextTrack);
    }

    _isPlayer1Active = !_isPlayer1Active;
    _currentTrack = nextTrack;
    final index = _queue.indexWhere((item) => item.id == nextTrack.id);
    if (index >= 0 && index + 1 < _queue.length) {
      _nextTrack = _queue[index + 1];
    } else if (index >= 0 && _repeatMode == RepeatMode.all) {
      _nextTrack = _queue.first;
    } else {
      _nextTrack = null;
    }
    _updatePlaybackState();
    _isCrossfading = false;
  }

  Future<void> _performDjTransition(Track nextTrack) async {
    final currentPosition = _activePlayer.position;
    final currentDuration = _activePlayer.duration ?? Duration.zero;
    final remainingTime = currentDuration - currentPosition;

    if (remainingTime.inSeconds > 10) {
      await Future.delayed(remainingTime - const Duration(seconds: 10));
    }

    await _duckAndSpeak(nextTrack);
  }

  Future<void> _duckAndSpeak(Track nextTrack) async {
    const duckDuration = Duration(seconds: 3);
    const duckInterval = Duration(milliseconds: 50);
    const duckSteps = duckDuration.inMilliseconds ~/ duckInterval.inMilliseconds;
    const volumeStep = 1.0 / duckSteps;

    double currentVolume = 1.0;

    for (int i = 0; i < duckSteps; i++) {
      currentVolume -= volumeStep;
      await _activePlayer.setVolume(max(_duckVolume, currentVolume));
      await Future.delayed(duckInterval);
    }

    final transitionText = _generateTransitionText(nextTrack);
    await _ttsService.speak(transitionText);

    await _ttsService.waitForCompletion();

    await _inactivePlayer.setFilePath(nextTrack.filePath);
    await _inactivePlayer.setVolume(0.0);
    await _inactivePlayer.play();

    final fadeInDuration = _crossfadeDuration;
    const fadeInInterval = Duration(milliseconds: 50);
    const fadeInSteps = fadeInDuration.inMilliseconds ~/ fadeInInterval.inMilliseconds;
    const fadeInVolumeStep = 1.0 / fadeInSteps;

    for (int i = 0; i < fadeInSteps; i++) {
      final newVolume = (i * fadeInVolumeStep).clamp(0.0, 1.0);
      await _inactivePlayer.setVolume(newVolume);
      await _activePlayer.setVolume(max(0.0, 1.0 - newVolume));
      await Future.delayed(fadeInInterval);
    }

    await _activePlayer.stop();
    await _activePlayer.setVolume(1.0);

    _currentTrack = nextTrack;
  }

  Future<void> _performSimpleCrossfade(Track nextTrack) async {
    await _inactivePlayer.setFilePath(nextTrack.filePath);
    await _inactivePlayer.setVolume(0.0);
    await _inactivePlayer.seek(Duration.zero);
    await _inactivePlayer.play();

    final crossfadeDuration = _crossfadeDuration;
    const interval = Duration(milliseconds: 50);
    const steps = crossfadeDuration.inMilliseconds ~/ interval.inMilliseconds;
    const volumeStep = 1.0 / steps;

    for (int i = 0; i < steps; i++) {
      final newVolume = (i * volumeStep).clamp(0.0, 1.0);
      await _inactivePlayer.setVolume(newVolume);
      await _activePlayer.setVolume(max(0.0, 1.0 - newVolume));
      await Future.delayed(interval);
    }

    await _activePlayer.stop();
    await _activePlayer.setVolume(1.0);

    _currentTrack = nextTrack;
  }

  String _generateTransitionText(Track track) {
    final transitions = [
      "Transitioning into ${track.artist}. Here is ${track.title}.",
      "Up next, ${track.artist} with ${track.title}.",
      "Now playing ${track.title} by ${track.artist}.",
      "Let's keep the energy going with ${track.artist}.",
      "Here's ${track.title} from ${track.artist}.",
    ];
    return transitions[Random().nextInt(transitions.length)];
  }

  void _onPlayer1StateChanged(PlayerState state) {
    if (_isPlayer1Active) {
      _updatePlaybackState();
    }
  }

  void _onPlayer2StateChanged(PlayerState state) {
    if (!_isPlayer1Active) {
      _updatePlaybackState();
    }
  }

  void _onPlayer1PositionChanged(Duration position) {
    if (_isPlayer1Active) {
      _checkForAutoTransition(_player1);
    }
  }

  void _onPlayer2PositionChanged(Duration position) {
    if (!_isPlayer1Active) {
      _checkForAutoTransition(_player2);
    }
  }

  void _checkForAutoTransition(AudioPlayer player) {
    final duration = player.duration;
    final position = player.position;

    if (duration != null && position != null) {
      final remaining = duration - position;
      if (remaining.inSeconds <= 5 &&
          _repeatMode == RepeatMode.one &&
          !_isCrossfading) {
        player.seek(Duration.zero);
        return;
      }
      if (remaining.inSeconds <= 5 && !_isCrossfading && _nextTrack != null) {
        _startCrossfade(_nextTrack!);
      }
    }
  }

  void _updatePlaybackState() {
    final state = _activePlayer.playerState;
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          state.playing ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: const {
          ProcessingState.idle: AudioProcessingState.idle,
          ProcessingState.loading: AudioProcessingState.loading,
          ProcessingState.buffering: AudioProcessingState.buffering,
          ProcessingState.ready: AudioProcessingState.ready,
          ProcessingState.completed: AudioProcessingState.completed,
        }[state.processingState]!,
        playing: state.playing,
        updatePosition: _activePlayer.position,
        bufferedPosition: _activePlayer.bufferedPosition,
        speed: _activePlayer.speed,
        queueIndex: _activePlayer.currentIndex ?? 0,
      ),
    );
  }

  MediaItem _trackToMediaItem(Track track) {
    return MediaItem(
      id: track.id,
      title: track.title,
      artist: track.artist,
      album: track.album,
      duration: track.duration,
      artUri: track.albumArt != null
          ? Uri.dataFromBytes(track.albumArt!)
          : null,
    );
  }

  @override
  Future<void> onTaskRemoved() async {
    await stop();
  }

  @override
  Future<void> onNotificationDeleted() async {
    await stop();
  }
}
