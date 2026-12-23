import 'dart:math';

import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';

import '../main.dart';
import '../models/track.dart';
import '../services/audio_handler.dart';

class NowPlayingBar extends StatelessWidget {
  const NowPlayingBar({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<MediaItem?>(
      stream: AudioService.currentItem,
      builder: (context, mediaSnapshot) {
        final mediaItem = mediaSnapshot.data;

        return StreamBuilder<PlaybackState>(
          stream: AudioService.playbackState,
          builder: (context, stateSnapshot) {
            final playbackState = stateSnapshot.data;
            final isPlaying = playbackState?.playing ?? false;
            final position = playbackState?.updatePosition ?? Duration.zero;

            if (mediaItem == null) {
              return const SizedBox.shrink();
            }

            return Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildProgressBar(position, mediaItem.duration),
                  _buildControls(context, mediaItem, isPlaying, playbackState),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildProgressBar(Duration position, Duration? duration) {
    final total = duration ?? Duration.zero;
    final progress = total.inMilliseconds > 0
        ? position.inMilliseconds / total.inMilliseconds
        : 0.0;

    return Container(
      height: 3,
      child: LinearProgressIndicator(
        value: progress.clamp(0.0, 1.0),
        backgroundColor: Colors.grey[800],
        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF1DB954)),
      ),
    );
  }

  Widget _buildControls(
    BuildContext context,
    MediaItem mediaItem,
    bool isPlaying,
    PlaybackState? playbackState,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _buildAlbumArt(mediaItem),
          const SizedBox(width: 12),
          Expanded(
            child: _buildTrackInfo(mediaItem),
          ),
          _buildPreviousButton(),
          _buildShuffleButton(context),
          _buildPlayPauseButton(isPlaying),
          _buildSkipButton(),
          _buildRepeatButton(context),
        ],
      ),
    );
  }

  Widget _buildAlbumArt(MediaItem mediaItem) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.grey[800],
        borderRadius: BorderRadius.circular(4),
      ),
      child: mediaItem.artUri != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: _buildArtFromUri(mediaItem.artUri!),
            )
          : _buildDefaultArt(),
    );
  }

  Widget _buildArtFromUri(Uri artUri) {
    if (artUri.scheme == 'data') {
      try {
        final dataUri = artUri.toString();
        final base64Str = dataUri.split(',').last;
        final bytes = _decodeBase64(base64Str);
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildDefaultArt(),
        );
      } catch (e) {
        return _buildDefaultArt();
      }
    }
    return Image.network(
      artUri.toString(),
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _buildDefaultArt(),
    );
  }

  List<int> _decodeBase64(String str) {
    final bytes = <int>[];
    for (var i = 0; i < str.length; i += 4) {
      final chunk = str.substring(i, min(i + 4, str.length));
      bytes.addAll(_base64Decode(chunk));
    }
    return bytes;
  }

  List<int> _base64Decode(String str) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
    final result = <int>[];
    var buffer = 0;
    var bits = 0;
    for (final c in str.split('')) {
      if (c == '=') break;
      buffer = (buffer << 6) | chars.indexOf(c);
      bits += 6;
      if (bits >= 8) {
        bits -= 8;
        result.add((buffer >> bits) & 0xFF);
      }
    }
    return result;
  }

  Widget _buildDefaultArt() {
    return const Icon(
      Icons.music_note,
      color: Colors.grey,
      size: 24,
    );
  }

  Widget _buildTrackInfo(MediaItem mediaItem) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          mediaItem.title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          mediaItem.artist ?? 'Unknown Artist',
          style: TextStyle(
            color: Colors.grey[400],
            fontSize: 12,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildPreviousButton() {
    return IconButton(
      icon: const Icon(Icons.skip_previous, size: 28),
      onPressed: () => audioHandler.skipToPrevious(),
    );
  }

  Widget _buildShuffleButton(BuildContext context) {
    final handler = audioHandler as MusicAudioHandler;
    return IconButton(
      icon: Icon(
        Icons.shuffle,
        color: handler.shuffleEnabled
            ? const Color(0xFF1DB954)
            : Colors.grey,
      ),
      onPressed: () => handler.toggleShuffle(),
    );
  }

  Widget _buildRepeatButton(BuildContext context) {
    final handler = audioHandler as MusicAudioHandler;
    final mode = handler.repeatMode;
    final icon = mode == RepeatMode.one ? Icons.repeat_one : Icons.repeat;
    return IconButton(
      icon: Icon(
        icon,
        color: mode == RepeatMode.off ? Colors.grey : const Color(0xFF1DB954),
      ),
      onPressed: () {
        final next = mode == RepeatMode.off
            ? RepeatMode.all
            : mode == RepeatMode.all
                ? RepeatMode.one
                : RepeatMode.off;
        handler.setRepeatMode(next);
      },
    );
  }

  Widget _buildPlayPauseButton(bool isPlaying) {
    return IconButton(
      icon: Icon(
        isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
        size: 48,
        color: const Color(0xFF1DB954),
      ),
      onPressed: () {
        if (isPlaying) {
          audioHandler.pause();
        } else {
          audioHandler.play();
        }
      },
    );
  }

  Widget _buildSkipButton() {
    return IconButton(
      icon: const Icon(
        Icons.skip_next,
        size: 28,
      ),
      onPressed: () => audioHandler.skipToNext(),
    );
  }
}
