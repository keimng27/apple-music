import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class SongItem {
  final String id;
  final String title;
  final String artist;
  final String artworkUrl;

  SongItem({
    required this.id,
    required this.title,
    required this.artist,
    required this.artworkUrl,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'artworkUrl': artworkUrl,
      };

  factory SongItem.fromJson(Map<String, dynamic> json) => SongItem(
        id: json['id'],
        title: json['title'],
        artist: json['artist'],
        artworkUrl: json['artworkUrl'],
      );
}

class MusicService extends ChangeNotifier {
  static final MusicService instance = MusicService._internal();
  MusicService._internal();

  final AudioPlayer player = AudioPlayer();
  final YoutubeExplode _yt = YoutubeExplode();

  SongItem? currentSong;
  List<SongItem> queue = [];
  List<SongItem> library = [];
  bool isLoading = false;
  String? errorMessage;

  Future<void> init() async {
    if (!kIsWeb && (Platform.isIOS || Platform.isAndroid)) {
      await JustAudioBackground.init(
        androidNotificationChannelId: 'com.personal.appleytmusic.audio',
        androidNotificationChannelName: 'Music Playback',
        androidNotificationOngoing: true,
      );
    }
    await _loadLibrary();

    player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        playNext();
      }
      notifyListeners();
    });
  }

  Future<List<SongItem>> search(String query) async {
    if (query.trim().isEmpty) return [];
    final results = await _yt.search.search(query);
    return results
        .map((v) => SongItem(
              id: v.id.value,
              title: v.title,
              artist: v.author,
              artworkUrl: v.thumbnails.highResUrl,
            ))
        .toList();
  }

  Future<void> playSong(SongItem song, {List<SongItem>? newQueue}) async {
    currentSong = song;
    if (newQueue != null) queue = newQueue;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      // Dùng client iOS và AndroidVR để tránh bị YouTube chặn 403
      final manifest = await _yt.videos.streams.getManifest(
        song.id,
        ytClients: [
          YoutubeApiClient.ios,
          YoutubeApiClient.androidVr,
        ],
      );

      // 1. Ưu tiên audio-only chuẩn MP4 (AAC) cho iPhone
      final mp4Audio = manifest.audioOnly
          .where((s) => s.container == StreamContainer.mp4)
          .toList();

      // 2. Dự phòng sang muxed MP4 nếu audioOnly trống
      final mp4Muxed = manifest.muxed
          .where((s) => s.container == StreamContainer.mp4)
          .toList();

      final StreamInfo streamInfo;
      if (mp4Audio.isNotEmpty) {
        streamInfo = mp4Audio.withHighestBitrate();
      } else if (mp4Muxed.isNotEmpty) {
        streamInfo = mp4Muxed.withHighestBitrate();
      } else {
        streamInfo = manifest.audioOnly.withHighestBitrate();
      }

      final source = AudioSource.uri(
        streamInfo.url,
        tag: MediaItem(
          id: song.id,
          title: song.title,
          artist: song.artist,
          artUri: Uri.parse(song.artworkUrl),
        ),
      );

      await player.setAudioSource(source);
      await player.play();
    } catch (e) {
      errorMessage = 'Không phát được bài này: $e';
      debugPrint(errorMessage);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void togglePlayPause() {
    if (player.playing) {
      player.pause();
    } else {
      player.play();
    }
    notifyListeners();
  }

  void playNext() {
    if (queue.isEmpty || currentSong == null) return;
    final idx = queue.indexWhere((s) => s.id == currentSong!.id);
    if (idx != -1 && idx + 1 < queue.length) {
      playSong(queue[idx + 1]);
    }
  }

  void playPrevious() {
    if (queue.isEmpty || currentSong == null) return;
    final idx = queue.indexWhere((s) => s.id == currentSong!.id);
    if (idx > 0) {
      playSong(queue[idx - 1]);
    }
  }

  bool isSaved(String id) => library.any((s) => s.id == id);

  Future<void> toggleSave(SongItem song) async {
    if (isSaved(song.id)) {
      library.removeWhere((s) => s.id == song.id);
    } else {
      library.insert(0, song);
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'saved_songs',
      library.map((e) => jsonEncode(e.toJson())).toList(),
    );
  }

  Future<void> _loadLibrary() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('saved_songs') ?? [];
    library = raw.map((e) => SongItem.fromJson(jsonDecode(e))).toList();
    notifyListeners();
  }
}