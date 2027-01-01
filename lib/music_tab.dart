import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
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

  int soundVersion = 0;
  String qualityTier = '320';
  List<double> eqBands = List.filled(10, 0.0);
  String connectedHeadset = '';
  int sleepMinutesRemaining = 0;
  Timer? _sleepTimer;

  List<LrcLine> currentLyrics = [];
  bool loadingLyrics = false;
  int lyricsLangMode = 2;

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
    recentlyPlayed = List.from(builtIn.take(3));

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

  Future<void> playTrack(DaskayTrack track) async {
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
    currentIndex = (isShuffle && queue.length > 1) ? Random().nextInt(queue.length) : (currentIndex + 1) % queue.length;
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
    final speed = ver == 1 ? 1.24 : (ver == 2 ? 0.82 : (ver == 3 ? 0.96 : 1.0));
    final pitch = ver == 1 ? 1.18 : (ver == 2 ? 0.86 : (ver == 3 ? 0.90 : 1.0));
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
          await Future.delayed(const Duration(milliseconds: 350));
        }
        await player.pause();
        await player.setVolume(1.0);
      }
      notifyListeners();
    });
    notifyListeners();
  }

  Future<void> pickLocalAudioFromPhone() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.audio, allowMultiple: true);
    if (res == null) return;
    for (final f in res.files) {
      final path = f.path;
      if (path == null) continue;
      final cleanName = f.name.replaceAll(RegExp(r'\.(mp3|m4a|wav|flac|ogg)$', caseSensitive: false), '');
      final track = DaskayTrack(id: 'loc_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999)}', title: cleanName, artist: 'Локальный файл • $qualityTier', streamUrl: path, isLocalFile: true, qualityLabel: 'FLAC', durationSec: 180);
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

  const DaskayMusicHubTab({super.key, required this.ctrl, required this.accent, required this.isLight, required this.userName, required this.onShareTrackToChat});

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
    if (mounted) setState(() { _searchResults = res; _searching = false; });
  }

  @override
  Widget build(BuildContext context) {
    final textCol = widget.isLight ? const Color(0xFF0F172A) : Colors.white;
    final h = DateTime.now().hour;
    final greet = h < 6 ? 'Доброй ночи' : (h < 12 ? 'Доброе утро' : (h < 18 ? 'Добрый день' : 'Добрый вечер'));

    return AnimatedBuilder(
      animation: widget.ctrl,
      builder: (context, _) => ListView(
        padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 74, 16, 175),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$greet, ${widget.userName}', style: TextStyle(color: textCol, fontSize: 18, fontWeight: FontWeight.w800)),
                    if (widget.ctrl.connectedHeadset.isNotEmpty)
                      Text('🎧 ${widget.ctrl.connectedHeadset}', style: TextStyle(color: widget.accent, fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.notifications_none_rounded, color: textCol),
                onPressed: () => showModalBottomSheet(
                  context: context,
                  backgroundColor: Colors.transparent,
                  builder: (_) => DaskayGlassBox(
                    accent: widget.accent,
                    isLight: widget.isLight,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Центр уведомлений', style: TextStyle(color: textCol, fontSize: 17, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        for (final n in widget.ctrl.notifications) Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(n, style: TextStyle(color: textCol))),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(children: [_pill('Волна', 0, textCol), const SizedBox(width: 8), _pill('Поиск', 1, textCol), const SizedBox(width: 8), _pill('Медиатека', 2, textCol)]),
          const SizedBox(height: 14),
          if (_subTab == 0) _buildWave(textCol),
          if (_subTab == 1) _buildSearch(textCol),
          if (_subTab == 2) _buildLibrary(textCol),
        ],
      ),
    );
  }

  Widget _pill(String lbl, int i, Color textCol) {
    final sel = _subTab == i;
    return GestureDetector(
      onTap: () => setState(() => _subTab = i),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: sel ? widget.accent.withValues(alpha: 0.25) : textCol.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(16), border: Border.all(color: sel ? widget.accent : Colors.transparent)),
        child: Text(lbl, style: TextStyle(color: textCol, fontSize: 13, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _buildWave(Color textCol) {
    final vibes = ['Synthwave', 'Phonk Night', 'Ambient 432Hz', 'Lo-Fi Chill'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DaskayGlassBox(
          accent: widget.accent,
          isLight: widget.isLight,
          useRealBlur: false,
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
          child: Column(
            children: [
              Text('ЗВУКИ ВАШЕЙ НОЧИ', style: TextStyle(color: textCol.withValues(alpha: 0.7), fontSize: 11.5, letterSpacing: 1.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _orbitChip(vibes[0], textCol),
                  GestureDetector(
                    onTap: () => widget.ctrl.togglePlayPause(),
                    child: Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: [Colors.white, widget.accent]),
                        boxShadow: [BoxShadow(color: widget.accent.withValues(alpha: 0.45), blurRadius: 22)],
                      ),
                      child: Icon(widget.ctrl.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.black, size: 42),
                    ),
                  ),
                  _orbitChip(vibes[1], textCol),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _orbitChip(vibes[2], textCol),
                  const SizedBox(width: 12),
                  _orbitChip(vibes[3], textCol),
                ],
              ),
              const SizedBox(height: 12),
              Text(widget.ctrl.currentTrack?.title ?? 'Запустить поток Daskay', textAlign: TextAlign.center, style: TextStyle(color: textCol, fontSize: 15, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('Недавно слушали', style: TextStyle(color: textCol, fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        for (final t in widget.ctrl.recentlyPlayed) _row(t, textCol),
      ],
    );
  }

  Widget _orbitChip(String tag, Color textCol) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _subTab = 1;
          _searchCtrl.text = tag;
        });
        _doSearch(tag);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: widget.accent.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: widget.accent.withValues(alpha: 0.45)),
        ),
        child: Text(tag, style: TextStyle(color: textCol, fontSize: 11, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _buildSearch(Color textCol) {
    return Column(
      children: [
        TextField(
          controller: _searchCtrl,
          style: TextStyle(color: textCol),
          onSubmitted: _doSearch,
          decoration: InputDecoration(
            hintText: 'Трек или артист...',
            prefixIcon: Icon(Icons.search_rounded, color: widget.accent),
            suffixIcon: IconButton(icon: Icon(Icons.arrow_forward_rounded, color: widget.accent), onPressed: () => _doSearch(_searchCtrl.text)),
            filled: true,
            fillColor: textCol.withValues(alpha: 0.06),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 12),
        if (_searching) CircularProgressIndicator(color: widget.accent) else for (final t in _searchResults) _row(t, textCol),
      ],
    );
  }

  Widget _buildLibrary(Color textCol) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DaskayGlassButton(
          onTap: () => widget.ctrl.pickLocalAudioFromPhone(),
          accent: widget.accent,
          isLight: widget.isLight,
          filled: true,
          child: Center(child: Text('+ Добавить треки с телефона (MP3 / FLAC)', style: TextStyle(color: textCol, fontWeight: FontWeight.w700))),
        ),
        const SizedBox(height: 12),
        for (final t in widget.ctrl.library) _row(t, textCol),
      ],
    );
  }

  Widget _row(DaskayTrack t, Color textCol) {
    final isCur = widget.ctrl.currentTrack?.id == t.id;
    final isSaved = widget.ctrl.isInLibrary(t.id);
    final isOff = widget.ctrl.downloadedTrackIds.contains(t.id) || t.isLocalFile;
    return GestureDetector(
      onTap: () => widget.ctrl.playTrack(t),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(color: isCur ? widget.accent.withValues(alpha: 0.16) : textCol.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: t.artworkUrl != null ? Image.network(t.artworkUrl!, width: 46, height: 46, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _art()) : _art(),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: textCol, fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text('${t.artist} • ${widget.ctrl.qualityTier}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: textCol.withValues(alpha: 0.6), fontSize: 12)),
                ],
              ),
            ),
            IconButton(visualDensity: VisualDensity.compact, icon: Icon(isOff ? Icons.download_done_rounded : Icons.download_rounded, color: isOff ? widget.accent : textCol.withValues(alpha: 0.6), size: 20), onPressed: () => widget.ctrl.downloadTrackOffline(t)),
            IconButton(visualDensity: VisualDensity.compact, icon: Icon(isSaved ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded, color: isSaved ? widget.accent : textCol.withValues(alpha: 0.6), size: 20), onPressed: () => widget.ctrl.toggleLibraryTrack(t)),
          ],
        ),
      ),
    );
  }

  Widget _art() => Container(width: 46, height: 46, color: widget.accent.withValues(alpha: 0.35), child: const Icon(Icons.music_note_rounded, color: Colors.white));
}

