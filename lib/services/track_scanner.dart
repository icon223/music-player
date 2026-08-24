import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/track.dart';

class TrackScanner {
  final OnAudioQuery _audioQuery = OnAudioQuery();

  Future<bool> requestPermissions() async {
    if (Platform.isAndroid) {
      final androidInfo = await _audioQuery.queryDeviceInfo();
      final sdkVersion = int.tryParse(androidInfo.version) ?? 0;

      if (sdkVersion >= 33) {
        final status = await Permission.audio.request();
        return status.isGranted;
      } else {
        final status = await Permission.storage.request();
        return status.isGranted;
      }
    } else if (Platform.isIOS) {
      final status = await Permission.mediaLibrary.request();
      return status.isGranted;
    }
    return false;
  }

  Future<List<Track>> scanDeviceMusic() async {
    final hasPermission = await requestPermissions();
    if (!hasPermission) {
      throw Exception('Storage permission denied');
    }

    final songs = await _audioQuery.querySongs(
      sortType: SongSortType.TITLE,
      orderType: OrderType.ASC_OR_SMALLER,
      uriType: UriType.EXTERNAL,
      ignoreCase: true,
    );

    final tracks = <Track>[];

    for (final song in songs) {
      if (song.isMusic == true && song.duration != null && song.duration! > 0) {
        final track = await _convertSongToTrack(song);
        tracks.add(track);
      }
    }

    return tracks;
  }

  Future<List<Track>> scanInBackground() async {
    final hasPermission = await requestPermissions();
    if (!hasPermission) {
      throw Exception('Storage permission denied');
    }

    final songs = await _audioQuery.querySongs(
      sortType: SongSortType.TITLE,
      orderType: OrderType.ASC_OR_SMALLER,
      uriType: UriType.EXTERNAL,
      ignoreCase: true,
    );

    final validSongs = songs
        .where((s) => s.isMusic == true && s.duration != null && s.duration! > 0)
        .toList();

    return await compute(_processSongsInIsolate, validSongs);
  }

  Future<Track> _convertSongToTrack(SongModel song) async {
    Uint8List? albumArt;
    try {
      albumArt = await _audioQuery.queryArtwork(
        song.id,
        ArtworkType.AUDIO,
        format: ArtworkFormat.JPEG,
        size: 300,
        quality: 80,
      );
    } catch (e) {
      albumArt = null;
    }

    return Track(
      id: song.id.toString(),
      title: song.title,
      artist: song.artist ?? 'Unknown Artist',
      album: song.album ?? 'Unknown Album',
      albumArtist: song.albumArtist,
      duration: Duration(milliseconds: song.duration ?? 0),
      filePath: song.data,
      albumArt: albumArt,
      trackNumber: song.track,
      year: song.year,
      genre: song.genre,
    );
  }

  static List<Track> _processSongsInIsolate(List<SongModel> songs) {
    return songs.map((song) {
      return Track(
        id: song.id.toString(),
        title: song.title,
        artist: song.artist ?? 'Unknown Artist',
        album: song.album ?? 'Unknown Album',
        albumArtist: song.albumArtist,
        duration: Duration(milliseconds: song.duration ?? 0),
        filePath: song.data,
        albumArt: null,
        trackNumber: song.track,
        year: song.year,
        genre: song.genre,
      );
    }).toList();
  }

  Future<void> release() async {
    await _audioQuery.release();
  }
}
