import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../models/track.dart';
import '../services/audio_handler.dart';
import '../widgets/now_playing_bar.dart';
import '../widgets/track_list_item.dart';
import '../widgets/ai_dj_card.dart';
import '../widgets/playlist_card.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TrackLibrary>().scanLibrary();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _buildContent(),
            ),
            const NowPlayingBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _getGreeting(),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
              ),
              IconButton(
                icon: const Icon(Icons.settings),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SettingsScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildQuickAccessGrid(),
        ],
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 18) return 'Good Afternoon';
    return 'Good Evening';
  }

  Widget _buildQuickAccessGrid() {
    return Consumer<TrackLibrary>(
      builder: (context, library, child) {
        final trackCount = library.tracks.length;
        final recentTracks = library.tracks.take(6).toList();

        return Row(
          children: [
            Expanded(
              child: PlaylistCard(
                title: 'Local Library',
                subtitle: '$trackCount tracks',
                icon: Icons.library_music,
                onTap: () => _navigateToLibrary(library.tracks),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PlaylistCard(
                title: 'Liked Songs',
                subtitle: 'Your favorites',
                icon: Icons.favorite,
                color: Colors.purple,
                onTap: () => _navigateToLibrary(recentTracks),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildContent() {
    return Consumer2<TrackLibrary, DJController>(
      builder: (context, library, djController, child) {
        if (library.isScanning) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: Color(0xFF1DB954)),
                SizedBox(height: 16),
                Text('Scanning your music library...'),
              ],
            ),
          );
        }

        if (library.tracks.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.music_note,
                  size: 64,
                  color: Colors.grey[600],
                ),
                const SizedBox(height: 16),
                Text(
                  'No music found',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  'Add music files to your device to get started',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey[400],
                      ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () => library.scanLibrary(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Scan Again'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1DB954),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            const AiDjCard(),
            const SizedBox(height: 24),
            Text(
              'Your Local Library',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ...library.tracks.take(50).map((track) => TrackListItem(
                  track: track,
                  onTap: () => _playTrack(library.tracks, track),
                )),
          ],
        );
      },
    );
  }

  void _playTrack(List<Track> queue, Track track) async {
    final handler = audioHandler as MusicAudioHandler;
    await handler.setQueue(queue, startIndex: queue.indexOf(track));
    await handler.playTrack(track);
  }

  void _navigateToLibrary(List<Track> tracks) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LibraryScreen(tracks: tracks),
      ),
    );
  }
}

class LibraryScreen extends StatelessWidget {
  final List<Track> tracks;

  const LibraryScreen({super.key, required this.tracks});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Library'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.only(bottom: 100),
        itemCount: tracks.length,
        itemBuilder: (context, index) {
          final track = tracks[index];
          return TrackListItem(
            track: track,
            onTap: () => _playTrack(context, tracks, index),
          );
        },
      ),
    );
  }

  void _playTrack(BuildContext context, List<Track> queue, int index) async {
    final handler = audioHandler as MusicAudioHandler;
    await handler.setQueue(queue, startIndex: index);
    await handler.playTrack(queue[index]);
    Navigator.pop(context);
  }
}
