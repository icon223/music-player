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
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _sortBy = 'Title';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TrackLibrary>().scanLibrary();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
        final favoriteTracks = library.favoriteTracks;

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
                title: 'Favorites',
                subtitle: '${favoriteTracks.length} favorites',
                icon: Icons.favorite,
                color: Colors.purple,
                onTap: () => _navigateToLibrary(favoriteTracks),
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
            _buildSearchAndSort(),
            const SizedBox(height: 12),
            _buildPlaylistSection(library),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showGroupedLibrary(library, 'Artists'),
                    icon: const Icon(Icons.person),
                    label: const Text('Artists'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showGroupedLibrary(library, 'Albums'),
                    icon: const Icon(Icons.album),
                    label: const Text('Albums'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Your Local Library',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ..._filteredTracks(library).take(50).map((track) => TrackListItem(
                  track: track,
                  isFavorite: library.isFavorite(track.id),
                  onFavoriteChanged: (_) => library.toggleFavorite(track.id),
                  onMorePressed: () => _showTrackActions(library, track),
                  onTap: () => _playTrack(library.tracks, track),
                )),
          ],
        );
      },
    );
  }

  Widget _buildSearchAndSort() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              hintText: 'Search songs, artists, or albums',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: const Color(0xFF1E1E1E),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        PopupMenuButton<String>(
          onSelected: (value) => setState(() => _sortBy = value),
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'Title', child: Text('Title')),
            PopupMenuItem(value: 'Artist', child: Text('Artist')),
            PopupMenuItem(value: 'Album', child: Text('Album')),
            PopupMenuItem(value: 'Duration', child: Text('Duration')),
          ],
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.sort, size: 20),
                const SizedBox(width: 6),
                Text(_sortBy),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Track> _filteredTracks(TrackLibrary library) {
    final query = _searchQuery.trim().toLowerCase();
    final tracks = library.tracks.where((track) {
      if (query.isEmpty) return true;
      return track.title.toLowerCase().contains(query) ||
          track.artist.toLowerCase().contains(query) ||
          track.album.toLowerCase().contains(query);
    }).toList();

    tracks.sort((a, b) {
      switch (_sortBy) {
        case 'Artist':
          return a.artist.compareTo(b.artist);
        case 'Album':
          return a.album.compareTo(b.album);
        case 'Duration':
          return b.duration.compareTo(a.duration);
        default:
          return a.title.compareTo(b.title);
      }
    });
    return tracks;
  }

  void _showGroupedLibrary(TrackLibrary library, String groupBy) {
    final groups = <String, List<Track>>{};
    for (final track in library.tracks) {
      final key = groupBy == 'Artists' ? track.artist : track.album;
      groups.putIfAbsent(key, () => <Track>[]).add(track);
    }

    showModalBottomSheet<void>(
      context: context,
      builder: (context) => ListView(
        padding: const EdgeInsets.all(16),
        children: groups.entries.map((entry) {
          return ListTile(
            leading: Icon(
              groupBy == 'Artists' ? Icons.person : Icons.album,
            ),
            title: Text(entry.key),
            subtitle: Text('${entry.value.length} tracks'),
            onTap: () {
              Navigator.pop(context);
              _navigateToLibrary(entry.value);
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildPlaylistSection(TrackLibrary library) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _showCreatePlaylistDialog(library),
            icon: const Icon(Icons.playlist_add),
            label: const Text('New Playlist'),
          ),
        ),
        if (library.playlists.isNotEmpty) ...[
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _showPlaylists(library),
              icon: const Icon(Icons.queue_music),
              label: Text('${library.playlists.length} Playlists'),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _showCreatePlaylistDialog(TrackLibrary library) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create playlist'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Playlist name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (name != null) {
      await library.createPlaylist(name);
    }
  }

  void _showPlaylists(TrackLibrary library) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => Consumer<TrackLibrary>(
        builder: (context, library, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: library.playlists.keys.map((name) {
            final tracks = library.tracksForPlaylist(name);
            return ListTile(
              leading: const Icon(Icons.queue_music),
              title: Text(name),
              subtitle: Text('${tracks.length} tracks'),
              onTap: () {
                Navigator.pop(context);
                _navigateToLibrary(tracks);
              },
              trailing: PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'delete') {
                  await library.deletePlaylist(name);
                  } else if (value == 'rename') {
                  await _showRenamePlaylistDialog(library, name);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'rename', child: Text('Rename')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _showRenamePlaylistDialog(
    TrackLibrary library,
    String oldName,
  ) async {
    final controller = TextEditingController(text: oldName);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename playlist'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Rename'),
          ),
        ],
      ),
    );
    if (name != null) await library.renamePlaylist(oldName, name);
  }

  void _showTrackActions(TrackLibrary library, Track track) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                library.isFavorite(track.id)
                    ? Icons.favorite
                    : Icons.favorite_border,
              ),
              title: Text(
                library.isFavorite(track.id)
                    ? 'Remove from favorites'
                    : 'Add to favorites',
              ),
              onTap: () async {
                Navigator.pop(context);
                await library.toggleFavorite(track.id);
              },
            ),
            if (library.playlists.isEmpty)
              ListTile(
                leading: const Icon(Icons.playlist_add),
                title: const Text('Create playlist'),
                onTap: () async {
                  Navigator.pop(context);
                  await _showCreatePlaylistDialog(library);
                },
              )
            else
              ...library.playlists.keys.map(
                (name) => ListTile(
                  leading: const Icon(Icons.queue_music),
                  title: Text('Add to $name'),
                  onTap: () async {
                    Navigator.pop(context);
                    await library.addTrackToPlaylist(name, track.id);
                  },
                ),
              ),
          ],
        ),
      ),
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
    final library = context.watch<TrackLibrary>();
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
            isFavorite: library.isFavorite(track.id),
            onFavoriteChanged: (_) => library.toggleFavorite(track.id),
            onMorePressed: () => _showTrackActions(context, library, track),
            onTap: () => _playTrack(context, tracks, index),
          );
        },
      ),
    );
  }

  void _showTrackActions(
    BuildContext context,
    TrackLibrary library,
    Track track,
  ) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                library.isFavorite(track.id)
                    ? Icons.favorite
                    : Icons.favorite_border,
              ),
              title: Text(
                library.isFavorite(track.id)
                    ? 'Remove from favorites'
                    : 'Add to favorites',
              ),
              onTap: () async {
                Navigator.pop(sheetContext);
                await library.toggleFavorite(track.id);
              },
            ),
            ...library.playlists.keys.map(
              (name) => ListTile(
                leading: const Icon(Icons.queue_music),
                title: Text('Add to $name'),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  await library.addTrackToPlaylist(name, track.id);
                },
              ),
            ),
          ],
        ),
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