class DaskayMusicMiniBar extends StatelessWidget {
  final DaskayMusicHubController ctrl;
  final Color accent;
  final bool isLight;
  final VoidCallback onExpand;

  const DaskayMusicMiniBar({super.key, required this.ctrl, required this.accent, required this.isLight, required this.onExpand});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        final t = ctrl.currentTrack;
        if (t == null) return const SizedBox.shrink();
        final textCol = isLight ? const Color(0xFF0F172A) : Colors.white;
        final isSaved = ctrl.isInLibrary(t.id);
        final progress = ctrl.duration.inMilliseconds > 0 ? (ctrl.position.inMilliseconds / ctrl.duration.inMilliseconds).clamp(0.0, 1.0) : 0.0;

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
                      child: t.artworkUrl != null ? Image.network(t.artworkUrl!, width: 38, height: 38, fit: BoxFit.cover) : Container(width: 38, height: 38, color: accent.withValues(alpha: 0.35), child: const Icon(Icons.music_note, color: Colors.white, size: 20)),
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
                    IconButton(visualDensity: VisualDensity.compact, icon: Icon(isSaved ? Icons.check_rounded : Icons.add_rounded, color: isSaved ? accent : textCol, size: 20), onPressed: () => ctrl.toggleLibraryTrack(t)),
                    IconButton(visualDensity: VisualDensity.compact, icon: Icon(ctrl.isShuffle ? Icons.shuffle_rounded : Icons.repeat_rounded, color: ctrl.isShuffle ? accent : textCol.withValues(alpha: 0.65), size: 19), onPressed: () => ctrl.toggleShuffle()),
                    IconButton(visualDensity: VisualDensity.compact, icon: Icon(ctrl.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, color: textCol, size: 24), onPressed: () => ctrl.togglePlayPause()),
                  ],
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(value: progress, minHeight: 2.5, backgroundColor: textCol.withValues(alpha: 0.12), valueColor: AlwaysStoppedAnimation(accent)),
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

  const DaskayFullMusicPlayerSheet({super.key, required this.ctrl, required this.accent, required this.isLight, required this.onShareTrackToChat});

  @override
  State<DaskayFullMusicPlayerSheet> createState() => _DaskayFullMusicPlayerSheetState();
}

