import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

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

  TTSService({VoiceboxClient? voiceboxClient})
      : _voiceboxClient = voiceboxClient ?? VoiceboxClient(),
        _flutterTts = FlutterTts() {
    _initFlutterTts();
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

  Future<void> setVoiceboxUrl(String url) async {
    _voiceboxClient.baseUrl = url;
    await checkVoiceboxConnection();
  }

  Future<void> setVoiceboxProfile({String? id, String? name}) async {
    _voiceboxProfileId = id;
    _voiceboxProfileName = name;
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
      notifyListeners();
    }
  }

  void useFlutterTts() {
    _currentProvider = TTSProvider.flutterTts;
    notifyListeners();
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

    try {
      await _flutterTts.setVolume(0.0);
      await Future.delayed(const Duration(milliseconds: 100));
      await _flutterTts.setVolume(1.0);
    } catch (e) {
      print('Error playing Voicebox audio: $e');
    }
  }

  Future<void> stop() async {
    await _flutterTts.stop();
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
  Future<void> dispose() async {
    await _flutterTts.stop();
    await _voiceboxClient.dispose();
    super.dispose();
  }
}
