import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'models.dart';
import 'services.dart';
import 'stickers_rewards.dart';

class DaskayMusicHubController extends ChangeNotifier {
  final AudioPlayer player = AudioPlayer();
  List<DaskayTrack> queue = [];
  List<DaskayTrack> library = [];
  List<DaskayTrack> recentlyPlayed = [];
  Set<String> downloadedTrackIds = {};
  Map<String, String> localPathsById = {};

  int currentIndex = 0;
  bool isPlaying = false;
  bool isShuffle = false;
  bool isRepeatOne = false;
  Duration position = Duration.zero;
  Duration duration = const Duration(seconds: 30);

  // Версия звука: 0 = Оригинал, 1 = Speed Up, 2 = Slowed, 3 = Distortion
  int soundVersion = 0;
  // Качество: '128' (Экономия), '320' (Стандарт), 'FLAC' (Лучшее)
  String qualityTier = '320';
  // 10-полосный эквалайзер (-6 .. +6 дБ)
  List<double> eqBands =;
  String connectedHeadset = '';
  int sleepMinutesRemaining = 0;
  Timer? _sleepTimer;

  List<LrcLine> currentLyrics = [];
  bool loadingLyrics = false;
  int lyricsLangMode = 2; // 0 = EN, 1 = RU, 2 = Оба языка

  final List<TrackComment> comments = [
    TrackComment(
      id: 'c1',
      trackId: 'daskay_night_1',
      author: '@aria_sky',
      timecode: '0:12',
      orig: 'This liquid bass feels like midnight rain',
      trans: 'Этот жидкий бас ощущается как ночной дождь',
      likes: 6,
    ),
  ];

  final List<String> notifications = [
    '♥︎ @aria_sky понравился ваш комментарий к треку',
    '✦ @leon_dev ответил: «Попробуй включить Slowed + 31 Гц +4 дБ!»',
    '♫ Доступно 4 новых ночных потока в «Звуках вашей ночи»',
  ];

  DaskayTrack? get currentTrack => queue.isEmpty ? null : queue[currentIndex.clamp(0, queue.length - 1)];

  bool isInLibrary(String id) => library.any((t) => t.id == id);

  Future<void> init() async {
    if (queue.isNotEmpty) return;
    final builtIn = await DaskayServices.ensureBuiltInAmbientTracks();
    queue = List.from(builtIn);
    library = List.from(builtIn);
    recentlyPlayed = List.from(builtIn.take(2));

    player.positionStream.listen((p) {
      position = p;
      notifyListeners();
    });
    player.durationStream.listen((d) {
      if (d != null && d.inMilliseconds > 0) {
        duration = d;
        notifyListeners();
      }
    });
    player.playerStateStream.listen((st) {
      isPlaying = st.playing;
      if (st.processingState == ProcessingState.completed) {
        if (isRepeatOne) {
          player.seek(Duration.zero);
          player.play();
        } else {
          nextTrack();
        }
      }
      notifyListeners();
    });
  }

  Future<void> playTrack(DaskayTrack track, {List<DaskayTrack>? newQueue}) async {
    if (newQueue != null && newQueue.isNotEmpty) {
      queue = List.from(newQueue);
    }
    final idx = queue.indexWhere((t) => t.id == track.id);
    if (idx >= 0) {
      currentIndex = idx;
    } else {
      queue.insert(0, track);
      currentIndex = 0;
    }

    recentlyPlayed.removeWhere((t) => t.id == track.id);
    recentlyPlayed.insert(0, track);
    if (recentlyPlayed.length > 15) recentlyPlayed.removeLast();

    final localFile = localPathsById[track.id];
    try {
      if (localFile != null && File(localFile).existsSync()) {
        await player.setFilePath(localFile);
      } else if (track.isLocalFile) {
        await player.setFilePath(track.streamUrl);
      } else {
        await player.setUrl(track.streamUrl);
      }
      await applySoundVersion(soundVersion, silent: true);
      await player.play();
    } catch (_) {}

    _loadLyricsFor(track);
    notifyListeners();
  }

  Future<void> togglePlayPause() async {
    if (currentTrack == null) {
      await init();
      if (queue.isNotEmpty) await playTrack(queue.first);
      return;
    }
    if (isPlaying) {
      await player.pause();
    } else {
      if (player.duration == null) {
        await playTrack(currentTrack!);
      } else {
        await player.play();
      }
    }
    notifyListeners();
  }

  Future<void> nextTrack() async {
    if (queue.isEmpty) return;
    if (isShuffle && queue.length > 1) {
      currentIndex = Random().nextInt(queue.length);
    } else {
      currentIndex = (currentIndex + 1) % queue.length;
    }
    await playTrack(queue[currentIndex]);
  }

  Future<void> prevTrack() async {
    if (queue.isEmpty) return;
    if (position.inSeconds > 3) {
      await player.seek(Duration.zero);
      return;
    }
    currentIndex = (currentIndex - 1 + queue.length) % queue.length;
    await playTrack(queue[currentIndex]);
  }

  void toggleLibraryTrack(DaskayTrack t) {
    if (isInLibrary(t.id)) {
      library.removeWhere((e) => e.id == t.id);
    } else {
      library.insert(0, t);
    }
    notifyListeners();
  }

