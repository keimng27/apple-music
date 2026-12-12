import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'music_service.dart';

const Color kAppleRed = Color(0xFFFA243C);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MusicService.instance.init();
  runApp(const AppleYTMusicApp());
}

class AppleYTMusicApp extends StatelessWidget {
  const AppleYTMusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      title: 'Music',
      debugShowCheckedModeBanner: false,
      theme: const CupertinoThemeData(
        brightness: Brightness.dark,
        primaryColor: kAppleRed,
        scaffoldBackgroundColor: Color(0xFF000000),
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final service = MusicService.instance;

  @override
  void initState() {
    super.initState();
    service.addListener(_onUpdate);
  }

  @override
  void dispose() {
    service.removeListener(_onUpdate);
    super.dispose();
  }

  void _onUpdate() => setState(() {});

  void _openNowPlaying() {
    showCupertinoModalPopup(
      context: context,
      builder: (_) => const NowPlayingScreen(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        CupertinoTabScaffold(
          tabBar: CupertinoTabBar(
            activeColor: kAppleRed,
            backgroundColor: const Color(0xCC161618),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(CupertinoIcons.play_circle_fill),
                label: 'Nghe ngay',
              ),
              BottomNavigationBarItem(
                icon: Icon(CupertinoIcons.music_albums_fill),
                label: 'Thư viện',
              ),
              BottomNavigationBarItem(
                icon: Icon(CupertinoIcons.search),
                label: 'Tìm kiếm',
              ),
            ],
          ),
          tabBuilder: (context, index) {
            switch (index) {
              case 0:
                return const HomeTab();
              case 1:
                return const LibraryTab();
              default:
                return const SearchTab();
            }
          },
        ),
        if (service.currentSong != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 62 + MediaQuery.of(context).padding.bottom,
            child: GestureDetector(
              onTap: _openNowPlaying,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
                  child: Container(
                    height: 60,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xBB252528),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withOpacity(0.08)),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            service.currentSong!.artworkUrl,
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                service.currentSong!.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                service.currentSong!.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white.withOpacity(0.65),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (service.isLoading)
                          const CupertinoActivityIndicator()
                        else ...[
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: service.togglePlayPause,
                            child: Icon(
                              service.player.playing
                                  ? CupertinoIcons.pause_fill
                                  : CupertinoIcons.play_fill,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: service.playNext,
                            child: const Icon(
                              CupertinoIcons.forward_fill,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  List<SongItem> trending = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _loadTrending();
  }

  Future<void> _loadTrending() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final res = await MusicService.instance.search('nhạc trẻ V-Pop hot');
      if (mounted) {
        setState(() {
          trending = res;
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = 'Không tải được danh sách: $e';
          loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: CustomScrollView(
        slivers: [
          const CupertinoSliverNavigationBar(
            largeTitle: Text('Nghe ngay'),
            backgroundColor: Color(0xCC000000),
          ),
          if (loading)
            const SliverFillRemaining(
              child: Center(child: CupertinoActivityIndicator()),
            )
          else if (error != null)
            SliverFillRemaining(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: CupertinoColors.systemGrey),
                      ),
                      const SizedBox(height: 16),
                      CupertinoButton.filled(
                        onPressed: _loadTrending,
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.only(bottom: 140),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) => SongRow(song: trending[i], queue: trending),
                  childCount: trending.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class LibraryTab extends StatelessWidget {
  const LibraryTab({super.key});

  @override
  Widget build(BuildContext context) {
    final library = MusicService.instance.library;
    return CupertinoPageScaffold(
      child: CustomScrollView(
        slivers: [
          const CupertinoSliverNavigationBar(
            largeTitle: Text('Thư viện'),
            backgroundColor: Color(0xCC000000),
          ),
          if (library.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: Text(
                  'Chưa có bài hát nào.\nBấm biểu tượng trái tim khi nghe để lưu nhé.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: CupertinoColors.systemGrey),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.only(bottom: 140),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) => SongRow(song: library[i], queue: library),
                  childCount: library.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GenreItem {
  final String name;
  final String query;
  final Color color;
  const _GenreItem(this.name, this.query, this.color);
}

class SearchTab extends StatefulWidget {
  const SearchTab({super.key});

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  final TextEditingController _ctrl = TextEditingController();
  List<SongItem> results = [];
  bool searching = false;
  String? error;

  final List<_GenreItem> _genres = const [
    _GenreItem('Nhạc Việt Hot', 'nhạc việt thịnh hành', Color(0xFFFA243C)),
    _GenreItem('US-UK Hits', 'US UK top hits', Color(0xFF3478F6)),
    _GenreItem('Lofi Chill', 'lofi chill beats', Color(0xFF5856D6)),
    _GenreItem('Rap Việt', 'rap việt hay nhất', Color(0xFFFF9500)),
    _GenreItem('Ballad Buồn', 'nhạc ballad việt buồn', Color(0xFFAF52DE)),
    _GenreItem('Remix Sôi Động', 'nhạc remix tiktok', Color(0xFF30B0C7)),
  ];

  Future<void> _doSearch(String q) async {
    if (q.trim().isEmpty) return;
    setState(() {
      searching = true;
      error = null;
    });
    try {
      final res = await MusicService.instance.search(q);
      if (mounted) {
        setState(() {
          results = res;
          searching = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = 'Lỗi tìm kiếm: $e';
          searching = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: CustomScrollView(
        slivers: [
          const CupertinoSliverNavigationBar(
            largeTitle: Text('Tìm kiếm'),
            backgroundColor: Color(0xCC000000),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: CupertinoSearchTextField(
                controller: _ctrl,
                placeholder: 'Nghệ sĩ, bài hát, lời nhạc...',
                onSubmitted: _doSearch,
                onSuffixTap: () {
                  _ctrl.clear();
                  setState(() {
                    results = [];
                    error = null;
                  });
                },
              ),
            ),
          ),
          if (searching)
            const SliverFillRemaining(
              child: Center(child: CupertinoActivityIndicator()),
            )
          else if (error != null)
            SliverFillRemaining(
              child: Center(
                child: Text(error!, style: const TextStyle(color: CupertinoColors.systemGrey)),
              ),
            )
          else if (results.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 140),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.7,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, i) {
                    final g = _genres[i];
                    return GestureDetector(
                      onTap: () {
                        _ctrl.text = g.name;
                        _doSearch(g.query);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: g.color,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.bottomLeft,
                        child: Text(
                          g.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: _genres.length,
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.only(bottom: 140),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) => SongRow(song: results[i], queue: results),
                  childCount: results.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class SongRow extends StatelessWidget {
  final SongItem song;
  final List<SongItem> queue;

  const SongRow({super.key, required this.song, required this.queue});

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      onPressed: () => MusicService.instance.playSong(song, newQueue: queue),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(song.artworkUrl, width: 54, height: 54, fit: BoxFit.cover),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  song.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, color: Colors.white),
                ),
                const SizedBox(height: 2),
                Text(
                  song.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, color: CupertinoColors.systemGrey),
                ),
              ],
            ),
          ),
          const Icon(CupertinoIcons.ellipsis, color: CupertinoColors.systemGrey),
        ],
      ),
    );
  }
}

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  final service = MusicService.instance;

  @override
  void initState() {
    super.initState();
    service.addListener(_refresh);
  }

  @override
  void dispose() {
    service.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString();
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final song = service.currentSong;
    if (song == null) return const SizedBox.shrink();
    final saved = service.isSaved(song.id);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(song.artworkUrl, fit: BoxFit.cover),
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
            child: Container(color: Colors.black.withOpacity(0.45)),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.45),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const Spacer(),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.network(
                      song.artworkUrl,
                      width: 310,
                      height: 310,
                      fit: BoxFit.cover,
                    ),
                  ),
                  if (service.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      service.errorMessage!,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFFFF6961), fontSize: 13),
                    ),
                  ],
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              song.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              song.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.white.withOpacity(0.75),
                              ),
                            ),
                          ],
                        ),
                      ),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () => service.toggleSave(song),
                        child: Icon(
                          saved ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                          color: saved ? kAppleRed : Colors.white,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  StreamBuilder<Duration>(
                    stream: service.player.positionStream,
                    builder: (context, snapshot) {
                      final pos = snapshot.data ?? Duration.zero;
                      final total = service.player.duration ?? const Duration(minutes: 1);
                      final maxSec = total.inSeconds > 0 ? total.inSeconds.toDouble() : 1.0;
                      final curSec = pos.inSeconds.toDouble().clamp(0.0, maxSec);

                      return Column(
                        children: [
                          CupertinoSlider(
                            value: curSec,
                            max: maxSec,
                            activeColor: Colors.white,
                            onChanged: (v) => service.player.seek(Duration(seconds: v.toInt())),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(_fmt(pos), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                              Text(_fmt(total), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      CupertinoButton(
                        onPressed: service.playPrevious,
                        child: const Icon(CupertinoIcons.backward_fill, color: Colors.white, size: 36),
                      ),
                      CupertinoButton(
                        onPressed: service.togglePlayPause,
                        child: Icon(
                          service.player.playing
                              ? CupertinoIcons.pause_fill
                              : CupertinoIcons.play_fill,
                          color: Colors.white,
                          size: 52,
                        ),
                      ),
                      CupertinoButton(
                        onPressed: service.playNext,
                        child: const Icon(CupertinoIcons.forward_fill, color: Colors.white, size: 36),
                      ),
                    ],
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}