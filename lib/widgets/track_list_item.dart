import 'package:flutter/material.dart';

import '../models/track.dart';

class TrackListItem extends StatelessWidget {
  final Track track;
  final VoidCallback onTap;
  final bool isFavorite;
  final ValueChanged<bool>? onFavoriteChanged;
  final VoidCallback? onMorePressed;

  const TrackListItem({
    super.key,
    required this.track,
    required this.onTap,
    this.isFavorite = false,
    this.onFavoriteChanged,
    this.onMorePressed,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      leading: _buildAlbumArt(),
      title: Text(
        track.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        '${track.artist} • ${track.album}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: Colors.grey[400], fontSize: 12),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onFavoriteChanged != null)
            IconButton(
              icon: Icon(
                isFavorite ? Icons.favorite : Icons.favorite_border,
                color: isFavorite ? const Color(0xFF1DB954) : Colors.grey,
              ),
          if (onMorePressed != null)
              IconButton(
                icon: const Icon(Icons.more_vert, color: Colors.grey),
                onPressed: onMorePressed,
              ),
              onPressed: () => onFavoriteChanged!(!isFavorite),
            ),
          _buildDuration(),
        ],
      ),
      onTap: onTap,
    );
  }

  Widget _buildAlbumArt() {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.grey[800],
        borderRadius: BorderRadius.circular(4),
      ),
      child: track.albumArt != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.memory(
                track.albumArt!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _buildDefaultArt(),
              ),
            )
          : _buildDefaultArt(),
    );
  }

  Widget _buildDefaultArt() {
    return const Icon(
      Icons.music_note,
      color: Colors.grey,
      size: 24,
    );
  }

  Widget _buildDuration() {
    final minutes = track.duration.inMinutes;
    final seconds = track.duration.inSeconds % 60;
    return Text(
      '$minutes:${seconds.toString().padLeft(2, '0')}',
      style: TextStyle(
        color: Colors.grey[500],
        fontSize: 12,
      ),
    );
  }
}
