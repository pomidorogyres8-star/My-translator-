import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:local_auth/local_auth.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'calls_tab.dart';
import 'dict_tab.dart';
import 'models.dart';
import 'services.dart';
import 'settings_tab.dart';
import 'stickers_rewards.dart';
import 'widgets_extra.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const DaskayGlobalApp());
}

class DaskayGlobalApp extends StatelessWidget {
  const DaskayGlobalApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Daskay',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: const Color(0xFF0A0912)),
      home: const DaskaySplashScreen(),
    );
  }
}

class DaskaySplashScreen extends StatefulWidget {
  const DaskaySplashScreen({super.key});
  @override
  State<DaskaySplashScreen> createState() => _DaskaySplashScreenState();
}

class _DaskaySplashScreenState extends State<DaskaySplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..forward();
    Future.delayed(const Duration(milliseconds: 2300), () {
      if (!mounted) return;
      HapticFeedback.lightImpact();
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 650),
          pageBuilder: (_, __, ___) => const DaskayRootShell(),
          transitionsBuilder: (_, anim, __, child) => FadeTransition(
            opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
            child: ScaleTransition(scale: Tween<double>(begin: 1.06, end: 1.0).animate(anim), child: child),
          ),
        ),
      );
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06060C),
      body: AnimatedBuilder(
        animation: _ctrl,
        builder: (ctx, _) => CustomPaint(
          painter: _CosmicLiquidSplashPainter(_ctrl.value),
          child: Center(
            child: Opacity(
              opacity: (_ctrl.value * 2.2).clamp(0.0, 1.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const DaskayLiveSymbol(symbolType: 'flame', color: Colors.white, size: 46),
                  const SizedBox(height: 16),
                  ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      colors: [Colors.white, const Color(0xFF9B6BFF), Colors.white],
                      stops: [0.0, _ctrl.value, 1.0],
                    ).createShader(bounds),
                    child: const Text(
                      'DASKAY',
                      style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 9),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CosmicLiquidSplashPainter extends CustomPainter {
  final double t;
  _CosmicLiquidSplashPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final waveRadius = size.width * 0.9 * Curves.easeOutExpo.transform(t);
    final fade = (1.0 - t).clamp(0.0, 1.0);

    canvas.drawCircle(
      c,
      waveRadius,
      Paint()
        ..color = const Color(0xFF9B6BFF).withValues(alpha: fade * 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5 * fade,
    );

    for (int orbit = 0; orbit < 3; orbit++) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(orbit * pi / 3 + t * pi * (orbit.isEven ? 1.5 : -1.5));
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 170 + orbit * 34, height: 68 + orbit * 14),
        Paint()
          ..color = (orbit == 1 ? Colors.white : const Color(0xFF9B6BFF)).withValues(alpha: 0.25 + 0.35 * sin(t * pi))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      canvas.restore();
    }

    final rnd = Random(42);
    for (int i = 0; i < 65; i++) {
      final ang = rnd.nextDouble() * 2 * pi;
      final dist = (40 + rnd.nextDouble() * 240) * Curves.easeOut.transform(t);
      final pt = Offset(c.dx + cos(ang) * dist, c.dy + sin(ang) * dist);
      canvas.drawCircle(pt, 1.5 + (i % 3) * 0.6, Paint()..color = Colors.white.withValues(alpha: (0.2 + 0.7 * sin(t * pi)).clamp(0.0, 1.0)));
    }
  }

  @override
  bool shouldRepaint(covariant _CosmicLiquidSplashPainter old) => old.t != t;
}
class DaskayRootShell extends StatefulWidget {
  const DaskayRootShell({super.key});
  @override
  State<DaskayRootShell> createState() => _DaskayRootShellState();
}

class _DaskayRootShellState extends State<DaskayRootShell> with TickerProviderStateMixin {
  bool _loading = true;
  bool _registered = false;
  bool _locked = false;

  String _myName = 'Daskay';
  String _myTag = '@daskay';
  String _myBio = '';
  String _activeBadge = '';
  String? _avatarPath;
  String? _bannerPath;
  int _avatarPreset = 0;
  int _avatarTint = 0;
  int _frameStyle = 2;
  int _avatarAlign = 0;
  bool _isOrigin = false;
  bool _isRu = true;
  bool _ghostMode = false;
  String _appPin = '';
  String _decoyPin = '';
  bool _biometricEnabled = false;

  Color _bgColor = const Color(0xFF0A0912);
  Color _enBubbleColor = const Color(0xFF161426);
  Color _ruBubbleColor = const Color(0xFF231D3D);
  Color _topColor = const Color(0xFF9B6BFF);
  bool _circadianAuto = false;
  int _surfaceMaterial = 0;
  int _wallpaperStyle = 0;
  int _transitionAnim = 0;
  int _bubbleShape = 0;
  double _cardRadius = 22.0;
  double _borderWidth = 1.15;
  double _glassOpacity = 0.08;
  int _textStyleMode = 0;
  double _fontSize = 14.5;
  double _speechRate = 0.52;
  bool _nightWhisper = false;
  int _translationStyle = 0;

  int _navIndex = 0;
  String? _activeThreadId;
  bool _simpleMode = false;
  bool _plusBarOpen = false;
  int _aiPersonaMode = 0;
  int _totalMessages = 0;
  int _totalWords = 0;
  String _studyNotes = '';
  List<String> _customStickers = [];
  List<DaskayChatThread> _threads = [];
  List<ChatMessage> _messages = [];
  List<DaskayStory> _stories = [];

  bool _layoutEditMode = false;
  int _selectedWidgetSlot = 0;
  bool _dpadCollapsed = false;
  final List<Offset> _widgetOffsets = [Offset.zero, Offset.zero, Offset.zero];

  final AudioPlayer _musicPlayer = AudioPlayer();
  bool _playerExpanded = false;
  bool _isPlayingMusic = false;
  DaskayTrack _currentTrack = DaskayServices.builtInStudioTracks.first;
  List<DaskayTrack> _searchTracks = DaskayServices.builtInStudioTracks;
  int _audioFxMode = 0;
  Timer? _audio8dTimer;
  final List<TrackComment> _trackComments = [
    const TrackComment(id: 'c1', trackId: 'amb_0', author: '@daskayglobal', timecode: '00:24', orig: 'Кристальный студийный саб-бас', trans: 'Crystal studio sub-bass'),
  ];

  bool _inCall = false;
  String _callPeerName = 'Test';
  String _callPeerTag = '@sandbox';
  bool _callWithVideo = true;
  bool _callIsWorld = false;

  final FlutterTts _tts = FlutterTts();
  final SpeechToText _speech = SpeechToText();
  bool _isListening = false;

  final TextEditingController _inputCtrl = TextEditingController();
  final TextEditingController _musicSearchCtrl = TextEditingController();
  final TextEditingController _pinVerifyCtrl = TextEditingController();

  late AnimationController _bgAnimCtrl;
  late AnimationController _shatterCtrl;

  @override
  void initState() {
    super.initState();
    _bgAnimCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat(reverse: true);
    _shatterCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 780));
    _loadState();
  }

  @override
  void dispose() {
    _bgAnimCtrl.dispose();
    _shatterCtrl.dispose();
    _audio8dTimer?.cancel();
    _musicPlayer.dispose();
    _tts.stop();
    _speech.stop();
    _inputCtrl.dispose();
    _musicSearchCtrl.dispose();
    _pinVerifyCtrl.dispose();
    super.dispose();
  }


  Future<void> _loadState() async {
    final p = await SharedPreferences.getInstance();
    _registered = p.getBool('dask_registered') ?? false;
    _myName = p.getString('my_name') ?? 'Daskay';
    _myTag = p.getString('my_tag') ?? '@daskay';
    _myBio = p.getString('my_bio') ?? '';
    _activeBadge = p.getString('active_badge') ?? '';
    _avatarPath = p.getString('avatar_path');
    _bannerPath = p.getString('banner_path');
    _avatarPreset = p.getInt('avatar_preset') ?? 0;
    _avatarTint = p.getInt('avatar_tint') ?? 0;
    _frameStyle = p.getInt('frame_style') ?? 2;
    _avatarAlign = p.getInt('avatar_align') ?? 0;
    _isOrigin = p.getBool('is_origin') ?? false;
    _isRu = p.getBool('is_ru') ?? true;
    _ghostMode = p.getBool('ghost_mode') ?? false;
    _appPin = p.getString('app_pin') ?? '';
    _decoyPin = p.getString('decoy_pin') ?? '';
    _biometricEnabled = p.getBool('bio_auth') ?? false;

    _bgColor = Color(p.getInt('bg_color') ?? 0xFF0A0912);
    _enBubbleColor = Color(p.getInt('en_color') ?? 0xFF161426);
    _ruBubbleColor = Color(p.getInt('ru_color') ?? 0xFF231D3D);
    _topColor = Color(p.getInt('top_color') ?? 0xFF9B6BFF);
    _circadianAuto = p.getBool('circadian_auto') ?? false;
    _surfaceMaterial = p.getInt('surface_material') ?? 0;
    _wallpaperStyle = p.getInt('wallpaper_style') ?? 0;
    _transitionAnim = p.getInt('transition_anim') ?? 0;
    _bubbleShape = p.getInt('bubble_shape') ?? 0;
    _cardRadius = p.getDouble('card_radius') ?? 22.0;
    _borderWidth = p.getDouble('border_width') ?? 1.15;
    _glassOpacity = p.getDouble('glass_opacity') ?? 0.08;
    _textStyleMode = p.getInt('text_style') ?? 0;
    _fontSize = p.getDouble('font_size') ?? 14.5;
    _speechRate = p.getDouble('speech_rate') ?? 0.52;
    _nightWhisper = p.getBool('night_whisper') ?? false;
    _translationStyle = p.getInt('tr_style') ?? 0;
    _totalMessages = p.getInt('total_msgs') ?? 0;
    _totalWords = p.getInt('total_words') ?? 0;
    _studyNotes = p.getString('study_notes') ?? '';
    _customStickers = p.getStringList('custom_stickers') ?? [];

    final rawThreads = p.getString('dask_threads');
    if (rawThreads != null) {
      _threads = (jsonDecode(rawThreads) as List).map((e) => DaskayChatThread.fromJson(e)).toList();
    }
    if (_threads.isEmpty) {
      _threads = [
        DaskayChatThread(id: 'guide', title: 'Daskay Guide • Гид', tag: '@guide', subtitle: 'Ознакомление с функциями', avatarPreset: 0, avatarTint: 0, frameStyle: 2, kind: 'bot', botType: 'guide', isPinned: true, streakDays: 1),
        DaskayChatThread(id: 'alter', title: 'Alter Daskay ✦', tag: '@alter', subtitle: 'Умный ИИ-напарник (4 режима)', avatarPreset: 4, avatarTint: 1, frameStyle: 1, kind: 'bot', botType: 'alter', isPinned: true, streakDays: 1),
        DaskayChatThread(id: 'saved', title: 'Избранное ☆', tag: '@saved', subtitle: 'Личное облако и капсулы времени', avatarPreset: 2, avatarTint: 2, frameStyle: 0, kind: 'direct', isPinned: true),
        DaskayChatThread(id: 'sandbox', title: 'Тест • Sandbox ✦', tag: '@sandbox', subtitle: 'Проверка перевода в чате и звонке', avatarPreset: 6, avatarTint: 3, frameStyle: 1, kind: 'direct', streakDays: 3),
      ];
    }

    final rawMsgs = p.getString('dask_messages');
    if (rawMsgs != null) {
      _messages = (jsonDecode(rawMsgs) as List).map((e) => ChatMessage.fromJson(e)).toList();
    }
    if (_messages.isEmpty) {
      _messages = [
        ChatMessage(id: 'g1', chatId: 'guide', orig: 'Добро пожаловать в Daskay Global v2.0! Здесь перевод работает везде: в чатах, голосовых, видеокружках, камере и звонках.', trans: 'Welcome to Daskay Global v2.0! Translation works everywhere: chats, voice, video notes, camera and calls.', isEn: false, senderTag: '@guide', senderName: 'Daskay Guide'),
        ChatMessage(id: 's1', chatId: 'sandbox', orig: 'Hey! Try sending any message, voice note, sticker or start a video call right from the top bar.', trans: 'Привет! Попробуй отправить сообщение, голос, стикер или начать видеозвонок сверху.', isEn: true, senderTag: '@sandbox', senderName: 'Тест • Sandbox'),
      ];
    }

    if (_stories.isEmpty) {
      _stories = [
        DaskayStory(
          id: 'st_official',
          authorName: 'Daskay',
          authorTag: '@daskayglobal',
          avatarPreset: 0,
          avatarTint: 0,
          captionOrig: 'Обновление v2.0: 3D Жидкое стекло, живые огоньки, Hi-Fi плеер Lane и Видеосвязь с переводом!',
          captionTrans: 'Update v2.0: 3D Liquid Glass, live streaks, Lane Hi-Fi player & translated video calls!',
          cardAccent: const Color(0xFF9B6BFF),
          expiresAt: DateTime.now().add(const Duration(hours: 24)).millisecondsSinceEpoch,
        ),
      ];
    }

    _locked = _appPin.isNotEmpty || _biometricEnabled;
    setState(() => _loading = false);
    if (_biometricEnabled) _tryBiometricUnlock();
    if (_registered) _requestInitialPermissions();
  }



  Future<void> _requestInitialPermissions() async {
    await [Permission.microphone, Permission.camera, Permission.contacts].request();
  }

  Future<void> _tryBiometricUnlock() async {
    try {
      final auth = LocalAuthentication();
      final ok = await auth.authenticate(localizedReason: _isRu ? 'Вход в Daskay' : 'Unlock Daskay');
      if (ok && mounted) setState(() => _locked = false);
    } catch (_) {}
  }

  Future<void> _saveState() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('dask_registered', _registered);
    await p.setString('my_name', _myName);
    await p.setString('my_tag', _myTag);
    await p.setString('my_bio', _myBio);
    await p.setString('active_badge', _activeBadge);
    if (_avatarPath != null) await p.setString('avatar_path', _avatarPath!);
    if (_bannerPath != null) await p.setString('banner_path', _bannerPath!);
    await p.setInt('avatar_preset', _avatarPreset);
    await p.setInt('avatar_tint', _avatarTint);
    await p.setInt('frame_style', _frameStyle);
    await p.setInt('avatar_align', _avatarAlign);
    await p.setBool('is_origin', _isOrigin);
    await p.setBool('is_ru', _isRu);
    await p.setBool('ghost_mode', _ghostMode);
    await p.setString('app_pin', _appPin);
    await p.setString('decoy_pin', _decoyPin);
    await p.setBool('bio_auth', _biometricEnabled);
    await p.setInt('bg_color', _bgColor.toARGB32());
    await p.setInt('en_color', _enBubbleColor.toARGB32());
    await p.setInt('ru_color', _ruBubbleColor.toARGB32());
    await p.setInt('top_color', _topColor.toARGB32());
    await p.setBool('circadian_auto', _circadianAuto);
    await p.setInt('surface_material', _surfaceMaterial);
    await p.setInt('wallpaper_style', _wallpaperStyle);
    await p.setInt('transition_anim', _transitionAnim);
    await p.setInt('bubble_shape', _bubbleShape);
    await p.setDouble('card_radius', _cardRadius);
    await p.setDouble('border_width', _borderWidth);
    await p.setDouble('glass_opacity', _glassOpacity);
    await p.setInt('text_style', _textStyleMode);
    await p.setDouble('font_size', _fontSize);
    await p.setDouble('speech_rate', _speechRate);
    await p.setBool('night_whisper', _nightWhisper);
    await p.setInt('tr_style', _translationStyle);
    await p.setInt('total_msgs', _totalMessages);
    await p.setInt('total_words', _totalWords);
    await p.setString('study_notes', _studyNotes);
    await p.setStringList('custom_stickers', _customStickers);
    await p.setString('dask_threads', jsonEncode(_threads.map((e) => e.toJson()).toList()));
    await p.setString('dask_messages', jsonEncode(_messages.map((e) => e.toJson()).toList()));
  }
  Future<void> _playTrack(DaskayTrack tr) async {
    setState(() {
      _currentTrack = tr;
      _isPlayingMusic = true;
    });
    try {
      await _musicPlayer.stop();
      if (tr.sourceType == 'ambient') {
        final path = await DaskayServices.generateAmbientWav(int.tryParse(tr.streamUrl) ?? 0);
        await _musicPlayer.setFilePath(path);
      } else {
        await _musicPlayer.setUrl(tr.streamUrl);
      }
      await _musicPlayer.setLoopMode(LoopMode.one);
      await _applyAudioFx(_audioFxMode);
      await _musicPlayer.play();
    } catch (_) {}
  }

  Future<void> _applyAudioFx(int mode) async {
    _audio8dTimer?.cancel();
    setState(() => _audioFxMode = mode);
    try {
      if (mode == 1) {
        await _musicPlayer.setSpeed(0.84);
        await _musicPlayer.setPitch(0.86);
      } else if (mode == 2) {
        await _musicPlayer.setSpeed(1.22);
        await _musicPlayer.setPitch(1.18);
      } else if (mode == 4) {
        await _musicPlayer.setSpeed(1.08);
        await _musicPlayer.setPitch(1.02);
      } else {
        await _musicPlayer.setSpeed(1.0);
        await _musicPlayer.setPitch(1.0);
      }
      if (mode == 3) {
        double phase = 0.0;
        _audio8dTimer = Timer.periodic(const Duration(milliseconds: 90), (_) {
          phase += 0.14;
          final vol = 0.72 + 0.28 * sin(phase);
          _musicPlayer.setVolume(vol.clamp(0.45, 1.0));
        });
      } else {
        await _musicPlayer.setVolume(1.0);
      }
    } catch (_) {}
  }

  Future<void> _toggleMusicPlayPause() async {
    HapticFeedback.selectionClick();
    if (_isPlayingMusic) {
      await _musicPlayer.pause();
      setState(() => _isPlayingMusic = false);
    } else {
      if (_musicPlayer.audioSource == null) {
        await _playTrack(_currentTrack);
      } else {
        await _musicPlayer.play();
        setState(() => _isPlayingMusic = true);
      }
    }
  }

  Future<String> _translateAuto(String text, bool fromEn) async {
    final cached = await DaskayServices.getCachedTranslation(text);
    if (cached != null && cached.isNotEmpty) return cached;
    final sl = fromEn ? 'en' : 'ru';
    final tl = fromEn ? 'ru' : 'en';
    final g = await DaskayServices.translateGoogle(text, sl, tl, style: _translationStyle);
    if (g != null && g.isNotEmpty) return g;
    final mm = await DaskayServices.translateMyMemory(text, sl, tl);
    if (mm != null && mm.isNotEmpty) return mm;
    return DaskayServices.translateBuiltInOffline(text, fromEn) ?? text;
  }

  Future<void> _speakText(String text, bool isEn) async {
    await _tts.stop();
    await _tts.setLanguage(isEn ? 'en-US' : 'ru-RU');
    await _tts.setSpeechRate(_nightWhisper ? 0.42 : _speechRate);
    await _tts.setVolume(_nightWhisper ? 0.45 : 1.0);
    await _tts.speak(text);
  }

  void _bumpStreak(String chatId) {
    final idx = _threads.indexWhere((t) => t.id == chatId);
    if (idx == -1) return;
    final now = DateTime.now();
    final dayKey = now.year * 1000 + now.difference(DateTime(now.year, 1, 1)).inDays;
    final th = _threads[idx];
    if (th.lastStreakDayKey != dayKey) {
      th.streakDays = (th.lastStreakDayKey == dayKey - 1 || th.streakDays == 0) ? th.streakDays + 1 : 1;
      th.lastStreakDayKey = dayKey;
    }
  }

  Future<void> _sendMessage(String raw, {String msgType = 'text', String? extraPath, int? unlockAtMs}) async {
    final text = raw.trim();
    if (text.isEmpty && extraPath == null) return;
    if (text.isNotEmpty && DaskayServices.containsForbiddenHarmOrThreat(text)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(backgroundColor: Colors.redAccent, content: Text('Заблокировано правилами 16+. Помощь: 8-800-2000-122 / 112')),
        );
      }
      return;
    }

    final targetChat = _navIndex == 4 ? 'translator' : (_activeThreadId ?? 'saved');
    final isEn = DaskayServices.detectIsEnglish(text);
    final trans = (text.isNotEmpty && msgType != 'sticker' && msgType != 'emoji_anim')
        ? await _translateAuto(text, isEn)
        : '';

    final msg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      chatId: targetChat,
      orig: text,
      trans: trans,
      isEn: isEn,
      type: msgType,
      extra: extraPath,
      unlockAt: unlockAtMs,
      senderTag: _myTag,
      senderName: _myName,
    );

    setState(() {
      _messages.add(msg);
      _totalMessages++;
      _totalWords += text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
      _bumpStreak(targetChat);
      final tIdx = _threads.indexWhere((t) => t.id == targetChat);
      if (tIdx != -1) {
        _threads[tIdx].subtitle = text.isNotEmpty ? text : (msgType == 'sticker' ? 'Стикер' : 'Медиа');
      }
    });
    await _saveState();

    if (_navIndex == 4 && trans.isNotEmpty) {
      await _speakText(trans, !isEn);
    } else if (targetChat == 'alter' && text.isNotEmpty) {
      final reply = await DaskayServices.askAlterDaskayWithMemory(
        _messages.where((m) => m.chatId == 'alter').toList(),
        text,
        _isRu,
        personaMode: _aiPersonaMode,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(ChatMessage(
          id: '${DateTime.now().millisecondsSinceEpoch}_ai',
          chatId: 'alter',
          orig: reply,
          trans: '',
          isEn: !_isRu,
          senderTag: '@alter',
          senderName: 'Alter Daskay',
        ));
      });
      await _saveState();
    } else if (targetChat == 'sandbox' && text.isNotEmpty) {
      final enInput = isEn ? text : trans;
      final replyEn = await DaskayServices.askSandboxTestBot(
        _messages.where((m) => m.chatId == 'sandbox').toList(),
        enInput,
      );
      final replyRu = await _translateAuto(replyEn, true);
      if (!mounted) return;
      setState(() {
        _messages.add(ChatMessage(
          id: '${DateTime.now().millisecondsSinceEpoch}_sb',
          chatId: 'sandbox',
          orig: replyEn,
          trans: replyRu,
          isEn: true,
          senderTag: '@sandbox',
          senderName: 'Тест • Sandbox',
        ));
      });
      await _saveState();
    }
  }

  Future<void> _startVoiceInput(bool enMode) async {
    HapticFeedback.selectionClick();
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }
    final ok = await _speech.initialize();
    if (!ok) return;
    setState(() => _isListening = true);
    await _speech.listen(
      localeId: enMode ? 'en_US' : 'ru_RU',
      pauseFor: const Duration(seconds: 3),
      onResult: (r) {
        if (r.finalResult) {
          setState(() => _isListening = false);
          if (r.recognizedWords.trim().isNotEmpty) {
            _sendMessage(r.recognizedWords.trim(), msgType: 'voice');
          }
        }
      },
    );
  }


  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(backgroundColor: Color(0xFF0A0912), body: Center(child: CircularProgressIndicator()));
    }
    if (!_registered) {
      return DaskayAuthScreen(
        accent: _topColor,
        isRu: _isRu,
        onAuthenticated: ({
          required String name, required String tag, required String bio, required String pin,
          required int avatarPreset, required int avatarTint, required bool isRuLang,
          String? loadedBadge, String? loadedTrack, bool loadedOrigin = false,
        }) {
          setState(() {
            _myName = name;
            _myTag = tag;
            _myBio = bio;
            _appPin = pin;
            _avatarPreset = avatarPreset;
            _avatarTint = avatarTint;
            _isRu = isRuLang;
            if (loadedBadge != null) _activeBadge = loadedBadge;
            _isOrigin = loadedOrigin;
            _registered = true;
          });
          _saveState();
          _requestInitialPermissions();
        },
      );
    }

    final activeBg = _circadianAuto ? DaskayServices.computeCircadianPalette(DateTime.now())[0] : _bgColor;
    final activeAccent = _circadianAuto ? DaskayServices.computeCircadianPalette(DateTime.now())[1] : _topColor;
    final isLight = activeBg.computeLuminance() > 0.45;
    final txt = isLight ? const Color(0xFF11131C) : Colors.white;

    if (_locked) {
      return Scaffold(
        backgroundColor: activeBg,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: DaskayGlassBox(
              accent: activeAccent,
              isLight: isLight,
              surfaceMaterial: _surfaceMaterial,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DaskayLiveSymbol(symbolType: 'crystal', color: activeAccent, size: 36),
                  const SizedBox(height: 12),
                  Text(_isRu ? 'Daskay Защищён' : 'Daskay Locked', style: TextStyle(color: txt, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pinVerifyCtrl,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: txt, fontSize: 22, letterSpacing: 8),
                    decoration: const InputDecoration(hintText: '••••', border: InputBorder.none),
                    onChanged: (v) {
                      if (v == _appPin) {
                        _pinVerifyCtrl.clear();
                        setState(() => _locked = false);
                      }
                    },
                  ),
                  if (_biometricEnabled)
                    DaskayButton(
                      accent: activeAccent,
                      onTap: _tryBiometricUnlock,
                      child: Text(_isRu ? 'Войти по отпечатку / Face ID' : 'Unlock with Biometrics'),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: !_inCall && _activeThreadId == null && _navIndex == 0 && !_playerExpanded && !_layoutEditMode,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        setState(() {
          if (_inCall) {
            _inCall = false;
          } else if (_layoutEditMode) {
            _layoutEditMode = false;
          } else if (_playerExpanded) {
            _playerExpanded = false;
          } else if (_activeThreadId != null) {
            _activeThreadId = null;
            _plusBarOpen = false;
          } else if (_navIndex != 0) {
            _navIndex = 0;
          }
        });
      },
      child: Scaffold(
        backgroundColor: activeBg,
        body: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _bgAnimCtrl,
                builder: (ctx, _) => CustomPaint(
                  painter: DaskayLivingBackgroundPainter(
                    styleIndex: _wallpaperStyle,
                    accent: activeAccent,
                    isLight: isLight,
                    phase: _bgAnimCtrl.value,
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  if (_layoutEditMode) _buildLayoutEditorTopBanner(txt, activeAccent),
                  if (_navIndex != 3) _buildTopMusicAndLiteRow(txt, activeAccent, isLight),
                  if (_playerExpanded && _navIndex != 3) _buildExpandedLanePlayer(txt, activeAccent, isLight),
                  if (_navIndex == 0 && _activeThreadId == null && !_inCall)
                    _buildChatsActionStrip(txt, activeAccent, isLight),
                  Expanded(
                    child: _inCall
                        ? DaskayCallOverlay(
                            peerName: _callPeerName,
                            peerTag: _callPeerTag,
                            startWithVideo: _callWithVideo,
                            isWorldStage: _callIsWorld,
                            accent: activeAccent,
                            isLight: isLight,
                            surfaceMaterial: _surfaceMaterial,
                            isRu: _isRu,
                            onTranslate: _translateAuto,
                            onSpeak: _speakText,
                            onClose: () => setState(() => _inCall = false),
                          )
                        : _buildAnimatedMainBody(txt, activeAccent, isLight, activeBg),
                  ),
                ],
              ),
            ),
            if (!_inCall) _buildSlidingLiquidBottomDock(txt, activeAccent, isLight),
            if (_layoutEditMode) _buildCollapsibleDpad(txt, activeAccent, isLight),
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _shatterCtrl,
                  builder: (ctx, _) => CustomPaint(
                    painter: LiquidGlassShatterPainter(progress: _shatterCtrl.value, accent: activeAccent),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildTopMusicAndLiteRow(Color txt, Color accent, bool isLight) {
    return Transform.translate(
      offset: _widgetOffsets[1],
      child: GestureDetector(
        onTap: _layoutEditMode ? () => setState(() => _selectedWidgetSlot = 1) : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: GestureDetector(
                  onTap: () => setState(() => _playerExpanded = !_playerExpanded),
                  child: DaskayGlassBox(
                    accent: accent,
                    isLight: isLight,
                    surfaceMaterial: _surfaceMaterial,
                    glow: _layoutEditMode && _selectedWidgetSlot == 1,
                    radius: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: _toggleMusicPlayPause,
                          child: Icon(_isPlayingMusic ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded, color: accent, size: 22),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _currentTrack.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: txt, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: accent.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
                          child: Text(_currentTrack.qualityLabel, style: TextStyle(color: accent, fontSize: 9, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              DaskayButton(
                accent: accent,
                primary: _simpleMode,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                onTap: () {
                  HapticFeedback.mediumImpact();
                  _shatterCtrl.forward(from: 0.0);
                  setState(() => _simpleMode = !_simpleMode);
                },
                child: Text(_simpleMode ? 'Full' : 'Lite', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpandedLanePlayer(Color txt, Color accent, bool isLight) {
    final fxNames = ['Original', 'Slowed', 'Speed Up', '8D Audio', 'Hardtek'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
      child: DaskayGlassBox(
        accent: accent,
        isLight: isLight,
        surfaceMaterial: _surfaceMaterial,
        radius: 22,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _musicSearchCtrl,
                    style: TextStyle(color: txt, fontSize: 12),
                    decoration: InputDecoration(
                      hintText: _isRu ? 'Поиск треков Hi-Fi...' : 'Search Hi-Fi tracks...',
                      hintStyle: TextStyle(color: txt.withValues(alpha: 0.4), fontSize: 11),
                      isDense: true,
                      border: InputBorder.none,
                    ),
                    onSubmitted: (q) async {
                      final res = await DaskayServices.searchFullTracksInApp(q);
                      if (mounted) setState(() => _searchTracks = res);
                    },
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.comment_outlined, color: accent, size: 19),
                  onPressed: () => _openTrackCommentsSheet(txt, accent),
                ),
              ],
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(fxNames.length, (i) => Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: DaskayButton(
                    accent: accent,
                    primary: _audioFxMode == i,
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    onTap: () => _applyAudioFx(i),
                    child: Text(fxNames[i], style: const TextStyle(fontSize: 10)),
                  ),
                )),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 36,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _searchTracks.length,
                itemBuilder: (ctx, i) {
                  final t = _searchTracks[i];
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: DaskayButton(
                      accent: accent,
                      primary: _currentTrack.id == t.id,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      onTap: () => _playTrack(t),
                      child: Text('${t.title} (${t.qualityLabel})', style: const TextStyle(fontSize: 10)),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
  void _openTrackCommentsSheet(Color txt, Color accent) {
    final cCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0E0D1B),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${_isRu ? 'Эмоции' : 'Vibes'}: ${_currentTrack.title}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 10),
              SizedBox(
                height: 140,
                child: ListView(
                  children: _trackComments.map((c) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text('${c.author} [${c.timecode}]: ${c.orig}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  )).toList(),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: cCtrl,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                      decoration: InputDecoration(hintText: _isRu ? 'Написать...' : 'Write...', hintStyle: const TextStyle(color: Colors.white38)),
                    ),
                  ),
                  DaskayButton(
                    accent: accent,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    onTap: () async {
                      if (cCtrl.text.trim().isEmpty) return;
                      final orig = cCtrl.text.trim();
                      final tr = await _translateAuto(orig, DaskayServices.detectIsEnglish(orig));
                      setLocal(() {
                        _trackComments.add(TrackComment(id: DateTime.now().toString(), trackId: _currentTrack.id, author: _myTag, timecode: '01:05', orig: orig, trans: tr));
                      });
                      cCtrl.clear();
                    },
                    child: const Text('OK', style: TextStyle(fontSize: 11)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatsActionStrip(Color txt, Color accent, bool isLight) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _navIndex = 4),
              child: DaskayGlassBox(
                accent: accent,
                isLight: isLight,
                surfaceMaterial: _surfaceMaterial,
                radius: 18,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_isRu ? 'Переводчик' : 'Translator', style: TextStyle(color: txt, fontSize: 12, fontWeight: FontWeight.bold)),
                    Text(_isRu ? 'Translator' : 'Переводчик', style: TextStyle(color: txt.withValues(alpha: 0.45), fontSize: 9)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _openUsernameSearchAndCreateSheet(txt, accent),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.18),
                border: Border.all(color: Colors.white.withValues(alpha: 0.45), width: 1.2),
              ),
              child: Icon(Icons.search_rounded, color: txt, size: 21),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => setState(() => _activeThreadId = 'alter'),
            child: DaskayGlassBox(
              accent: accent,
              isLight: isLight,
              surfaceMaterial: _surfaceMaterial,
              glow: true,
              radius: 18,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  DaskayLiveSymbol(symbolType: 'star', color: accent, size: 18),
                  const SizedBox(width: 6),
                  Text('AI', style: TextStyle(color: txt, fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openUsernameSearchAndCreateSheet(Color txt, Color accent) {
    final searchCtrl = TextEditingController();
    DaskayUserCard? foundCard;
    bool searched = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0E0D1B),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: EdgeInsets.fromLTRB(16, 14, 16, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_isRu ? 'Поиск по @username' : 'Search @username', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: searchCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(hintText: '@username', hintStyle: TextStyle(color: Colors.white38)),
                    ),
                  ),
                  DaskayButton(
                    accent: accent,
                    onTap: () async {
                      final res = await DaskayServices.findUserByTag(searchCtrl.text);
                      setLocal(() {
                        foundCard = res;
                        searched = true;
                      });
                    },
                    child: Text(_isRu ? 'Найти' : 'Find', style: const TextStyle(fontSize: 12)),
                  ),
                ],
              ),
              if (searched) ...[
                const SizedBox(height: 10),
                if (foundCard != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: DaskayMascotAvatar(presetIndex: foundCard!.avatarPreset, tintIndex: foundCard!.avatarTint, frameStyle: foundCard!.frameStyle, radius: 20, accent: accent),
                    title: Text(foundCard!.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    subtitle: Text(foundCard!.tag, style: TextStyle(color: accent, fontSize: 12)),
                    trailing: DaskayButton(
                      accent: accent,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      onTap: () {
                        final c = foundCard!;
                        final id = 'chat_${c.tag}';
                        if (!_threads.any((t) => t.id == id)) {
                          _threads.add(DaskayChatThread(
                            id: id,
                            title: c.name,
                            tag: c.tag,
                            subtitle: c.bio,
                            avatarPreset: c.avatarPreset,
                            avatarTint: c.avatarTint,
                            frameStyle: c.frameStyle,
                            kind: c.isChannel ? 'channel' : 'direct',
                            subscribersCount: c.isChannel ? 1420 : 1,
                          ));
                        }
                        Navigator.pop(ctx);
                        setState(() => _activeThreadId = id);
                        _saveState();
                      },
                      child: Text(foundCard!.isChannel ? (_isRu ? 'Открыть' : 'Open') : (_isRu ? 'Чат' : 'Chat'), style: const TextStyle(fontSize: 11)),
                    ),
                  )
                else
                  Text(_isRu ? 'Не найдено' : 'Not found', style: const TextStyle(color: Colors.white54, fontSize: 12)),
              ],
              const Divider(color: Colors.white12, height: 22),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  DaskayButton(
                    accent: accent,
                    primary: false,
                    onTap: () {
                      Navigator.pop(ctx);
                      _openCreateGroupOrChannelDialog(isChannel: false, accent: accent);
                    },
                    child: Text(_isRu ? '+ Группа' : '+ Group', style: const TextStyle(fontSize: 12)),
                  ),
                  DaskayButton(
                    accent: accent,
                    primary: false,
                    onTap: () {
                      Navigator.pop(ctx);
                      _openCreateGroupOrChannelDialog(isChannel: true, accent: accent);
                    },
                    child: Text(_isRu ? '+ Канал' : '+ Channel', style: const TextStyle(fontSize: 12)),
                  ),
                  DaskayButton(
                    accent: accent,
                    primary: false,
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() {
                        _callPeerName = _isRu ? 'Мировой эфир' : 'World Stage';
                        _callPeerTag = '@world';
                        _callWithVideo = false;
                        _callIsWorld = true;
                        _inCall = true;
                      });
                    },
                    child: Text(_isRu ? 'Мировой эфир' : 'World Stage', style: const TextStyle(fontSize: 12)),
                  ),
                  DaskayButton(
                    accent: accent,
                    primary: false,
                    onTap: () {
                      Navigator.pop(ctx);
                      _openPhoneContactsInviteSheet(accent);
                    },
                    child: Text(_isRu ? 'Контакты' : 'Contacts', style: const TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
  void _openCreateGroupOrChannelDialog({required bool isChannel, required Color accent}) {
    final titleCtrl = TextEditingController();
    final tagCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF141322),
        title: Text(isChannel ? (_isRu ? 'Новый канал' : 'New Channel') : (_isRu ? 'Новая группа' : 'New Group'), style: const TextStyle(color: Colors.white, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: _isRu ? 'Название' : 'Title')),
            TextField(controller: tagCtrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: '@username')),
            TextField(controller: descCtrl, maxLength: 120, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: _isRu ? 'Описание' : 'Description')),
          ],
        ),
        actions: [
          DaskayButton(
            accent: accent,
            onTap: () async {
              final title = titleCtrl.text.trim().isEmpty ? (isChannel ? 'Мой канал' : 'Новая группа') : titleCtrl.text.trim();
              final tag = DaskayServices.cleanTag(tagCtrl.text.trim().isEmpty ? 'channel_${Random().nextInt(999)}' : tagCtrl.text.trim());
              final id = 'room_${DateTime.now().millisecondsSinceEpoch}';
              final th = DaskayChatThread(
                id: id,
                title: title,
                tag: tag,
                subtitle: descCtrl.text.trim(),
                kind: isChannel ? 'channel' : 'group',
                ownerTag: _myTag,
                avatarPreset: isChannel ? 1 : 3,
                avatarTint: 2,
                frameStyle: 2,
              );
              await DaskayServices.registerOrLoginUser(
                card: DaskayUserCard(tag: tag, name: title, bio: descCtrl.text.trim(), isChannel: isChannel, frameStyle: 2),
                secretKey: '',
                visibleInSearch: true,
              );
              setState(() {
                _threads.insert(0, th);
                _activeThreadId = id;
              });
              await _saveState();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(_isRu ? 'Создать' : 'Create'),
          ),
        ],
      ),
    );
  }

  Future<void> _openPhoneContactsInviteSheet(Color accent) async {
    final perm = await FlutterContacts.permissions.request(PermissionType.read);
    List<Contact> contacts = [];
    if (perm == PermissionStatus.granted || perm == PermissionStatus.limited) {
      contacts = await FlutterContacts.getAll(properties: {ContactProperty.phone});
    }
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0E0D1B),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_isRu ? 'Контакты' : 'Contacts', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                DaskayButton(
                  accent: accent,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  onTap: () => SharePlus.instance.share(ShareParams(text: 'Привет! Заходи в Daskay Global: https://t.me')),
                  child: Text(_isRu ? 'Пригласить' : 'Invite', style: const TextStyle(fontSize: 11)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 200,
              child: contacts.isEmpty
                  ? Center(child: Text(_isRu ? 'Нажмите «Пригласить», чтобы поделиться ссылкой!' : 'Tap Invite to share link!', style: const TextStyle(color: Colors.white60, fontSize: 12)))
                  : ListView.builder(
                      itemCount: contacts.length,
                      itemBuilder: (c, i) {
                        final person = contacts[i];
                        final name = person.displayName ?? 'Contact';
                        return ListTile(
                          title: Text(name, style: const TextStyle(color: Colors.white, fontSize: 13)),
                          trailing: DaskayButton(
                            accent: accent,
                            primary: false,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            onTap: () => SharePlus.instance.share(ShareParams(text: 'Привет, $name! Заходи в Daskay Global: https://t.me')),
                            child: Text(_isRu ? 'Пригласить' : 'Invite', style: const TextStyle(fontSize: 11)),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildAnimatedMainBody(Color txt, Color accent, bool isLight, Color activeBg) {
    Widget page;
    if (_activeThreadId != null) {
      page = _buildActiveChatView(txt, accent, isLight);
    } else if (_navIndex == 0) {
      page = _buildChatsListWithStories(txt, accent, isLight);
    } else if (_navIndex == 1) {
      page = DictTab(
        topColor: accent,
        isLight: isLight,
        surfaceMaterial: _surfaceMaterial,
        favorites: _messages.where((m) => m.pinned).toList(),
        notes: _studyNotes,
        totalMessages: _totalMessages,
        totalWords: _totalWords,
        isRu: _isRu,
        onSpeak: _speakText,
        onRemoveFavorite: (id) {
          setState(() => _messages.firstWhere((m) => m.id == id).pinned = false);
          _saveState();
        },
        onSaveNotes: (v) {
          _studyNotes = v;
          _saveState();
        },
      );
    } else if (_navIndex == 2) {
      page = RewardsTab(
        topColor: accent,
        isLight: isLight,
        surfaceMaterial: _surfaceMaterial,
        totalMessages: _totalMessages,
        totalWords: _totalWords,
        totalCalls: 1,
        isRu: _isRu,
        isOrigin: _isOrigin,
        unlockedBadges: const ['first_word'],
        activeBadge: _activeBadge,
        onSelectActiveBadge: (b) {
          setState(() => _activeBadge = b);
          _saveState();
        },
      );
    } else if (_navIndex == 3) {
      page = SettingsTab(
        bgColor: activeBg,
        enBubbleColor: _enBubbleColor,
        ruBubbleColor: _ruBubbleColor,
        topColor: accent,
        textColor: txt,
        isLightTheme: isLight,
        circadianAuto: _circadianAuto,
        surfaceMaterial: _surfaceMaterial,
        wallpaperStyle: _wallpaperStyle,
        transitionAnim: _transitionAnim,
        bubbleShape: _bubbleShape,
        avatarAlign: _avatarAlign,
        cardRadius: _cardRadius,
        borderWidth: _borderWidth,
        glassOpacity: _glassOpacity,
        textStyleMode: _textStyleMode,
        fontSize: _fontSize,
        ghostMode: _ghostMode,
        isRu: _isRu,
        isOriginCreator: _isOrigin,
        myName: _myName,
        myTag: _myTag,
        myBio: _myBio,
        activeBadge: _activeBadge,
        avatarPath: _avatarPath,
        bannerPath: _bannerPath,
        avatarPreset: _avatarPreset,
        avatarTint: _avatarTint,
        frameStyle: _frameStyle,
        appPin: _appPin,
        decoyPin: _decoyPin,
        biometricEnabled: _biometricEnabled,
        speechRate: _speechRate,
        nightWhisper: _nightWhisper,
        translationStyle: _translationStyle,
        currentTrackTitle: _currentTrack.title,
        isPlayingMusic: _isPlayingMusic,
        onToggleMusic: _toggleMusicPlayPause,
        onToggleLightDark: () {
          setState(() {
            _circadianAuto = false;
            _bgColor = isLight ? const Color(0xFF0A0912) : const Color(0xFFF0F4F8);
          });
          _saveState();
        },
        onOpenLayoutStudio: () => setState(() {
          _navIndex = 0;
          _layoutEditMode = true;
        }),
        onOriginUnlocked: (v) {
          setState(() => _isOrigin = v);
          _saveState();
        },

        onUpdate: ({
          Color? bg, Color? en, Color? ru, Color? top, bool? circadian,
          int? material, int? wall, int? transAnim, int? bShape, int? avAlign,
          double? radius, double? bWidth, double? gOpacity, int? tStyle, double? fSize,
          bool? ghost, bool? ruLang, String? name, String? tag, String? bio,
          String? badge, String? avPath, String? bnPath, int? avPreset, int? avTint,
          int? fStyle, String? pin, String? dPin, bool? bioAuth, double? rate,
          bool? whisper, int? trStyle,
        }) {
          setState(() {
            if (bg != null) _bgColor = bg;
            if (en != null) _enBubbleColor = en;
            if (ru != null) _ruBubbleColor = ru;
            if (top != null) _topColor = top;
            if (circadian != null) _circadianAuto = circadian;
            if (material != null) _surfaceMaterial = material;
            if (wall != null) _wallpaperStyle = wall;
            if (transAnim != null) _transitionAnim = transAnim;
            if (bShape != null) _bubbleShape = bShape;
            if (avAlign != null) _avatarAlign = avAlign;
            if (radius != null) _cardRadius = radius;
            if (bWidth != null) _borderWidth = bWidth;
            if (gOpacity != null) _glassOpacity = gOpacity;
            if (tStyle != null) _textStyleMode = tStyle;
            if (fSize != null) _fontSize = fSize;
            if (ghost != null) _ghostMode = ghost;
            if (ruLang != null) _isRu = ruLang;
            if (name != null) _myName = name;
            if (tag != null) _myTag = tag;
            if (bio != null) _myBio = bio;
            if (badge != null) _activeBadge = badge;
            if (avPath != null) _avatarPath = avPath;
            if (bnPath != null) _bannerPath = bnPath;
            if (avPreset != null) _avatarPreset = avPreset;
            if (avTint != null) _avatarTint = avTint;
            if (fStyle != null) _frameStyle = fStyle;
            if (pin != null) _appPin = pin;
            if (dPin != null) _decoyPin = dPin;
            if (bioAuth != null) _biometricEnabled = bioAuth;
            if (rate != null) _speechRate = rate;
            if (whisper != null) _nightWhisper = whisper;
            if (trStyle != null) _translationStyle = trStyle;
          });
          _saveState();
        },
        onResetAll: () async {
          final p = await SharedPreferences.getInstance();
          await p.clear();
          setState(() => _registered = false);
        },
      );
    } else {
      page = _buildActiveChatView(txt, accent, isLight, isDirectTranslator: true);
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 340),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, anim) {
        if (_transitionAnim == 1) {
          return FadeTransition(opacity: anim, child: ScaleTransition(scale: Tween<double>(begin: 0.94, end: 1.0).animate(anim), child: child));
        } else if (_transitionAnim == 2) {
          return FadeTransition(
            opacity: anim,
            child: AnimatedBuilder(
              animation: anim,
              builder: (_, c) => Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()..setEntry(3, 2, 0.001)..rotateY((1.0 - anim.value) * 0.45),
                child: c,
              ),
              child: child,
            ),
          );
        } else if (_transitionAnim == 3) {
          return FadeTransition(opacity: anim, child: child);
        }
        return FadeTransition(
          opacity: anim,
          child: SlideTransition(position: Tween<Offset>(begin: const Offset(0.06, 0), end: Offset.zero).animate(anim), child: child),
        );
      },
      child: KeyedSubtree(key: ValueKey('$_navIndex-$_activeThreadId'), child: page),
    );
  }
  Widget _buildChatsListWithStories(Color txt, Color accent, bool isLight) {
    return Column(
      children: [
        if (!_simpleMode)
          SizedBox(
            height: 76,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              children: [
                GestureDetector(
                  onTap: () => _openCreateStoryDialog(accent),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Column(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withValues(alpha: 0.2),
                            border: Border.all(color: accent, width: 1.5),
                          ),
                          child: Icon(Icons.add_rounded, color: txt, size: 22),
                        ),
                        const SizedBox(height: 3),
                        Text(_isRu ? 'История' : 'Story', style: TextStyle(color: txt.withValues(alpha: 0.7), fontSize: 10)),
                      ],
                    ),
                  ),
                ),
                ..._stories.map((st) => GestureDetector(
                      onTap: () => _openStoryViewer(st, accent),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: st.viewed ? Colors.white24 : accent, width: 2),
                              ),
                              child: DaskayMascotAvatar(presetIndex: st.avatarPreset, tintIndex: st.avatarTint, radius: 20, accent: accent),
                            ),
                            const SizedBox(height: 3),
                            Text(st.authorName, style: TextStyle(color: txt, fontSize: 10)),
                          ],
                        ),
                      ),
                    )),
              ],
            ),
          ),
        Expanded(
          child: ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 106),
            itemCount: _threads.length,
            onReorder: (oldIndex, newIndex) {
              setState(() {
                if (newIndex > oldIndex) newIndex--;
                final item = _threads.removeAt(oldIndex);
                _threads.insert(newIndex, item);
              });
              _saveState();
            },
            itemBuilder: (ctx, i) {
              final th = _threads[i];
              return GestureDetector(
                key: ValueKey(th.id),
                onTap: () => setState(() => _activeThreadId = th.id),
                child: DaskayGlassBox(
                  accent: accent,
                  isLight: isLight,
                  surfaceMaterial: _surfaceMaterial,
                  radius: _cardRadius,
                  margin: const EdgeInsets.only(bottom: 9),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: Row(
                    children: [
                      DaskayMascotAvatar(
                        presetIndex: th.avatarPreset,
                        tintIndex: th.avatarTint,
                        frameStyle: th.frameStyle,
                        radius: 22,
                        accent: accent,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(th.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 15)),
                                ),
                                if (th.streakDays > 0) ...[
                                  const SizedBox(width: 6),
                                  DaskayLiveSymbol(symbolType: 'flame', color: Colors.white, size: 15, badgeCount: '${th.streakDays}'),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(th.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: txt.withValues(alpha: 0.58), fontSize: 12)),
                          ],
                        ),
                      ),
                      if (th.isChannel)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: accent.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)),
                          child: Text(_isRu ? 'Канал' : 'Channel', style: TextStyle(color: accent, fontSize: 10, fontWeight: FontWeight.bold)),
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

  void _openCreateStoryDialog(Color accent) {
    final capCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF141322),
        title: Text(_isRu ? 'Новая История (24ч)' : 'New Story (24h)', style: const TextStyle(color: Colors.white, fontSize: 16)),
        content: TextField(
          controller: capCtrl,
          maxLength: 140,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(hintText: _isRu ? 'Что нового?' : 'What is new?', hintStyle: const TextStyle(color: Colors.white38)),
        ),
        actions: [
          DaskayButton(
            accent: accent,
            onTap: () async {
              final text = capCtrl.text.trim();
              if (text.isEmpty) return;
              final tr = await _translateAuto(text, DaskayServices.detectIsEnglish(text));
              setState(() {
                _stories.insert(
                  0,
                  DaskayStory(
                    id: DateTime.now().toString(),
                    authorName: _myName,
                    authorTag: _myTag,
                    avatarPreset: _avatarPreset,
                    avatarTint: _avatarTint,
                    captionOrig: text,
                    captionTrans: tr,
                    cardAccent: accent,
                    expiresAt: DateTime.now().add(const Duration(hours: 24)).millisecondsSinceEpoch,
                  ),
                );
              });
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(_isRu ? 'Опубликовать' : 'Publish'),
          ),
        ],
      ),
    );
  }

  void _openStoryViewer(DaskayStory st, Color accent) {
    setState(() => st.viewed = true);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0E0D1B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26), side: BorderSide(color: st.cardAccent, width: 1.5)),
        title: Row(
          children: [
            DaskayMascotAvatar(presetIndex: st.avatarPreset, tintIndex: st.avatarTint, radius: 18, accent: st.cardAccent),
            const SizedBox(width: 10),
            Text(st.authorName, style: const TextStyle(color: Colors.white, fontSize: 15)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(st.captionOrig, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
            if (st.captionTrans.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(st.captionTrans, style: TextStyle(color: st.cardAccent, fontSize: 13)),
            ],
          ],
        ),
        actions: [
          DaskayButton(
            accent: st.cardAccent,
            onTap: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveChatView(Color txt, Color accent, bool isLight, {bool isDirectTranslator = false}) {
    final th = isDirectTranslator
        ? DaskayChatThread(id: 'translator', title: _isRu ? 'Живой Переводчик' : 'Live Translator', tag: '@translator', subtitle: 'RU ↔ EN')
        : _threads.firstWhere((t) => t.id == _activeThreadId, orElse: () => _threads.first);

    final list = _messages.where((m) => m.chatId == th.id).toList();
    final canPost = !th.isChannel || th.ownerTag == _myTag || th.ownerTag == null;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
          child: DaskayGlassBox(
            accent: accent,
            isLight: isLight,
            surfaceMaterial: _surfaceMaterial,
            radius: 20,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(Icons.arrow_back_ios_new_rounded, color: txt, size: 18),
                  onPressed: () => setState(() {
                    if (isDirectTranslator) {
                      _navIndex = 0;
                    } else {
                      _activeThreadId = null;
                      _plusBarOpen = false;
                    }
                  }),
                ),
                DaskayMascotAvatar(presetIndex: th.avatarPreset, tintIndex: th.avatarTint, frameStyle: th.frameStyle, radius: 18, accent: accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(child: Text(th.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 14))),
                          if (th.streakDays > 0) ...[
                            const SizedBox(width: 5),
                            DaskayLiveSymbol(symbolType: 'flame', color: Colors.white, size: 14, badgeCount: '${th.streakDays}'),
                          ],
                        ],
                      ),
                      Text(
                        th.isChannel
                            ? '${th.subscribersCount} ${_isRu ? 'подписчиков' : 'subscribers'}'
                            : (_aiPersonaMode > 0 && th.id == 'alter'
                                ? ['Напарник', 'Носитель EN', 'Репетитор', 'Креатор'][_aiPersonaMode]
                                : th.tag),
                        style: TextStyle(color: accent, fontSize: 11),
                      ),
                    ],
                  ),
                ),

                if (th.id == 'alter')
                  DaskayButton(
                    accent: accent,
                    primary: false,
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    onTap: () => setState(() => _aiPersonaMode = (_aiPersonaMode + 1) % 4),
                    child: Text(['Напарник', 'Носитель EN', 'Репетитор', 'Креатор'][_aiPersonaMode], style: const TextStyle(fontSize: 10)),
                  )
                else if (th.isChannel) ...[
                  IconButton(
                    icon: Icon(th.notificationsEnabled ? Icons.notifications_active_rounded : Icons.notifications_off_outlined, color: accent, size: 20),
                    onPressed: () {
                      setState(() => th.notificationsEnabled = !th.notificationsEnabled);
                      _saveState();
                    },
                  ),
                  DaskayButton(
                    accent: accent,
                    primary: !th.isSubscribed,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    onTap: () {
                      setState(() {
                        th.isSubscribed = !th.isSubscribed;
                        th.subscribersCount += th.isSubscribed ? 1 : -1;
                      });
                      _saveState();
                    },
                    child: Text(th.isSubscribed ? (_isRu ? 'Вы подписаны' : 'Subscribed') : (_isRu ? 'Подписаться' : 'Subscribe'), style: const TextStyle(fontSize: 10)),
                  ),
                ] else if (!isDirectTranslator && th.id != 'guide' && th.id != 'saved') ...[
                  IconButton(
                    icon: Icon(Icons.call_rounded, color: txt, size: 20),
                    onPressed: () => setState(() {
                      _callPeerName = th.title;
                      _callPeerTag = th.tag;
                      _callWithVideo = false;
                      _callIsWorld = false;
                      _inCall = true;
                    }),
                  ),
                  IconButton(
                    icon: Icon(Icons.videocam_rounded, color: accent, size: 22),
                    onPressed: () => setState(() {
                      _callPeerName = th.title;
                      _callPeerTag = th.tag;
                      _callWithVideo = true;
                      _callIsWorld = false;
                      _inCall = true;
                    }),
                  ),
                ],
              ],
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
            itemCount: list.length,
            itemBuilder: (ctx, i) {
              final m = list[i];
              final isMe = m.senderTag == _myTag;
              final bColor = isMe ? _ruBubbleColor : _enBubbleColor;
              return Align(
                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                child: GestureDetector(
                  onDoubleTap: () {
                    setState(() => m.reaction = m.reaction == null ? 'heart' : null);
                    _saveState();
                  },
                  onLongPress: () {
                    setState(() => m.pinned = !m.pinned);
                    _saveState();
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(ctx).size.width * 0.78),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: bColor.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(_bubbleShape == 2 ? 6 : 20),
                        topRight: Radius.circular(_bubbleShape == 2 ? 6 : 20),
                        bottomLeft: Radius.circular(isMe ? 20 : 4),
                        bottomRight: Radius.circular(isMe ? 4 : 20),
                      ),
                      border: Border.all(color: accent.withValues(alpha: 0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (m.type == 'sticker')
                          DaskayStickerArt(stickerId: m.orig, size: 112)
                        else if (m.type == 'emoji_anim')
                          DaskayLiveSymbol(symbolType: m.orig, color: m.orig == 'flame' ? Colors.white : accent, size: 54)
                        else ...[
                          if (m.extra != null && File(m.extra!).existsSync())
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.file(File(m.extra!), height: 150, fit: BoxFit.cover)),
                            ),
                          if (m.orig.isNotEmpty)
                            Text(m.orig, style: TextStyle(color: txt, fontSize: _fontSize)),
                          if (m.trans.isNotEmpty && m.trans != m.orig) ...[
                            const SizedBox(height: 4),
                            Text(m.trans, style: TextStyle(color: accent, fontSize: _fontSize - 1, fontWeight: FontWeight.w500)),
                          ],
                        ],
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (m.orig.isNotEmpty && m.type != 'sticker' && m.type != 'emoji_anim')
                              GestureDetector(
                                onTap: () => _speakText(m.trans.isNotEmpty ? m.trans : m.orig, m.trans.isNotEmpty ? !m.isEn : m.isEn),
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 4, right: 8),
                                  child: Icon(Icons.volume_up_rounded, color: accent, size: 16),
                                ),
                              ),
                            if (m.reaction != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: DaskayLiveSymbol(symbolType: m.reaction!, color: Colors.white, size: 14),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (canPost)
          Transform.translate(
            offset: _widgetOffsets[0],
            child: GestureDetector(
              onTap: _layoutEditMode ? () => setState(() => _selectedWidgetSlot = 0) : null,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 86),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_plusBarOpen && !_simpleMode)
                      DaskayGlassBox(
                        accent: accent,
                        isLight: isLight,
                        surfaceMaterial: _surfaceMaterial,
                        radius: 20,
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _miniBarAction(Icons.document_scanner_rounded, _isRu ? 'Камера OCR' : 'Camera OCR', accent, () async {
                              final f = await ImagePicker().pickImage(source: ImageSource.camera);
                              if (f == null) return;
                              final rec = TextRecognizer();
                              final res = await rec.processImage(InputImage.fromFilePath(f.path));
                              await rec.close();
                              _sendMessage(res.text.trim(), msgType: 'image', extraPath: f.path);
                            }),
                            _miniBarAction(Icons.photo_library_rounded, _isRu ? 'Фото' : 'Photo', accent, () async {
                              final f = await ImagePicker().pickImage(source: ImageSource.gallery);
                              if (f != null) _sendMessage('', msgType: 'image', extraPath: f.path);
                            }),
                            _miniBarAction(Icons.videocam_rounded, _isRu ? 'Видеозвонок' : 'Video Call', accent, () {
                              setState(() {
                                _callPeerName = th.title;
                                _callPeerTag = th.tag;
                                _callWithVideo = true;
                                _inCall = true;
                              });
                            }),
                            _miniBarAction(Icons.music_note_rounded, _isRu ? 'Трек' : 'Track', accent, () {
                              _sendMessage('Трек: ${_currentTrack.title} — ${_currentTrack.artist} (${_currentTrack.qualityLabel})');
                            }),
                          ],
                        ),
                      ),
                    DaskayGlassBox(
                      accent: accent,
                      isLight: isLight,
                      surfaceMaterial: _surfaceMaterial,
                      glow: _layoutEditMode && _selectedWidgetSlot == 0,
                      radius: 24,
                      padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _inputCtrl,
                                  style: TextStyle(color: txt, fontSize: 14),
                                  decoration: InputDecoration(
                                    hintText: _isRu ? 'Сообщение...' : 'Message...',
                                    hintStyle: TextStyle(color: txt.withValues(alpha: 0.42)),
                                    border: InputBorder.none,
                                    isDense: true,
                                  ),
                                  onSubmitted: (v) {
                                    _inputCtrl.clear();
                                    _sendMessage(v);
                                  },
                                ),
                              ),
                              DaskayButton(
                                accent: accent,
                                padding: const EdgeInsets.all(9),
                                radius: 16,
                                onTap: () {
                                  final v = _inputCtrl.text;
                                  _inputCtrl.clear();
                                  _sendMessage(v);
                                },
                                child: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 18),
                              ),
                            ],
                          ),
                          if (!_simpleMode) ...[
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                IconButton(
                                  icon: Icon(_isListening ? Icons.stop_circle_rounded : Icons.mic_rounded, color: _isListening ? Colors.redAccent : accent, size: 21),
                                  onPressed: () => _startVoiceInput(false),
                                ),
                                IconButton(
                                  icon: Icon(Icons.auto_awesome_rounded, color: txt.withValues(alpha: 0.78), size: 20),
                                  onPressed: () => openStickerStudioSheet(
                                    context: context,
                                    accent: accent,
                                    isRu: _isRu,
                                    customStickerPaths: _customStickers,
                                    onAddCustomSticker: (path) {
                                      setState(() => _customStickers.add(path));
                                      _saveState();
                                    },
                                    onSelectItem: (payload, isLive) => _sendMessage(payload, msgType: isLive ? 'emoji_anim' : 'sticker'),
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(Icons.gesture_rounded, color: txt.withValues(alpha: 0.78), size: 20),
                                  onPressed: () => openHandwriteCanvasSheet(
                                    context: context,
                                    accent: accent,
                                    isRu: _isRu,
                                    onSendResult: (recText, path) => _sendMessage(recText, msgType: 'canvas', extraPath: path),
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(_plusBarOpen ? Icons.close_rounded : Icons.add_circle_outline_rounded, color: accent, size: 22),
                                  onPressed: () => setState(() => _plusBarOpen = !_plusBarOpen),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          const SizedBox(height: 86),
      ],
    );
  }

  Widget _miniBarAction(IconData icon, String label, Color accent, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        setState(() => _plusBarOpen = false);
        onTap();
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: accent, size: 22),
          const SizedBox(height: 3),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildSlidingLiquidBottomDock(Color txt, Color accent, bool isLight) {
    final activeIdx = _navIndex == 4 ? 0 : _navIndex;
    final alignX = -1.0 + (activeIdx / 3.0) * 2.0;
    final icons = [Icons.chat_bubble_rounded, Icons.menu_book_rounded, Icons.auto_awesome_mosaic_rounded, Icons.person_rounded];

    return Positioned(
      left: 18,
      right: 18,
      bottom: 14,
      child: Transform.translate(
        offset: _widgetOffsets[2],
        child: GestureDetector(
          onTap: _layoutEditMode ? () => setState(() => _selectedWidgetSlot = 2) : null,
          child: DaskayGlassBox(
            accent: accent,
            isLight: isLight,
            surfaceMaterial: _surfaceMaterial,
            glow: _layoutEditMode && _selectedWidgetSlot == 2,
            radius: 30,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: SizedBox(
              height: 44,
              child: Stack(
                children: [
                  AnimatedAlign(
                    alignment: Alignment(alignX, 0),
                    duration: const Duration(milliseconds: 360),
                    curve: Curves.easeOutBack,
                    child: FractionallySizedBox(
                      widthFactor: 0.25,
                      child: Center(
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withValues(alpha: 0.26),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.65), width: 1.4),
                            boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.35), blurRadius: 12)],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: List.generate(4, (i) => Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _navIndex = i;
                            _activeThreadId = null;
                            _plusBarOpen = false;
                          });
                        },
                        child: Center(
                          child: Icon(icons[i], color: activeIdx == i ? Colors.white : txt.withValues(alpha: 0.55), size: 22),
                        ),
                      ),
                    )),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLayoutEditorTopBanner(Color txt, Color accent) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 4, 14, 2),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: accent.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(16), border: Border.all(color: accent)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          DaskayButton(accent: Colors.redAccent, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), onTap: () => setState(() => _layoutEditMode = false), child: Text(_isRu ? 'Отменить' : 'Cancel', style: const TextStyle(fontSize: 11))),
          DaskayButton(
            accent: accent,
            primary: false,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            onTap: () => setState(() {
              _widgetOffsets[0] = Offset.zero;
              _widgetOffsets[1] = Offset.zero;
              _widgetOffsets[2] = Offset.zero;
            }),
            child: Text(_isRu ? 'Сброс' : 'Reset', style: const TextStyle(fontSize: 11)),
          ),
          DaskayButton(accent: accent, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), onTap: () => setState(() => _layoutEditMode = false), child: Text(_isRu ? 'Подтвердить' : 'Confirm', style: const TextStyle(fontSize: 11))),
        ],
      ),
    );
  }

  Widget _buildCollapsibleDpad(Color txt, Color accent, bool isLight) {
    void nudge(double dx, double dy) {
      HapticFeedback.selectionClick();
      setState(() => _widgetOffsets[_selectedWidgetSlot] += Offset(dx, dy));
    }

    return Positioned(
      right: 16,
      bottom: 92,
      child: DaskayGlassBox(
        accent: accent,
        isLight: isLight,
        surfaceMaterial: 1,
        radius: 22,
        padding: const EdgeInsets.all(8),
        child: _dpadCollapsed
            ? IconButton(icon: Icon(Icons.gamepad_rounded, color: accent), onPressed: () => setState(() => _dpadCollapsed = false))
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(['Ввод', 'Плеер', 'Док'][_selectedWidgetSlot], style: TextStyle(color: txt, fontSize: 10, fontWeight: FontWeight.bold)),
                      IconButton(icon: Icon(Icons.minimize_rounded, color: txt, size: 16), onPressed: () => setState(() => _dpadCollapsed = true)),
                    ],
                  ),
                  IconButton(icon: Icon(Icons.keyboard_arrow_up_rounded, color: txt), onPressed: () => nudge(0, -6)),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(icon: Icon(Icons.keyboard_arrow_left_rounded, color: txt), onPressed: () => nudge(-6, 0)),
                      IconButton(icon: Icon(Icons.keyboard_arrow_right_rounded, color: txt), onPressed: () => nudge(6, 0)),
                    ],
                  ),
                  IconButton(icon: Icon(Icons.keyboard_arrow_down_rounded, color: txt), onPressed: () => nudge(0, 6)),
                ],
              ),
      ),
    );
  }
}