class _DaskayFullMusicPlayerSheetState extends State<DaskayFullMusicPlayerSheet> {
  int _panelMode = 0;
  int _selectedBand = 0;
  final TextEditingController _aiDev = TextEditingController();
  final TextEditingController _aiDes = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.ctrl,
      builder: (context, _) {
        final t = widget.ctrl.currentTrack;
        if (t == null) return const SizedBox.shrink();
        final textCol = widget.isLight ? const Color(0xFF0F172A) : Colors.white;
        final baseBg = widget.isLight ? const Color(0xFFF1F5F9) : const Color(0xFF080B14);
        const versions = ['Оригинал', 'Speed Up', 'Slowed', 'Distortion'];
        const freqs = ['31', '62', '125', '250', '500', '1k', '2k', '4k', '8k', '16k'];

        return Container(
          height: MediaQuery.of(context).size.height * 0.90,
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          decoration: BoxDecoration(
            color: baseBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color.alphaBlend(widget.accent.withValues(alpha: 0.28), baseBg), baseBg],
            ),
          ),
          child: Column(
            children: [
              Container(width: 42, height: 4, decoration: BoxDecoration(color: textCol.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(4))),
              const SizedBox(height: 8),
              Text('Ваше звучание контролирует Daskay приятного прослушивания♥︎', textAlign: TextAlign.center, style: TextStyle(color: textCol.withValues(alpha: 0.8), fontSize: 11.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final m in [(0, 'Трек'), (1, '✦ Эквалайзер'), (2, 'Субтитры')])
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(label: Text(m.$2, style: const TextStyle(fontSize: 12)), selected: _panelMode == m.$1, onSelected: (_) => setState(() => _panelMode = m.$1)),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (_panelMode == 0) ...[
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: t.artworkUrl != null ? Image.network(t.artworkUrl!, fit: BoxFit.cover, width: double.infinity) : Container(color: widget.accent.withValues(alpha: 0.3), child: const Icon(Icons.graphic_eq_rounded, color: Colors.white, size: 84)),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: Text('${t.title} — ${t.artist}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: textCol, fontSize: 16, fontWeight: FontWeight.w800))),
                    IconButton(icon: Icon(Icons.send_rounded, color: widget.accent), onPressed: () { Navigator.pop(context); widget.onShareTrackToChat(t); }),
                  ],
                ),
                Slider(
                  value: widget.ctrl.position.inMilliseconds.toDouble().clamp(0.0, max(1000.0, widget.ctrl.duration.inMilliseconds.toDouble())),
                  min: 0.0,
                  max: max(1000.0, widget.ctrl.duration.inMilliseconds.toDouble()),
                  activeColor: widget.accent,
                  onChanged: (v) => widget.ctrl.player.seek(Duration(milliseconds: v.round())),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(icon: Icon(Icons.skip_previous_rounded, color: textCol, size: 34), onPressed: () => widget.ctrl.prevTrack()),
                    IconButton(icon: Icon(widget.ctrl.isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded, color: textCol, size: 58), onPressed: () => widget.ctrl.togglePlayPause()),
                    IconButton(icon: Icon(Icons.skip_next_rounded, color: textCol, size: 34), onPressed: () => widget.ctrl.nextTrack()),
                  ],
                ),
              ] else if (_panelMode == 1) ...[
                Wrap(
                  spacing: 6,
                  children: [
                    for (int i = 0; i < versions.length; i++)
                      ChoiceChip(label: Text(versions[i]), selected: widget.ctrl.soundVersion == i, onSelected: (_) => widget.ctrl.applySoundVersion(i)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Эквалайзер • ${freqs[_selectedBand]} Гц', style: TextStyle(color: textCol, fontWeight: FontWeight.w700)),
                    TextButton(
                      onPressed: () => showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('✨ ИИ-звукорежиссёр'),
                          content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: _aiDev, decoration: const InputDecoration(hintText: 'Модель наушников')), TextField(controller: _aiDes, decoration: const InputDecoration(hintText: 'Пожелание (бас, вокал, ночь)'))]),
                          actions: [TextButton(onPressed: () { setState(() => widget.ctrl.eqBands = DaskayServices.generateAiEqCurve(_aiDev.text, _aiDes.text)); Navigator.pop(context); }, child: const Text('Настроить'))],
                        ),
                      ),
                      child: Text('✨ ИИ-настройка', style: TextStyle(color: widget.accent)),
                    ),
                  ],
                ),
                SizedBox(
                  height: 60,
                  width: double.infinity,
                  child: CustomPaint(painter: _EqCurvePainter(bands: widget.ctrl.eqBands, accent: widget.accent)),
                ),
                Expanded(
                  child: Row(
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
                                    activeColor: widget.accent,
                                    onChanged: (v) => setState(() {
                                      _selectedBand = i;
                                      widget.ctrl.eqBands[i] = v;
                                    }),
                                  ),
                                ),
                              ),
                              Text(freqs[i], style: TextStyle(color: textCol, fontSize: 9.5)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (final q in ['128', '320', 'FLAC'])
                      ChoiceChip(label: Text(q), selected: widget.ctrl.qualityTier == q, onSelected: (_) => widget.ctrl.setQualityTier(q)),
                  ],
                ),
              ] else ...[
                Expanded(
                  child: widget.ctrl.loadingLyrics
                      ? Center(child: CircularProgressIndicator(color: widget.accent))
                      : ListView.builder(
                          itemCount: widget.ctrl.currentLyrics.length,
                          itemBuilder: (_, i) {
                            final line = widget.ctrl.currentLyrics[i];
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(line.orig, style: TextStyle(color: textCol, fontSize: 16, fontWeight: FontWeight.w800)),
                                  if (line.trans != null && line.trans!.isNotEmpty)
                                    Text(line.trans!, style: TextStyle(color: widget.accent, fontSize: 13.5)),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _EqCurvePainter extends CustomPainter {
  final List<double> bands;
  final Color accent;
  _EqCurvePainter({required this.bands, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    for (int i = 0; i < bands.length; i++) {
      final x = (i / (bands.length - 1)) * size.width;
      final y = size.height * 0.5 - (bands[i] / 6.0) * (size.height * 0.42);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, Paint()..color = accent..style = PaintingStyle.stroke..strokeWidth = 2.5);
  }

  @override
  bool shouldRepaint(covariant _EqCurvePainter old) => true;
}
