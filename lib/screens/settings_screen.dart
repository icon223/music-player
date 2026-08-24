import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../services/tts_service.dart';
import '../services/voicebox_client.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _urlController = TextEditingController();
  bool _isConnecting = false;
  List<VoiceboxProfile> _profiles = [];
  String? _selectedProfileId;

  @override
  void initState() {
    super.initState();
    final ttsService = context.read<TTSService>();
    _urlController.text = ttsService.voiceboxClient.baseUrl;
    _selectedProfileId = ttsService.voiceboxProfileId;
    _loadProfiles();
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _loadProfiles() async {
    final ttsService = context.read<TTSService>();
    if (ttsService.isVoiceboxConnected) {
      try {
        final profiles = await ttsService.getVoiceboxProfiles();
        setState(() {
          _profiles = profiles;
        });
      } catch (e) {
        print('Failed to load profiles: $e');
      }
    }
  }

  Future<void> _testConnection() async {
    setState(() {
      _isConnecting = true;
    });

    final ttsService = context.read<TTSService>();
    await ttsService.setVoiceboxUrl(_urlController.text);

    if (mounted) {
      setState(() {
        _isConnecting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ttsService.isVoiceboxConnected
                ? 'Connected to Voicebox!'
                : 'Failed to connect to Voicebox',
          ),
          backgroundColor: ttsService.isVoiceboxConnected
              ? const Color(0xFF1DB954)
              : Colors.red,
        ),
      );

      if (ttsService.isVoiceboxConnected) {
        await _loadProfiles();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Consumer<TTSService>(
        builder: (context, ttsService, child) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildVoiceboxSection(ttsService),
              const SizedBox(height: 24),
              _buildTtsProviderSection(ttsService),
              if (ttsService.isVoiceboxConnected && _profiles.isNotEmpty) ...[
                const SizedBox(height: 24),
                _buildProfileSection(ttsService),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildVoiceboxSection(TTSService ttsService) {
    return Card(
      color: const Color(0xFF1E1E1E),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.mic,
                  color: Color(0xFF1DB954),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Voicebox Connection',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: ttsService.isVoiceboxConnected
                        ? const Color(0xFF1DB954).withOpacity(0.2)
                        : Colors.grey.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    ttsService.isVoiceboxConnected ? 'Connected' : 'Disconnected',
                    style: TextStyle(
                      color: ttsService.isVoiceboxConnected
                          ? const Color(0xFF1DB954)
                          : Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Connect to Voicebox running on your computer to use AI-powered voice cloning for DJ transitions.',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _urlController,
                    decoration: InputDecoration(
                      hintText: 'http://127.0.0.1:17493',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isConnecting ? null : _testConnection,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1DB954),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  child: _isConnecting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Connect'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Make sure Voicebox is running on your computer and accessible from this device.',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTtsProviderSection(TTSService ttsService) {
    return Card(
      color: const Color(0xFF1E1E1E),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'TTS Provider',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildProviderOption(
              title: 'Voicebox (AI Voice Cloning)',
              subtitle: 'Use AI-powered voice cloning from your computer',
              icon: Icons.auto_awesome,
              isSelected: ttsService.currentProvider == TTSProvider.voicebox,
              isEnabled: ttsService.isVoiceboxConnected,
              onTap: () {
                ttsService.useVoicebox();
              },
            ),
            const SizedBox(height: 8),
            _buildProviderOption(
              title: 'Local TTS (Flutter)',
              subtitle: 'Use device built-in text-to-speech',
              icon: Icons.phone_android,
              isSelected: ttsService.currentProvider == TTSProvider.flutterTts,
              isEnabled: true,
              onTap: () {
                ttsService.useFlutterTts();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProviderOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required bool isEnabled,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isSelected
          ? const Color(0xFF1DB954).withOpacity(0.1)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: isEnabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF1DB954)
                  : Colors.grey[700]!,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: isSelected
                    ? const Color(0xFF1DB954)
                    : isEnabled
                        ? Colors.white
                        : Colors.grey,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isEnabled ? Colors.white : Colors.grey,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_circle,
                  color: Color(0xFF1DB954),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileSection(TTSService ttsService) {
    return Card(
      color: const Color(0xFF1E1E1E),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Voice Profile',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Select a voice profile for DJ transitions',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            ..._profiles.map((profile) => _buildProfileTile(profile, ttsService)),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileTile(VoiceboxProfile profile, TTSService ttsService) {
    final isSelected = _selectedProfileId == profile.id;

    return Material(
      color: isSelected
          ? const Color(0xFF1DB954).withOpacity(0.1)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedProfileId = profile.id;
          });
          ttsService.setVoiceboxProfile(
            id: profile.id,
            name: profile.name,
          );
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF1DB954)
                  : Colors.grey[700]!,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFF1DB954).withOpacity(0.2),
                child: Text(
                  profile.name[0].toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFF1DB954),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (profile.description != null)
                      Text(
                        profile.description!,
                        style: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_circle,
                  color: Color(0xFF1DB954),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
