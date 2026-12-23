import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  SharedPreferences? _preferences;

  AudioEffectsController() {
    _restore();
  }

  Future<void> _restore() async {
    _preferences = await SharedPreferences.getInstance();
    _playbackSpeed = _preferences?.getDouble('playback_speed') ?? 1.0;
    _loudnessEnhancer =
        _preferences?.getBool('loudness_enhancer') ?? false;
    final preset = _preferences?.getString('equalizer_preset') ?? 'Flat';
    _equalizer = switch (preset) {
      'Rock' => EqualizerSettings.rock(),
      'Pop' => EqualizerSettings.pop(),
      'Jazz' => EqualizerSettings.jazz(),
      'Classical' => EqualizerSettings.classical(),
      'Bass Boost' => EqualizerSettings.bassBoost(),
      'Treble Boost' => EqualizerSettings.trebleBoost(),
      _ => EqualizerSettings.flat(),
    };
    notifyListeners();
  }

  EqualizerSettings get equalizer => _equalizer;
  double get playbackSpeed => _playbackSpeed;
  bool get loudnessEnhancer => _loudnessEnhancer;

  void setEqualizer(EqualizerSettings settings) {
    _equalizer = settings;
    _savePreset(settings);
    notifyListeners();
  }

  Future<void> _savePreset(EqualizerSettings settings) async {
    _preferences ??= await SharedPreferences.getInstance();
    String preset = 'Flat';
    if (settings.bands.join(',') == EqualizerSettings.rock().bands.join(',')) {
      preset = 'Rock';
    } else if (settings.bands.join(',') ==
        EqualizerSettings.pop().bands.join(',')) {
      preset = 'Pop';
    } else if (settings.bands.join(',') ==
        EqualizerSettings.bassBoost().bands.join(',')) {
      preset = 'Bass Boost';
    } else if (settings.bands.join(',') ==
        EqualizerSettings.trebleBoost().bands.join(',')) {
      preset = 'Treble Boost';
    }
    await _preferences!.setString('equalizer_preset', preset);
  }

  void setPlaybackSpeed(double speed) {
    _playbackSpeed = speed.clamp(0.5, 2.0);
    _save();
    notifyListeners();
  }

  void setLoudnessEnhancer(bool enabled) {
    _loudnessEnhancer = enabled;
    _save();
    notifyListeners();
  }

  Future<void> _save() async {
    _preferences ??= await SharedPreferences.getInstance();
    await _preferences!.setDouble('playback_speed', _playbackSpeed);
    await _preferences!.setBool('loudness_enhancer', _loudnessEnhancer);
  }

  void reset() {
    _equalizer = EqualizerSettings.flat();
    _playbackSpeed = 1.0;
    _loudnessEnhancer = false;
    notifyListeners();
  }
}
