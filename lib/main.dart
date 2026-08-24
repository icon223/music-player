import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:provider/provider.dart';

import 'models/track.dart';
import 'services/audio_handler.dart';
import 'services/track_scanner.dart';
import 'services/tts_service.dart';
import 'screens/home_screen.dart';
import 'utils/equalizer.dart';

late AudioHandler audioHandler;
late TTSService ttsService;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  ttsService = TTSService();
  await ttsService.checkVoiceboxConnection();

  audioHandler = await AudioService.init(
    builder: () => MusicAudioHandler(ttsService: ttsService),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.musicdj.audio',
      androidNotificationChannelName: 'Music DJ Playback',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      artDownloadEnabled: true,
      androidNotificationIcon: 'mipmap/ic_launcher',
      preloadArtwork: true,
    ),
  );

  runApp(const MusicDJApp());
}

class MusicDJApp extends StatelessWidget {
  const MusicDJApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TrackLibrary()),
        ChangeNotifierProvider(create: (_) => DJController()),
        ChangeNotifierProvider(create: (_) => AudioEffectsController()),
        ChangeNotifierProvider.value(value: ttsService),
      ],
      child: MaterialApp(
        title: 'Music DJ',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF121212),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF1DB954),
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}

class TrackLibrary extends ChangeNotifier {
  List<Track> _tracks = [];
  bool _isScanning = false;

  List<Track> get tracks => _tracks;
  bool get isScanning => _isScanning;

  Future<void> scanLibrary() async {
    _isScanning = true;
    notifyListeners();

    final scanner = TrackScanner();
    _tracks = await scanner.scanDeviceMusic();

    _isScanning = false;
    notifyListeners();
  }

  void addTracks(List<Track> newTracks) {
    _tracks.addAll(newTracks);
    notifyListeners();
  }
}

class DJController extends ChangeNotifier {
  bool _isEnabled = false;
  bool _isTransitioning = false;
  String _djMessage = '';

  bool get isEnabled => _isEnabled;
  bool get isTransitioning => _isTransitioning;
  String get djMessage => _djMessage;

  void toggle() {
    _isEnabled = !_isEnabled;
    notifyListeners();
  }

  void setEnabled(bool enabled) {
    _isEnabled = enabled;
    notifyListeners();
  }

  void setTransitioning(bool transitioning) {
    _isTransitioning = transitioning;
    notifyListeners();
  }

  void setDjMessage(String message) {
    _djMessage = message;
    notifyListeners();
  }
}
