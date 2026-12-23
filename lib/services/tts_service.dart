import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:just_audio/just_audio.dart';

import 'voicebox_client.dart';

enum TTSProvider { voicebox, flutterTts }

class TTSService extends ChangeNotifier {
  final VoiceboxClient _voiceboxClient;
  final FlutterTts _flutterTts;

  TTSProvider _currentProvider = TTSProvider.flutterTts;
  bool _isVoiceboxConnected = false;
  bool _isSpeaking = false;
  String? _voiceboxProfileId;
  String? _voiceboxProfileName;
  final AudioPlayer _voicePlayer = AudioPlayer();
  SharedPreferences? _preferences;

  TTSService({VoiceboxClient? voiceboxClient})
      : _voiceboxClient = voiceboxClient ?? VoiceboxClient(),
        _flutterTts = FlutterTts() {
    _initFlutterTts();
    _restoreSettings();
  }

  TTSProvider get currentProvider => _currentProvider;
  bool get isVoiceboxConnected => _isVoiceboxConnected;
  bool get isSpeaking => _isSpeaking;
  String? get voiceboxProfileId => _voiceboxProfileId;
  String? get voiceboxProfileName => _voiceboxProfileName;
  VoiceboxClient get voiceboxClient => _voiceboxClient;

  void _initFlutterTts() {
    _flutterTts.setLanguage('en-US');
    _flutterTts.setSpeechRate(0.5);
    _flutterTts.setVolume(1.0);
    _flutterTts.setPitch(1.0);

    _flutterTts.setCompletionHandler(() {
      _isSpeaking = false;
      _speakingCompleter?.complete();
      _speakingCompleter = null;
      notifyListeners();
    });

    _flutterTts.setErrorHandler((msg) {
      _isSpeaking = false;
      _speakingCompleter?.completeError(msg);
      _speakingCompleter = null;
      notifyListeners();
    });
  }

  Future<void> _restoreSettings() async {
    _preferences = await SharedPreferences.getInstance();
    final url = _preferences?.getString('voicebox_url');
    if (url != null && url.isNotEmpty) {
      _voiceboxClient.baseUrl = url;
    }
    _voiceboxProfileId = _preferences?.getString('voicebox_profile_id');
    _voiceboxProfileName = _preferences?.getString('voicebox_profile_name');
    final provider = _preferences?.getString('tts_provider');
    if (provider == 'voicebox') {
      _currentProvider = TTSProvider.voicebox;
    }
    await checkVoiceboxConnection();
  }

  Future<void> setVoiceboxUrl(String url) async {
    _voiceboxClient.baseUrl = url;
    _preferences ??= await SharedPreferences.getInstance();
    await _preferences!.setString('voicebox_url', url);
    await checkVoiceboxConnection();
  }

  Future<void> setVoiceboxProfile({String? id, String? name}) async {
    _voiceboxProfileId = id;
    _voiceboxProfileName = name;
    _preferences ??= await SharedPreferences.getInstance();
    await _preferences!.setString('voicebox_profile_id', id ?? '');
    await _preferences!.setString('voicebox_profile_name', name ?? '');
    notifyListeners();
  }

  Future<bool> checkVoiceboxConnection() async {
    _isVoiceboxConnected = await _voiceboxClient.checkConnection();
    if (_isVoiceboxConnected && _currentProvider == TTSProvider.flutterTts) {
      _currentProvider = TTSProvider.voicebox;
    }
    notifyListeners();
    return _isVoiceboxConnected;
  }

  void useVoicebox() {
    if (_isVoiceboxConnected) {
      _currentProvider = TTSProvider.voicebox;
      _saveProvider();
      notifyListeners();
    }
  }

  void useFlutterTts() {
    _currentProvider = TTSProvider.flutterTts;
    _saveProvider();
    notifyListeners();
  }

  Future<void> _saveProvider() async {
    _preferences ??= await SharedPreferences.getInstance();
    await _preferences!.setString(
      'tts_provider',
      _currentProvider == TTSProvider.voicebox ? 'voicebox' : 'flutter_tts',
    );
  }

  Future<void> speak(String text) async {
    if (text.isEmpty) return;

    _isSpeaking = true;
    notifyListeners();

    try {
      if (_currentProvider == TTSProvider.voicebox && _isVoiceboxConnected) {
        await _speakWithVoicebox(text);
      } else {
        await _speakWithFlutterTts(text);
      }
    } catch (e) {
      print('TTS Error: $e');
      if (_currentProvider == TTSProvider.voicebox) {
        print('Falling back to flutter_tts');
        await _speakWithFlutterTts(text);
      } else {
        _isSpeaking = false;
        notifyListeners();
      }
    }
  }

  Future<void> _speakWithVoicebox(String text) async {
    final audioBytes = await _voiceboxClient.speak(
      text: text,
      profileId: _voiceboxProfileId,
      profileName: _voiceboxProfileName,
      clientId: 'music-dj',
    );

    await _playAudioBytes(audioBytes);
    _isSpeaking = false;
    _speakingCompleter?.complete();
    _speakingCompleter = null;
    notifyListeners();
  }

  Future<void> _speakWithFlutterTts(String text) async {
    await _flutterTts.speak(text);
  }

  Future<void> _playAudioBytes(List<int> bytes) async {
    final tempDir = await getTemporaryDirectory();
    final tempFile = File(p.join(tempDir.path, 'voicebox_output.wav'));
    await tempFile.writeAsBytes(bytes);
    await _voicePlayer.setFilePath(tempFile.path);
    await _voicePlayer.setVolume(1.0);
    await _voicePlayer.play();
    await _voicePlayer.processingStateStream
        .firstWhere((state) => state == ProcessingState.completed);
  }

  Future<void> stop() async {
    await _flutterTts.stop();
    await _voicePlayer.stop();
    _isSpeaking = false;
    _speakingCompleter?.complete();
    _speakingCompleter = null;
    notifyListeners();
  }

  Completer<void>? _speakingCompleter;

  Future<void> waitForCompletion() async {
    if (!_isSpeaking) return;
    _speakingCompleter = Completer<void>();
    await _speakingCompleter!.future;
  }

  Future<void> pause() async {
    await _flutterTts.pause();
  }

  Future<void> resume() async {
    await _flutterTts.resume();
  }

  Future<List<VoiceboxProfile>> getVoiceboxProfiles() async {
    if (!_isVoiceboxConnected) return [];
    return await _voiceboxClient.getProfiles();
  }

  @override
  void dispose() {
    _flutterTts.stop();
    _voicePlayer.dispose();
    _voiceboxClient.dispose();
    super.dispose();
  }
}