  void toggleShuffle() {
    isShuffle = !isShuffle;
    notifyListeners();
  }

  Future<void> applySoundVersion(int ver, {bool silent = false}) async {
    soundVersion = ver;
    double speed = 1.0;
    double pitch = 1.0;
    if (ver == 1) {
      speed = 1.24;
      pitch = 1.18;
    } else if (ver == 2) {
      speed = 0.82;
      pitch = 0.86;
    } else if (ver == 3) {
      speed = 0.96;
      pitch = 0.90;
    }
    try {
      await player.setSpeed(speed);
      await player.setPitch(pitch);
    } catch (_) {}
    if (!silent) notifyListeners();
  }

  void setQualityTier(String tier) {
    qualityTier = tier;
    notifyListeners();
  }

  void setSleepTimer(int minutes) {
    _sleepTimer?.cancel();
    sleepMinutesRemaining = minutes;
    if (minutes <= 0) {
      player.setVolume(1.0);
      notifyListeners();
      return;
    }
    _sleepTimer = Timer.periodic(const Duration(minutes: 1), (t) async {
      sleepMinutesRemaining--;
      if (sleepMinutesRemaining <= 0) {
        t.cancel();
        for (double v = 1.0; v >= 0.0; v -= 0.1) {
          await player.setVolume(v.clamp(0.0, 1.0));
          await Future.delayed(const Duration(milliseconds: 400));
        }
        await player.pause();
        await player.setVolume(1.0);
      }
      notifyListeners();
    });
    notifyListeners();
  }

  Future<void> pickLocalAudioFromPhone() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: true,
    );
    if (res == null) return;
    for (final f in res.files) {
      final path = f.path;
      if (path == null) continue;
      final cleanName = f.name.replaceAll(RegExp(r'\.(mp3|m4a|wav|flac|ogg)$', caseSensitive: false), '');
      final track = DaskayTrack(
        id: 'loc_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999)}',
        title: cleanName,
        artist: 'Локальный файл • $qualityTier',
        streamUrl: path,
        isLocalFile: true,
        qualityLabel: 'FLAC',
        durationSec: 180,
      );
      library.insert(0, track);
      queue.insert(0, track);
      localPathsById[track.id] = path;
      downloadedTrackIds.add(track.id);
    }
    notifyListeners();
  }

  Future<bool> downloadTrackOffline(DaskayTrack track) async {
    if (track.isLocalFile || downloadedTrackIds.contains(track.id)) return true;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final mDir = Directory('${dir.path}/offline_music');
      if (!await mDir.exists()) await mDir.create(recursive: true);
      final resp = await http.get(Uri.parse(track.streamUrl)).timeout(const Duration(seconds: 12));
      if (resp.statusCode == 200) {
        final file = File('${mDir.path}/${track.id}.m4a');
        await file.writeAsBytes(resp.bodyBytes, flush: true);
        localPathsById[track.id] = file.path;
        downloadedTrackIds.add(track.id);
        if (!isInLibrary(track.id)) library.insert(0, track);
        notifyListeners();
        return true;
      }
    } catch (_) {}
    return false;
  }

  Future<void> _loadLyricsFor(DaskayTrack track) async {
    loadingLyrics = true;
    notifyListeners();
    final lines = await DaskayServices.fetchSyncedLyrics(track.title, track.artist);
    for (final l in lines) {
      if (l.orig.trim().isEmpty) continue;
      final isEn = DaskayServices.isEnglishText(l.orig);
      l.trans = await DaskayServices.translateGoogle(l.orig, isEn ? 'en' : 'ru', isEn ? 'ru' : 'en');
    }
    currentLyrics = lines;
    loadingLyrics = false;
    notifyListeners();
  }
}
class DaskayMusicHubTab extends StatefulWidget {
  final DaskayMusicHubController ctrl;
  final Color accent;
  final bool isLight;
  final String userName;
  final ValueChanged<DaskayTrack> onShareTrackToChat;

  const DaskayMusicHubTab({
    super.key,
    required this.ctrl,
    required this.accent,
    required this.isLight,
    required this.userName,
    required this.onShareTrackToChat,
  });

  @override
  State<DaskayMusicHubTab> createState() => _DaskayMusicHubTabState();
}

