import 'dart:typed_data';

class Track {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String? albumArtist;
  final Duration duration;
  final String filePath;
  final Uint8List? albumArt;
  final int? trackNumber;
  final int? year;
  final String? genre;
  final int? bpm;

  Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    this.albumArtist,
    required this.duration,
    required this.filePath,
    this.albumArt,
    this.trackNumber,
    this.year,
    this.genre,
    this.bpm,
  });

  Map<String, dynamic> toMediaItem() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'duration': duration.inMilliseconds,
      'filePath': filePath,
      'artUri': albumArt,
    };
  }

  factory Track.fromMap(Map<String, dynamic> map) {
    return Track(
      id: map['id'] ?? '',
      title: map['title'] ?? 'Unknown Title',
      artist: map['artist'] ?? 'Unknown Artist',
      album: map['album'] ?? 'Unknown Album',
      albumArtist: map['albumArtist'],
      duration: Duration(milliseconds: map['duration']?.toInt() ?? 0),
      filePath: map['filePath'] ?? '',
      albumArt: map['albumArt'],
      trackNumber: map['trackNumber'],
      year: map['year'],
      genre: map['genre'],
      bpm: map['bpm'],
    );
  }

  @override
  String toString() => 'Track($title - $artist)';
}
