import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  final Set<String> _favoriteIds = {};
  final Map<String, List<String>> _playlists = {};
  SharedPreferences? _preferences;

  List<Track> get tracks => _tracks;
  bool get isScanning => _isScanning;
  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);
  Map<String, List<String>> get playlists => _playlists;

  TrackLibrary() {
    _restore();
  }

  Future<void> _restore() async {
    _preferences = await SharedPreferences.getInstance();
    _favoriteIds.addAll(
      _preferences?.getStringList('favorite_track_ids') ?? const <String>[],
    );
    final playlistNames =
        _preferences?.getStringList('playlist_names') ?? const <String>[];
    for (final name in playlistNames) {
      _playlists[name] =
          _preferences?.getStringList('playlist_$name')?.toList() ??
              <String>[];
    }
    notifyListeners();
  }

  Future<void> _save() async {
    _preferences ??= await SharedPreferences.getInstance();
    await _preferences!.setStringList(
      'favorite_track_ids',
      _favoriteIds.toList(),
    );
    await _preferences!.setStringList(
      'playlist_names',
      _playlists.keys.toList(),
    );
    for (final entry in _playlists.entries) {
      await _preferences!.setStringList(
        'playlist_${entry.key}',
        entry.value,
      );
    }
  }

  bool isFavorite(String trackId) => _favoriteIds.contains(trackId);

  Future<void> toggleFavorite(String trackId) async {
    if (_favoriteIds.contains(trackId)) {
      _favoriteIds.remove(trackId);
    } else {
      _favoriteIds.add(trackId);
    }
    notifyListeners();
    await _save();
  }

  List<Track> get favoriteTracks =>
      _tracks.where((track) => _favoriteIds.contains(track.id)).toList();

  Future<void> createPlaylist(String name, [List<Track>? initialTracks]) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || _playlists.containsKey(trimmed)) return;
    _playlists[trimmed] =
        initialTracks?.map((track) => track.id).toList() ?? <String>[];
    notifyListeners();
    await _save();
  }

  Future<void> deletePlaylist(String name) async {
    _playlists.remove(name);
    await _preferences?.remove('playlist_$name');
    notifyListeners();
    await _save();
  }

  Future<void> renamePlaylist(String oldName, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty || _playlists.containsKey(trimmed)) return;
    final trackIds = _playlists.remove(oldName) ?? <String>[];
    await _preferences?.remove('playlist_$oldName');
    _playlists[trimmed] = trackIds;
    notifyListeners();
    await _save();
  }

  Future<void> addTrackToPlaylist(String name, String trackId) async {
    final trackIds = _playlists[name];
    if (trackIds == null || trackIds.contains(trackId)) return;
    trackIds.add(trackId);
    notifyListeners();
    await _save();
  }

  Future<void> removeTrackFromPlaylist(String name, String trackId) async {
    _playlists[name]?.remove(trackId);
    notifyListeners();
    await _save();
  }

  List<Track> tracksForPlaylist(String name) {
    final trackIds = _playlists[name] ?? const <String>[];
    final byId = {for (final track in _tracks) track.id: track};
    return trackIds
        .map((trackId) => byId[trackId])
        .whereType<Track>()
        .toList();
  }

  Future<void> scanLibrary() async {
    _isScanning = true;
    notifyListeners();
    try {
      final scanner = TrackScanner();
      _tracks = await scanner.scanDeviceMusic();
    } catch (_) {
      _tracks = [];
    } finally {
      _isScanning = false;
      notifyListeners();
    }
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
  SharedPreferences? _preferences;

  bool get isEnabled => _isEnabled;
  bool get isTransitioning => _isTransitioning;
  String get djMessage => _djMessage;
  DJController() {
    _restore();
  }

  Future<void> _restore() async {
    _preferences = await SharedPreferences.getInstance();
    _isEnabled = _preferences?.getBool('dj_enabled') ?? false;
    notifyListeners();
  }

  void toggle() {
    _isEnabled = !_isEnabled;
    _save();
    notifyListeners();
  }

  void setEnabled(bool enabled) {
    _isEnabled = enabled;
    _save();
    notifyListeners();
  }

  Future<void> _save() async {
    _preferences ??= await SharedPreferences.getInstance();
    await _preferences!.setBool('dj_enabled', _isEnabled);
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
