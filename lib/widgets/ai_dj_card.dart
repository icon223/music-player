import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../services/audio_handler.dart';
import '../services/tts_service.dart';
import '../models/track.dart';

class AiDjCard extends StatelessWidget {
  const AiDjCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer3<DJController, TrackLibrary, TTSService>(
      builder: (context, djController, trackLibrary, ttsService, child) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: djController.isEnabled
                  ? [
                      const Color(0xFF1DB954).withOpacity(0.3),
                      const Color(0xFF191414),
                    ]
                  : [
                      Colors.grey[800]!,
                      const Color(0xFF191414),
                    ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: djController.isEnabled
                  ? const Color(0xFF1DB954)
                  : Colors.grey[700]!,
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        color: djController.isEnabled
                            ? const Color(0xFF1DB954)
                            : Colors.grey,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'AI DJ',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: djController.isEnabled
                              ? const Color(0xFF1DB954)
                              : Colors.white,
                        ),
                      ),
                    ],
                  ),
                  Switch(
                    value: djController.isEnabled,
                    onChanged: (value) {
                      djController.setEnabled(value);
                      if (value) {
                        _startDjMode(context, trackLibrary.tracks);
                      }
                    },
                    activeColor: const Color(0xFF1DB954),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (djController.isEnabled) ...[
                _buildDjMessage(djController, ttsService),
                const SizedBox(height: 12),
                _buildDjControls(context),
              ] else ...[
                Text(
                  'Enable AI DJ for automatic transitions and curated mixes',
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 14,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildDjMessage(DJController djController, TTSService ttsService) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          if (djController.isTransitioning)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFF1DB954),
              ),
            )
          else
            const Icon(
              Icons.mic,
              size: 16,
              color: Color(0xFF1DB954),
            ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  djController.djMessage.isNotEmpty
                      ? djController.djMessage
                      : 'AI DJ is mixing your tracks...',
                  style: TextStyle(
                    color: Colors.grey[300],
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Voice: ${ttsService.currentProvider == TTSProvider.voicebox ? "Voicebox (AI)" : "Local TTS"}',
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDjControls(BuildContext context) {
    return Row(
      children: [
        _buildControlButton(
          icon: Icons.skip_previous,
          onPressed: () => audioHandler.skipToPrevious(),
        ),
        const SizedBox(width: 8),
        _buildControlButton(
          icon: Icons.skip_next,
          onPressed: () => audioHandler.skipToNext(),
        ),
        const SizedBox(width: 8),
        _buildControlButton(
          icon: Icons.stop,
          onPressed: () {
            final djController = context.read<DJController>();
            djController.setEnabled(false);
            audioHandler.stop();
          },
        ),
      ],
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: Colors.black.withOpacity(0.3),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(
            icon,
            size: 20,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  void _startDjMode(BuildContext context, List<Track> tracks) {
    if (tracks.isEmpty) return;

    final djController = context.read<DJController>();
    djController.setDjMessage('Starting your DJ session...');

    final handler = audioHandler as MusicAudioHandler;
    handler.enableDjMode(true);
    handler.setQueue(tracks);
    handler.playTrack(tracks.first);

    djController.setDjMessage('Now playing: ${tracks.first.title} by ${tracks.first.artist}');
  }
}
