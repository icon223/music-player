import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class VoiceboxProfile {
  final String id;
  final String name;
  final String? description;
  final String? language;
  final String? personality;

  VoiceboxProfile({
    required this.id,
    required this.name,
    this.description,
    this.language,
    this.personality,
  });

  factory VoiceboxProfile.fromJson(Map<String, dynamic> json) {
    return VoiceboxProfile(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'],
      language: json['language'],
      personality: json['personality'],
    );
  }
}

class VoiceboxClient {
  String _baseUrl;
  final http.Client _client;
  bool _isConnected = false;

  VoiceboxClient({String baseUrl = 'http://127.0.0.1:17493'})
      : _baseUrl = baseUrl,
        _client = http.Client();

  String get baseUrl => _baseUrl;
  bool get isConnected => _isConnected;

  set baseUrl(String url) {
    _baseUrl = url;
    _isConnected = false;
  }

  Future<bool> checkConnection() async {
    try {
      final response = await _client
          .get(Uri.parse('$_baseUrl/profiles'))
          .timeout(const Duration(seconds: 3));

      _isConnected = response.statusCode == 200;
      return _isConnected;
    } catch (e) {
      _isConnected = false;
      return false;
    }
  }

  Future<List<VoiceboxProfile>> getProfiles() async {
    final response = await _client.get(Uri.parse('$_baseUrl/profiles'));

    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      return data.map((json) => VoiceboxProfile.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load profiles: ${response.statusCode}');
    }
  }

  Future<List<int>> generateSpeech({
    required String text,
    String? profileId,
    String? profileName,
    String language = 'en',
    bool personality = false,
  }) async {
    final body = <String, dynamic>{
      'text': text,
      'language': language,
    };

    if (profileId != null) {
      body['profile_id'] = profileId;
    } else if (profileName != null) {
      body['profile'] = profileName;
    }

    if (personality) {
      body['personality'] = true;
    }

    final response = await _client.post(
      Uri.parse('$_baseUrl/generate'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(body),
    );

    if (response.statusCode == 200) {
      return response.bodyBytes;
    } else {
      throw Exception('Failed to generate speech: ${response.statusCode}');
    }
  }

  Future<List<int>> speak({
    required String text,
    String? profileId,
    String? profileName,
    bool personality = false,
    String clientId = 'music-dj',
  }) async {
    final body = <String, dynamic>{
      'text': text,
    };

    if (profileId != null) {
      body['profile_id'] = profileId;
    } else if (profileName != null) {
      body['profile'] = profileName;
    }

    if (personality) {
      body['personality'] = true;
    }

    final response = await _client.post(
      Uri.parse('$_baseUrl/speak'),
      headers: {
        'Content-Type': 'application/json',
        'X-Voicebox-Client-Id': clientId,
      },
      body: json.encode(body),
    );

    if (response.statusCode == 200) {
      return response.bodyBytes;
    } else {
      throw Exception('Failed to speak: ${response.statusCode}');
    }
  }

  Future<void> dispose() async {
    _client.close();
  }
}