class _DaskayMusicHubTabState extends State<DaskayMusicHubTab> {
  int _subTab = 0; // 0 = Волна, 1 = Поиск, 2 = Медиатека
  final TextEditingController _searchCtrl = TextEditingController();
  List<DaskayTrack> _searchResults = [];
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    widget.ctrl.init();
  }

  Future<void> _doSearch(String q) async {
    if (q.trim().isEmpty) return;
    setState(() => _searching = true);
    final res = await DaskayServices.searchMusicFast(q);
    if (mounted) {
      setState(() {
        _searchResults = res;
        _searching = false;
      });
    }
  }

  String _greetingText() {
    final h = DateTime.now().hour;
    if (h < 6) return 'Доброй ночи';
    if (h < 12) return 'Доброе утро';
    if (h < 18) return 'Добрый день';
    return 'Добрый вечер';
  }

  @override
  Widget build(BuildContext context) {
    final textCol = widget.isLight ? const Color(0xFF0F172A) : Colors.white;
    return AnimatedBuilder(
      animation: widget.ctrl,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 106, 16, 175),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_greetingText()}, ${widget.userName}',
                        style: TextStyle(color: textCol, fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      if (widget.ctrl.connectedHeadset.isNotEmpty)
                        Text(
                          '🎧 ${widget.ctrl.connectedHeadset} • Профиль активен',
                          style: TextStyle(color: widget.accent, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _openNotifications(context, textCol),
                  icon: Icon(Icons.notifications_none_rounded, color: textCol),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _tabPill('Волна', 0, textCol),
                const SizedBox(width: 8),
                _tabPill('Поиск', 1, textCol),
                const SizedBox(width: 8),
                _tabPill('Медиатека', 2, textCol),
              ],
            ),
            const SizedBox(height: 16),
            if (_subTab == 0) _buildWaveSection(textCol),
            if (_subTab == 1) _buildSearchSection(textCol),
            if (_subTab == 2) _buildLibrarySection(textCol),
          ],
        );
      },
    );
  }

  Widget _tabPill(String label, int idx, Color textCol) {
    final sel = _subTab == idx;
    return GestureDetector(
      onTap: () => setState(() => _subTab = idx),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? widget.accent.withValues(alpha: 0.25) : textCol.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: sel ? widget.accent : Colors.transparent),
        ),
        child: Text(label, style: TextStyle(color: textCol, fontSize: 13, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _buildWaveSection(Color textCol) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DaskayGlassBox(
          accent: widget.accent,
          isLight: widget.isLight,
          useRealBlur: false,
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
          child: Column(
            children: [
              Text(
                DateTime.now().hour < 6 || DateTime.now().hour >= 21 ? 'ЗВУКИ ВАШЕЙ НОЧИ' : 'ЗВУКИ ВАШЕГО ДНЯ',
                style: TextStyle(color: textCol.withValues(alpha: 0.7), fontSize: 11.5, letterSpacing: 1.6, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => widget.ctrl.togglePlayPause(),
                child: Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [Colors.white, widget.accent]),
                    boxShadow: [BoxShadow(color: widget.accent.withValues(alpha: 0.55), blurRadius: 24)],
                  ),
                  child: Icon(
                    widget.ctrl.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: const Color(0xFF070913),
                    size: 42,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.ctrl.currentTrack?.title ?? 'Запустить поток Daskay',
                textAlign: TextAlign.center,
                style: TextStyle(color: textCol, fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text('Недавно слушали', style: TextStyle(color: textCol, fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        for (final t in widget.ctrl.recentlyPlayed) _trackRow(t, textCol),
      ],
    );
  }

  Widget _buildSearchSection(Color textCol) {
    return Column(
      children: [
        TextField(
          controller: _searchCtrl,
          style: TextStyle(color: textCol),
          onSubmitted: _doSearch,
          decoration: InputDecoration(
            hintText: 'Трек, артист или альбом...',
            hintStyle: TextStyle(color: textCol.withValues(alpha: 0.45)),
            prefixIcon: Icon(Icons.search_rounded, color: widget.accent),
            suffixIcon: IconButton(
              icon: Icon(Icons.arrow_forward_rounded, color: widget.accent),
              onPressed: () => _doSearch(_searchCtrl.text),
            ),
            filled: true,
            fillColor: textCol.withValues(alpha: 0.06),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 12),
        if (_searching)
          Padding(
            padding: const EdgeInsets.all(20),
            child: CircularProgressIndicator(color: widget.accent),
          )
        else
          for (final t in _searchResults) _trackRow(t, textCol),
      ],
    );
  }

  Widget _buildLibrarySection(Color textCol) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DaskayGlassButton(
          onTap: () => widget.ctrl.pickLocalAudioFromPhone(),
          accent: widget.accent,
          isLight: widget.isLight,
          filled: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, color: textCol),
              const SizedBox(width: 8),
              Text('Добавить треки с телефона (MP3 / FLAC)', style: TextStyle(color: textCol, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text('Моя медиатека и скачанное (${widget.ctrl.library.length})', style: TextStyle(color: textCol, fontSize: 15.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        for (final t in widget.ctrl.library) _trackRow(t, textCol),
      ],
    );
  }

  Widget _trackRow(DaskayTrack t, Color textCol) {
    final isCur = widget.ctrl.currentTrack?.id == t.id;
    final isSaved = widget.ctrl.isInLibrary(t.id);
    final isOffline = widget.ctrl.downloadedTrackIds.contains(t.id) || t.isLocalFile;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isCur ? widget.accent.withValues(alpha: 0.16) : textCol.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isCur ? widget.accent : Colors.transparent),
      ),
      child: ListTile(
        onTap: () => widget.ctrl.playTrack(t),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: t.artworkUrl != null
              ? Image.network(t.artworkUrl!, width: 46, height: 46, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _artFallback())
              : _artFallback(),
        ),
        title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: textCol, fontWeight: FontWeight.w700, fontSize: 14)),
        subtitle: Text('${t.artist} • ${widget.ctrl.qualityTier}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: textCol.withValues(alpha: 0.6), fontSize: 12)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(isOffline ? Icons.download_done_rounded : Icons.download_rounded, color: isOffline ? widget.accent : textCol.withValues(alpha: 0.6), size: 20),
              onPressed: () => widget.ctrl.downloadTrackOffline(t),
            ),
            IconButton(
class DaskayMusicHubTab extends StatefulWidget {
  final DaskayMusicHubController ctrl;
  final Color accent;
  final bool isLight;
  final String userName;
  final ValueChanged<DaskayTrack> onShareTrackToChat;

  const DaskayMusicHubTab({
    super.key,
    required this.ctrl,
    required this.accent,
    required this.isLight,
    required this.userName,
    required this.onShareTrackToChat,
  });

  @override
  State<DaskayMusicHubTab> createState() => _DaskayMusicHubTabState();
}

class _DaskayMusicHubTabState extends State<DaskayMusicHubTab> {
  int _subTab = 0;
  final TextEditingController _searchCtrl = TextEditingController();
  List<DaskayTrack> _searchResults = [];
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    widget.ctrl.init();
  }

  Future<void> _doSearch(String q) async {
    if (q.trim().isEmpty) return;
    setState(() => _searching = true);
    final res = await DaskayServices.searchMusicFast(q);
    if (mounted) {
      setState(() {
        _searchResults = res;
        _searching = false;
      });
    }
  }

  String _greetingText() {
    final h = DateTime.now().hour;
    if (h < 6) return 'Доброй ночи';
    if (h < 12) return 'Доброе утро';
    if (h < 18) return 'Добрый день';
    return 'Добрый вечер';
  }

  @override
  Widget build(BuildContext context) {
    final textCol = widget.isLight ? const Color(0xFF0F172A) : Colors.white;
    return AnimatedBuilder(
      animation: widget.ctrl,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 106, 16, 175),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${_greetingText()}, ${widget.userName}', style: TextStyle(color: textCol, fontSize: 18, fontWeight: FontWeight.w800)),
                      if (widget.ctrl.connectedHeadset.isNotEmpty)
                        Text('🎧 ${widget.ctrl.connectedHeadset}', style: TextStyle(color: widget.accent, fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _openNotifications(context, textCol),
                  icon: Icon(Icons.notifications_none_rounded, color: textCol),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _tabPill('Волна', 0, textCol),
                const SizedBox(width: 8),
                _tabPill('Поиск', 1, textCol),
                const SizedBox(width: 8),
                _tabPill('Медиатека', 2, textCol),
              ],
            ),
            const SizedBox(height: 16),
            if (_subTab == 0) _buildWaveSection(textCol),
            if (_subTab == 1) _buildSearchSection(textCol),
            if (_subTab == 2) _buildLibrarySection(textCol),
          ],
        );
      },
    );
  }
  Widget _tabPill(String label, int idx, Color textCol) {
    final sel = _subTab == idx;
    return GestureDetector(
      onTap: () => setState(() => _subTab = idx),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? widget.accent.withValues(alpha: 0.25) : textCol.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: sel ? widget.accent : Colors.transparent),
        ),
        child: Text(label, style: TextStyle(color: textCol, fontSize: 13, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _buildWaveSection(Color textCol) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DaskayGlassBox(
          accent: widget.accent,
          isLight: widget.isLight,
          useRealBlur: false,
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
          child: Column(
            children: [
              Text(
                DateTime.now().hour < 6 || DateTime.now().hour >= 21 ? 'ЗВУКИ ВАШЕЙ НОЧИ' : 'ЗВУКИ ВАШЕГО ДНЯ',
                style: TextStyle(color: textCol.withValues(alpha: 0.7), fontSize: 11.5, letterSpacing: 1.6, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => widget.ctrl.togglePlayPause(),
                child: Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [Colors.white, widget.accent]),
                    boxShadow: [BoxShadow(color: widget.accent.withValues(alpha: 0.55), blurRadius: 24)],
                  ),
                  child: Icon(
                    widget.ctrl.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: const Color(0xFF070913),
                    size: 42,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.ctrl.currentTrack?.title ?? 'Запустить поток Daskay',
                textAlign: TextAlign.center,
                style: TextStyle(color: textCol, fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text('Недавно слушали', style: TextStyle(color: textCol, fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        for (final t in widget.ctrl.recentlyPlayed) _trackRow(t, textCol),
      ],
    );
  }
  Widget _buildSearchSection(Color textCol) {
    return Column(
      children: [
        TextField(
          controller: _searchCtrl,
          style: TextStyle(color: textCol),
          onSubmitted: _doSearch,
          decoration: InputDecoration(
            hintText: 'Трек, артист или альбом...',
            hintStyle: TextStyle(color: textCol.withValues(alpha: 0.45)),
            prefixIcon: Icon(Icons.search_rounded, color: widget.accent),
            suffixIcon: IconButton(
              icon: Icon(Icons.arrow_forward_rounded, color: widget.accent),
              onPressed: () => _doSearch(_searchCtrl.text),
            ),
            filled: true,
            fillColor: textCol.withValues(alpha: 0.06),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 12),
        if (_searching)
          Padding(padding: const EdgeInsets.all(20), child: CircularProgressIndicator(color: widget.accent))
        else
          for (final t in _searchResults) _trackRow(t, textCol),
      ],
    );
  }

  Widget _buildLibrarySection(Color textCol) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DaskayGlassButton(
          onTap: () => widget.ctrl.pickLocalAudioFromPhone(),
          accent: widget.accent,
          isLight: widget.isLight,
          filled: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, color: textCol),
              const SizedBox(width: 8),
              Text('Добавить треки с телефона (MP3 / FLAC)', style: TextStyle(color: textCol, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text('Моя медиатека (${widget.ctrl.library.length})', style: TextStyle(color: textCol, fontSize: 15.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        for (final t in widget.ctrl.library) _trackRow(t, textCol),
      ],
    );
  }

  Widget _trackRow(DaskayTrack t, Color textCol) {
    final isCur = widget.ctrl.currentTrack?.id == t.id;
    final isSaved = widget.ctrl.isInLibrary(t.id);
    final isOffline = widget.ctrl.downloadedTrackIds.contains(t.id) || t.isLocalFile;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isCur ? widget.accent.withValues(alpha: 0.16) : textCol.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isCur ? widget.accent : Colors.transparent),
      ),
      child: ListTile(
        onTap: () => widget.ctrl.playTrack(t),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: t.artworkUrl != null
              ? Image.network(t.artworkUrl!, width: 46, height: 46, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _artFallback())
              : _artFallback(),
        ),
        title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: textCol, fontWeight: FontWeight.w700, fontSize: 14)),
        subtitle: Text('${t.artist} • ${widget.ctrl.qualityTier}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: textCol.withValues(alpha: 0.6), fontSize: 12)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(isOffline ? Icons.download_done_rounded : Icons.download_rounded, color: isOffline ? widget.accent : textCol.withValues(alpha: 0.6), size: 20),
              onPressed: () => widget.ctrl.downloadTrackOffline(t),
            ),
            IconButton(
              icon: Icon(isSaved ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded, color: isSaved ? widget.accent : textCol.withValues(alpha: 0.6), size: 20),
              onPressed: () => widget.ctrl.toggleLibraryTrack(t),
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildSearchSection(Color textCol) {
    return Column(
      children: [
        TextField(
          controller: _searchCtrl,
          style: TextStyle(color: textCol),
          onSubmitted: _doSearch,
          decoration: InputDecoration(
            hintText: 'Трек, артист или альбом...',
            hintStyle: TextStyle(color: textCol.withValues(alpha: 0.45)),
            prefixIcon: Icon(Icons.search_rounded, color: widget.accent),
            suffixIcon: IconButton(
              icon: Icon(Icons.arrow_forward_rounded, color: widget.accent),
              onPressed: () => _doSearch(_searchCtrl.text),
            ),
            filled: true,
            fillColor: textCol.withValues(alpha: 0.06),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 12),
        if (_searching)
          Padding(padding: const EdgeInsets.all(20), child: CircularProgressIndicator(color: widget.accent))
        else
          for (final t in _searchResults) _trackRow(t, textCol),
      ],
    );
  }

  Widget _buildLibrarySection(Color textCol) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DaskayGlassButton(
          onTap: () => widget.ctrl.pickLocalAudioFromPhone(),
          accent: widget.accent,
          isLight: widget.isLight,
          filled: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, color: textCol),
              const SizedBox(width: 8),
              Text('Добавить треки с телефона (MP3 / FLAC)', style: TextStyle(color: textCol, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text('Моя медиатека (${widget.ctrl.library.length})', style: TextStyle(color: textCol, fontSize: 15.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        for (final t in widget.ctrl.library) _trackRow(t, textCol),
      ],
    );
  }

  Widget _trackRow(DaskayTrack t, Color textCol) {
    final isCur = widget.ctrl.currentTrack?.id == t.id;
    final isSaved = widget.ctrl.isInLibrary(t.id);
    final isOffline = widget.ctrl.downloadedTrackIds.contains(t.id) || t.isLocalFile;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isCur ? widget.accent.withValues(alpha: 0.16) : textCol.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isCur ? widget.accent : Colors.transparent),
      ),
      child: ListTile(
        onTap: () => widget.ctrl.playTrack(t),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: t.artworkUrl != null
              ? Image.network(t.artworkUrl!, width: 46, height: 46, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _artFallback())
              : _artFallback(),
        ),
        title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: textCol, fontWeight: FontWeight.w700, fontSize: 14)),
        subtitle: Text('${t.artist} • ${widget.ctrl.qualityTier}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: textCol.withValues(alpha: 0.6), fontSize: 12)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(isOffline ? Icons.download_done_rounded : Icons.download_rounded, color: isOffline ? widget.accent : textCol.withValues(alpha: 0.6), size: 20),
              onPressed: () => widget.ctrl.downloadTrackOffline(t),
            ),
            IconButton(
              icon: Icon(isSaved ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded, color: isSaved ? widget.accent : textCol.withValues(alpha: 0.6), size: 20),
              onPressed: () => widget.ctrl.toggleLibraryTrack(t),
            ),
          ],
        ),
      ),
    );
  }
  Widget _artFallback() {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [widget.accent.withValues(alpha: 0.5), const Color(0xFF141B2E)]),
      ),
      child: const Icon(Icons.music_note_rounded, color: Colors.white),
    );
  }

  void _openNotifications(BuildContext context, Color textCol) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => DaskayGlassBox(
        accent: widget.accent,
        isLight: widget.isLight,
        radius: 26,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Центр уведомлений', style: TextStyle(color: textCol, fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            for (final n in widget.ctrl.notifications)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(n, style: TextStyle(color: textCol.withValues(alpha: 0.85), fontSize: 13.5)),
              ),
          ],
        ),
      ),
    );
  }
}

