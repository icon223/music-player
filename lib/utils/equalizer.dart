import 'package:flutter/foundation.dart';

class EqualizerSettings {
  final List<double> bands;

  EqualizerSettings({
    required this.bands,
  });

  factory EqualizerSettings.flat() {
    return EqualizerSettings(bands: List.filled(5, 0.0));
  }

  factory EqualizerSettings.rock() {
    return EqualizerSettings(bands: [4.0, 2.0, -1.0, 2.0, 4.0]);
  }

  factory EqualizerSettings.pop() {
    return EqualizerSettings(bands: [-1.0, 2.0, 4.0, 2.0, -1.0]);
  }

  factory EqualizerSettings.jazz() {
    return EqualizerSettings(bands: [3.0, 1.0, -1.0, 1.0, 3.0]);
  }

  factory EqualizerSettings.classical() {
    return EqualizerSettings(bands: [3.0, 1.0, -1.0, 1.0, 3.0]);
  }

  factory EqualizerSettings.bassBoost() {
    return EqualizerSettings(bands: [5.0, 3.0, 0.0, 0.0, 0.0]);
  }

  factory EqualizerSettings.trebleBoost() {
    return EqualizerSettings(bands: [0.0, 0.0, 0.0, 3.0, 5.0]);
  }

  EqualizerSettings copyWith({List<double>? bands}) {
    return EqualizerSettings(bands: bands ?? this.bands);
  }
}

class AudioEffectsController extends ChangeNotifier {
  EqualizerSettings _equalizer = EqualizerSettings.flat();
  double _playbackSpeed = 1.0;
  bool _loudnessEnhancer = false;

  EqualizerSettings get equalizer => _equalizer;
  double get playbackSpeed => _playbackSpeed;
  bool get loudnessEnhancer => _loudnessEnhancer;

  void setEqualizer(EqualizerSettings settings) {
    _equalizer = settings;
    notifyListeners();
  }

  void setPlaybackSpeed(double speed) {
    _playbackSpeed = speed.clamp(0.5, 2.0);
    notifyListeners();
  }

  void setLoudnessEnhancer(bool enabled) {
    _loudnessEnhancer = enabled;
    notifyListeners();
  }

  void reset() {
    _equalizer = EqualizerSettings.flat();
    _playbackSpeed = 1.0;
    _loudnessEnhancer = false;
    notifyListeners();
  }
}
