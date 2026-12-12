import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class YTMusicPlayer {
  static final YTMusicPlayer instance = YTMusicPlayer._internal();
  YTMusicPlayer._internal();

  final AudioPlayer player = AudioPlayer();
  final YoutubeExplode _yt = YoutubeExplode();

  Future<void> init() async {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.personal.ytapplemusic.audio',
      androidNotificationChannelName: 'Music Playback',
      androidNotificationOngoing: true,
    );
  }

  // Tìm kiếm bài hát trên YouTube
  Future<List<Video>> searchSongs(String query) async {
    final results = await _yt.search.search(query);
    return results.toList();
  }

  // Lấy link audio chuẩn MP4/AAC (Bắt buộc cho iOS AVPlayer) và phát
  Future<void> playVideo(Video video) async {
    final manifest = await _yt.videos.streamsClient.getManifest(video.id);

    // Lọc đúng container MP4 (AAC) để iOS phát được, tránh lỗi (-1) của WebM/Opus
    final mp4AudioStreams = manifest.audioOnly
        .where((s) => s.container == StreamContainer.mp4)
        .toList();

    final streamInfo = mp4AudioStreams.isNotEmpty
        ? mp4AudioStreams.withHighestBitrate()
        : manifest.audioOnly.withHighestBitrate();

    final audioSource = AudioSource.uri(
      streamInfo.url,
      tag: MediaItem(
        id: video.id.value,
        title: video.title,
        artist: video.author,
        artUri: Uri.parse(video.thumbnails.highResUrl),
      ),
    );

    await player.setAudioSource(audioSource);
    await player.play();
  }
}