class DaskayMusicMiniBar extends StatelessWidget {
  final DaskayMusicHubController ctrl;
  final Color accent;
  final bool isLight;
  final VoidCallback onExpand;

  const DaskayMusicMiniBar({
    super.key,
    required this.ctrl,
    required this.accent,
    required this.isLight,
    required this.onExpand,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        final t = ctrl.currentTrack;
        if (t == null) return const SizedBox.shrink();
        final textCol = isLight ? const Color(0xFF0F172A) : Colors.white;
        final isSaved = ctrl.isInLibrary(t.id);
        final progress = ctrl.duration.inMilliseconds > 0
            ? (ctrl.position.inMilliseconds / ctrl.duration.inMilliseconds).clamp(0.0, 1.0)
            : 0.0;

        return GestureDetector(
          onTap: onExpand,
          child: DaskayGlassBox(
            accent: accent,
            isLight: isLight,
            radius: 20,
            padding: const EdgeInsets.fromLTRB(10, 8, 8, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: t.artworkUrl != null
                          ? Image.network(t.artworkUrl!, width: 38, height: 38, fit: BoxFit.cover)
                          : Container(width: 38, height: 38, color: accent.withValues(alpha: 0.35), child: const Icon(Icons.music_note, color: Colors.white, size: 20)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: textCol, fontSize: 13, fontWeight: FontWeight.w700)),
                          Text('${t.artist} • ${ctrl.qualityTier}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: textCol.withValues(alpha: 0.65), fontSize: 11)),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(isSaved ? Icons.check_rounded : Icons.add_rounded, color: isSaved ? accent : textCol, size: 20),
                      onPressed: () => ctrl.toggleLibraryTrack(t),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(ctrl.isShuffle ? Icons.shuffle_rounded : Icons.repeat_rounded, color: ctrl.isShuffle ? accent : textCol.withValues(alpha: 0.65), size: 19),
                      onPressed: () => ctrl.toggleShuffle(),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(ctrl.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, color: textCol, size: 24),
                      onPressed: () => ctrl.togglePlayPause(),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 2.5,
                    backgroundColor: textCol.withValues(alpha: 0.12),
                    valueColor: AlwaysStoppedAnimation(accent),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
class DaskayFullMusicPlayerSheet extends StatefulWidget {
  final DaskayMusicHubController ctrl;
  final Color accent;
  final bool isLight;
  final ValueChanged<DaskayTrack> onShareTrackToChat;

  const DaskayFullMusicPlayerSheet({
    super.key,
    required this.ctrl,
    required this.accent,
    required this.isLight,
    required this.onShareTrackToChat,
  });

  @override
  State<DaskayFullMusicPlayerSheet> createState() => _DaskayFullMusicPlayerSheetState();
}

class _DaskayFullMusicPlayerSheetState extends State<DaskayFullMusicPlayerSheet> {
  int _panelMode = 0; // 0 = Плеер, 1 = Эффекты и Эквалайзер, 2 = Субтитры (EN/RU)
  int _selectedBand = 0;
  final TextEditingController _aiDeviceCtrl = TextEditingController();
  final TextEditingController _aiDesireCtrl = TextEditingController();

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString();
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.ctrl,
      builder: (context, _) {
        final t = widget.ctrl.currentTrack;
        if (t == null) return const SizedBox.shrink();
        final textCol = widget.isLight ? const Color(0xFF0F172A) : Colors.white;
        final isSaved = widget.ctrl.isInLibrary(t.id);

        return Container(
          height: MediaQuery.of(context).size.height * 0.90,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                widget.accent.withValues(alpha: widget.isLight ? 0.35 : 0.42),
                widget.isLight ? const Color(0xFFF1F5F9) : const Color(0xFF090C16),
              ],
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                children: [
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: textCol.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(4))),
                  const SizedBox(height: 10),
                  Text(
                    'Ваше звучание контролирует Daskay приятного прослушивания♥︎',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: textCol.withValues(alpha: 0.78), fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _modeChip('Трек', 0, textCol),
                      const SizedBox(width: 8),
                      _modeChip('✦ Эквалайзер', 1, textCol),
                      const SizedBox(width: 8),
                      _modeChip('Субтитры', 2, textCol),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: _panelMode == 0
                        ? _buildMainPlayer(t, textCol, isSaved)
                        : (_panelMode == 1 ? _buildEqAndVersions(textCol) : _buildLyricsView(textCol)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _modeChip(String label, int idx, Color textCol) {
    final sel = _panelMode == idx;
    return GestureDetector(
      onTap: () => setState(() => _panelMode = idx),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
        decoration: BoxDecoration(
          color: sel ? textCol.withValues(alpha: 0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: sel ? widget.accent : textCol.withValues(alpha: 0.18)),
        ),
        child: Text(label, style: TextStyle(color: textCol, fontSize: 12, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _buildMainPlayer(DaskayTrack t, Color textCol, bool isSaved) {
    final posSec = widget.ctrl.position.inMilliseconds.toDouble();
    final maxSec = max(1000.0, widget.ctrl.duration.inMilliseconds.toDouble());
    return Column(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: t.artworkUrl != null
                ? Image.network(t.artworkUrl!, fit: BoxFit.cover, width: double.infinity)
                : Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [widget.accent, const Color(0xFF0E1426)]),
                    ),
                    child: const Icon(Icons.graphic_eq_rounded, color: Colors.white, size: 92),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: textCol, fontSize: 20, fontWeight: FontWeight.w800)),
                  Text(t.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: textCol.withValues(alpha: 0.7), fontSize: 13.5)),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.auto_awesome_rounded, color: textCol),
              onPressed: () => setState(() => _panelMode = 1),
            ),
            IconButton(
              icon: Icon(Icons.send_rounded, color: widget.accent),
              onPressed: () {
                Navigator.pop(context);
                widget.onShareTrackToChat(t);
              },
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _actionPill(isSaved ? '✓ В медиатеке' : '+ В плейлист', () => widget.ctrl.toggleLibraryTrack(t), textCol),
            const SizedBox(width: 8),
            _actionPill('Сон: ${widget.ctrl.sleepMinutesRemaining > 0 ? "${widget.ctrl.sleepMinutesRemaining}м" : "Выкл"}', () {
              final next = widget.ctrl.sleepMinutesRemaining == 0 ? 15 : (widget.ctrl.sleepMinutesRemaining == 15 ? 30 : 0);
              widget.ctrl.setSleepTimer(next);
            }, textCol),
          ],
        ),
        Slider(
          value: posSec.clamp(0.0, maxSec),
          min: 0.0,
          max: maxSec,
          activeColor: textCol,
          inactiveColor: textCol.withValues(alpha: 0.2),
          onChanged: (v) => widget.ctrl.player.seek(Duration(milliseconds: v.round())),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(_fmt(widget.ctrl.position), style: TextStyle(color: textCol.withValues(alpha: 0.65), fontSize: 11.5)),
            Text(_fmt(widget.ctrl.duration), style: TextStyle(color: textCol.withValues(alpha: 0.65), fontSize: 11.5)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              icon: Icon(Icons.shuffle_rounded, color: widget.ctrl.isShuffle ? widget.accent : textCol.withValues(alpha: 0.6)),
              onPressed: () => widget.ctrl.toggleShuffle(),
            ),
            IconButton(icon: Icon(Icons.skip_previous_rounded, color: textCol, size: 34), onPressed: () => widget.ctrl.prevTrack()),
            GestureDetector(
              onTap: () => widget.ctrl.togglePlayPause(),
              child: Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(shape: BoxShape.circle, color: textCol),
                child: Icon(widget.ctrl.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, color: widget.isLight ? Colors.white : Colors.black, size: 36),
              ),
            ),
            IconButton(icon: Icon(Icons.skip_next_rounded, color: textCol, size: 34), onPressed: () => widget.ctrl.nextTrack()),
            IconButton(
              icon: Icon(Icons.repeat_one_rounded, color: widget.ctrl.isRepeatOne ? widget.accent : textCol.withValues(alpha: 0.6)),
              onPressed: () {
                widget.ctrl.isRepeatOne = !widget.ctrl.isRepeatOne;
                widget.ctrl.notifyListeners();
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _actionPill(String label, VoidCallback onTap, Color textCol) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: textCol.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(label, style: TextStyle(color: textCol, fontSize: 12, fontWeight: FontWeight.w600)),
      ),
    );
  }
  Widget _buildEqAndVersions(Color textCol) {
    const versions = ['Оригинал', 'Speed Up', 'Slowed', 'Distortion'];
    const freqs = ['31', '62', '125', '250', '500', '1k', '2k', '4k', '8k', '16k'];
    const qualities = [
      ('128', 'Экономия'),
      ('320', 'Стандарт'),
      ('FLAC', 'Лучшее'),
    ];

    return ListView(
      children: [
        Text('Версии звучания', style: TextStyle(color: textCol, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (int i = 0; i < versions.length; i++)
              GestureDetector(
                onTap: () => widget.ctrl.applySoundVersion(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: widget.ctrl.soundVersion == i ? textCol : textCol.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    versions[i],
                    style: TextStyle(
                      color: widget.ctrl.soundVersion == i ? (widget.isLight ? Colors.white : Colors.black) : textCol,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: Text('Эквалайзер • ${freqs[_selectedBand]} Гц', style: TextStyle(color: textCol, fontSize: 15, fontWeight: FontWeight.w700))),
            TextButton.icon(
              onPressed: () => _openAiEqDialog(textCol),
              icon: Icon(Icons.auto_awesome, color: widget.accent, size: 16),
              label: Text('ИИ-настройка', style: TextStyle(color: widget.accent, fontSize: 12.5, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        SizedBox(
          height: 150,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (int i = 0; i < 10; i++)
                Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: RotatedBox(
                          quarterTurns: 3,
                          child: Slider(
                            value: widget.ctrl.eqBands[i].clamp(-6.0, 6.0),
                            min: -6.0,
                            max: 6.0,
                            activeColor: textCol,
                            inactiveColor: textCol.withValues(alpha: 0.2),
                            onChanged: (v) {
                              setState(() {
                                _selectedBand = i;
                                widget.ctrl.eqBands[i] = v;
                              });
                              widget.ctrl.notifyListeners();
                            },
                          ),
                        ),
                      ),
                      Text(freqs[i], style: TextStyle(color: textCol.withValues(alpha: 0.6), fontSize: 9.5)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('Качество звука', style: TextStyle(color: textCol, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final q in qualities)
              Expanded(
                child: GestureDetector(
                  onTap: () => widget.ctrl.setQualityTier(q.$1),
                  child: Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: widget.ctrl.qualityTier == q.$1 ? widget.accent.withValues(alpha: 0.25) : textCol.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: widget.ctrl.qualityTier == q.$1 ? widget.accent : Colors.transparent),
                    ),
                    child: Column(
                      children: [
                        Text(q.$1, style: TextStyle(color: textCol, fontWeight: FontWeight.w800, fontSize: 13)),
                        Text(q.$2, style: TextStyle(color: textCol.withValues(alpha: 0.6), fontSize: 10.5)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  void _openAiEqDialog(Color textCol) {
    if (_aiDeviceCtrl.text.isEmpty && widget.ctrl.connectedHeadset.isNotEmpty) {
      _aiDeviceCtrl.text = widget.ctrl.connectedHeadset;
    }
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: widget.isLight ? Colors.white : const Color(0xFF101524),
        title: Text('✨ ИИ-звукорежиссёр', style: TextStyle(color: textCol, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _aiDeviceCtrl,
              style: TextStyle(color: textCol),
              decoration: InputDecoration(hintText: 'Модель наушников (напр. FreeBuds)', hintStyle: TextStyle(color: textCol.withValues(alpha: 0.45))),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _aiDesireCtrl,
              style: TextStyle(color: textCol),
              decoration: InputDecoration(hintText: 'Чего хочется (бас, вокал, ночь, сцена)', hintStyle: TextStyle(color: textCol.withValues(alpha: 0.45))),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              final curve = DaskayServices.generateAiEqCurve(_aiDeviceCtrl.text, _aiDesireCtrl.text);
              setState(() => widget.ctrl.eqBands = curve);
              widget.ctrl.notifyListeners();
              Navigator.pop(context);
            },
            child: Text('Настроить', style: TextStyle(color: widget.accent, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildLyricsView(Color textCol) {
    final lines = widget.ctrl.currentLyrics;
    final pos = widget.ctrl.position;
    int activeIdx = 0;
    for (int i = 0; i < lines.length; i++) {
      if (pos >= lines[i].time) activeIdx = i;
    }

    double pauseFill = 0.0;
    if (activeIdx + 1 < lines.length) {
      final gap = (lines[activeIdx + 1].time - lines[activeIdx].time).inMilliseconds;
      if (gap > 3500) {
        pauseFill = ((pos - lines[activeIdx].time).inMilliseconds / gap).clamp(0.0, 1.0);
      }
    }

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _langPill('EN', 0, textCol),
            const SizedBox(width: 6),
            _langPill('RU', 1, textCol),
            const SizedBox(width: 6),
            _langPill('EN + RU', 2, textCol),
          ],
        ),
        const SizedBox(height: 10),
        if (pauseFill > 0.02)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int d = 0; d < 3; d++)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: textCol.withValues(alpha: pauseFill > (d + 1) / 3.2 ? 0.95 : 0.22),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: ListView.builder(
            itemCount: lines.length,
            itemBuilder: (ctx, i) {
              final isAct = i == activeIdx;
              final l = lines[i];
              return GestureDetector(
                onTap: () => widget.ctrl.player.seek(l.time),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.ctrl.lyricsLangMode != 1)
                        Text(
                          l.orig,
                          style: TextStyle(
                            color: textCol.withValues(alpha: isAct ? 1.0 : 0.35),
                            fontSize: isAct ? 18 : 15,
                            fontWeight: isAct ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                      if (widget.ctrl.lyricsLangMode != 0 && (l.trans ?? '').isNotEmpty)
                        Text(
                          l.trans!,
                          style: TextStyle(
                            color: widget.accent.withValues(alpha: isAct ? 0.95 : 0.32),
                            fontSize: isAct ? 14 : 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _langPill(String lbl, int m, Color textCol) {
    final sel = widget.ctrl.lyricsLangMode == m;
    return GestureDetector(
      onTap: () => setState(() => widget.ctrl.lyricsLangMode = m),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: sel ? widget.accent.withValues(alpha: 0.25) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(lbl, style: TextStyle(color: textCol, fontSize: 11, fontWeight: FontWeight.w700)),
      ),
    );
  }
}
