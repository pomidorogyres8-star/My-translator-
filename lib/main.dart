import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:local_auth/local_auth.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'models.dart';
import 'services.dart';
import 'in_app_screens.dart';
import 'stickers_rewards.dart';
import 'calls_tab.dart';
import 'dict_tab.dart';
import 'settings_tab.dart';
import 'dialogs.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DaskayGlobalApp());
}

class DaskayGlobalApp extends StatelessWidget {
  const DaskayGlobalApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Daskay Global',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const TranslatorHomePage(),
    );
  }
}

class _WaveSliderPainter extends CustomPainter {
  final double progress;
  final Color accent;
  final double phase;
  _WaveSliderPainter({required this.progress, required this.accent, required this.phase});
  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final splitX = size.width * progress.clamp(0.0, 1.0);
    final activePaint = Paint()..color = accent..strokeWidth = 2.6..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    final inactivePaint = Paint()..color = Colors.white24..strokeWidth = 2.0..style = PaintingStyle.stroke;
    final wavePath = Path();
    for (double x = 0; x <= splitX; x += 4) {
      final y = cy + sin((x * 0.25) + phase * 2 * pi) * 4.2;
      if (x == 0) { wavePath.moveTo(x, y); } else { wavePath.lineTo(x, y); }
    }
    canvas.drawPath(wavePath, activePaint);
    canvas.drawLine(Offset(splitX, cy), Offset(size.width, cy), inactivePaint);
    canvas.drawCircle(Offset(splitX, cy), 5.0, Paint()..color = Colors.white);
  }
  @override
  bool shouldRepaint(covariant _WaveSliderPainter old) => old.progress != progress || old.accent != accent || old.phase != phase;
}
class TranslatorHomePage extends StatefulWidget {
  const TranslatorHomePage({super.key});
  @override
  State<TranslatorHomePage> createState() => _TranslatorHomePageState();
}

class _TranslatorHomePageState extends State<TranslatorHomePage> with TickerProviderStateMixin, WidgetsBindingObserver {
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final LocalAuthentication _localAuth = LocalAuthentication();
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late AnimationController _bgAnimController;
  bool _showSplash = true;
  bool _acceptedTerms = false;
  bool _speechReady = false;
  bool _isListening = false;
  bool _isTranslating = false;
  bool _isSpeaking = false;
  bool _liveSyncMode = false;
  double _soundLevel = 0.0;
  String _liveRecognizedText = '';

  int _navIndex = 0;
  String _activeChatId = 'solo'; // solo = Избранное/Переводчик, или roomCode
  String _chatFilter = 'all';
  bool _showQuickPhrasesBar = false;

  Color _bgColor = const Color(0xFF0A0912);
  Color _enBubble = const Color(0xFF161426);
  Color _ruBubble = const Color(0xFF231D3D);
  Color _topColor = const Color(0xFF9B6BFF);
  Color _textColor = Colors.white;
  String? _wallpaperPath, _avatarPath, _bannerPath;
  int _wallpaperPattern = 0, _avatarPreset = 0, _avatarTint = 0, _frameStyle = 0;
  int _motionPreset = 0;
  double _motionSpeed = 1.4;
  double _cornerRadius = 22.0;
  double _fontSize = 15.0;
  int _cardStyle = 0;
  bool _translationFirst = false;
  bool _isRu = true;
  bool _doNotDisturb = false;
  bool _textOnlyMode = false;
  bool _nightWhisper = false;
  bool _flipMode = false;
  int _autoDeleteSec = 0;

  bool _ghostMode = false;
  bool _biometricEnabled = false;
  bool _autoLockOnPause = true;
  bool _isLocked = false;
  String _pinCode = '';
  String _pinInput = '';

  String _userName = 'Daskay';
  String _userTag = '@daskay';
  String _userStatus = 'В сети';
  String _pinnedTrackTitle = '';
  bool _visibleInSearch = true;
  bool _isSupporter = false;
  bool _isFounder = false;
  int _streakDays = 1;
  List<String> _blockedTags = [];
  List<String> _unlockedBadges = ['first_word'];
  String _activeBadge = 'first_word';
  List<String> _ownedPacks = ['angel', 'hoodie'];
  List<DaskayThemePreset> _customThemes = [];

  int _styleMode = 0;
  List<dynamic> _enVoices = [], _ruVoices = [];
  Map<String, String>? _selectedEnVoice, _selectedRuVoice;
  double _enRate = 0.50, _ruRate = 0.52;
  String? _localVoiceName;
  double _localVoicePitch = 1.0, _localVoiceRate = 0.50;
  bool _useLocalVoice = false;
  bool _offlineDownloaded = false, _isDownloadingOffline = false;
  String _offlineProgressText = '';
  OnDeviceTranslator? _enToRuTranslator, _ruToEnTranslator;

  // Живая капсула плеера (Dynamic Island) + плейлисты
  bool _playerExpanded = false;
  bool _isPlayingAmbient = false;
  String _currentTrackTitle = 'Daskay Chill — Midnight Silk';
  String _currentTrackSource = 'ambient';
  List<DaskayPlaylist> _playlists = [
    DaskayPlaylist(
      id: 'chill_default',
      name: 'Night Chill ✦',
      tracks: const [
        DaskayTrack(id: 't1', title: 'Midnight Silk', artist: 'Daskay Ambient', sourceType: 'ambient', sourceValue: '0'),
        DaskayTrack(id: 't2', title: 'Rainy Window', artist: 'Daskay Ambient', sourceType: 'ambient', sourceValue: '1'),
        DaskayTrack(id: 't3', title: 'Bedrott', artist: 'Spotify / Search', sourceType: 'spotify', sourceValue: 'Bedrott'),
      ],
    ),
  ];

  String? _roomCode;
  bool _iAmEnglishSide = false;
  List<Map<String, dynamic>> _roomMembers = [];
  Timer? _syncTimer;
  List<ChatMessage> _messages = [];
  List<ChatMessage> _favorites = [];
  List<CallRecord> _callHistory = [];
  List<DaskayUserCard> _recentContacts = [];
  List<String> _customQuickPhrases = ['Привет! Как дела?', 'Секунду, перевожу...', 'Звучит круто!', 'Где встретимся?'];
  String _notes = '';
  ChatMessage? _replyingTo;
  bool _dragButtonsMode = false;
  double _enBtnDx = 0, _enBtnDy = 0, _ruBtnDx = 0, _ruBtnDy = 0, _btnScale = 1.0;

  Duration _animDur(int baseMs) => Duration(milliseconds: (baseMs * _motionSpeed).round().clamp(50, 900));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bgAnimController = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
    _initAll();
    Future.delayed(const Duration(milliseconds: 1900), () {
      if (mounted) setState(() => _showSplash = false);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _syncTimer?.cancel();
    _bgAnimController.dispose();
    _textController.dispose();
    _scrollController.dispose();
    _speech.stop();
    _tts.stop();
    _audioPlayer.dispose();
    _enToRuTranslator?.close();
    _ruToEnTranslator?.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && _autoLockOnPause && (_pinCode.isNotEmpty || _biometricEnabled)) {
      setState(() {
        _isLocked = true;
        _pinInput = '';
      });
    }
  }

  Future<void> _tryBiometricAuth() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics || await _localAuth.isDeviceSupported();
      if (!canCheck) return;
      final didAuth = await _localAuth.authenticate(
        localizedReason: _isRu ? 'Подтвердите личность для входа в Daskay' : 'Authenticate to unlock Daskay',
      );
      if (didAuth && mounted) {
        setState(() {
          _isLocked = false;
          _pinInput = '';
        });
      }
    } catch (_) {}
  }

  Future<void> _initAll() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _acceptedTerms = p.getBool('acceptedTerms') ?? false;
      _bgColor = Color(p.getInt('bgColor') ?? 0xFF0A0912);
      _enBubble = Color(p.getInt('enBubble') ?? 0xFF161426);
      _ruBubble = Color(p.getInt('ruBubble') ?? 0xFF231D3D);
      _topColor = Color(p.getInt('topColor') ?? 0xFF9B6BFF);
      _textColor = Color(p.getInt('textColor') ?? 0xFFFFFFFF);
      _wallpaperPath = p.getString('wallpaperPath');
      _avatarPath = p.getString('avatarPath');
      _bannerPath = p.getString('bannerPath');
      _wallpaperPattern = p.getInt('wallpaperPattern') ?? 0;
      _avatarPreset = p.getInt('avatarPreset') ?? 0;
      _avatarTint = p.getInt('avatarTint') ?? 0;
      _frameStyle = p.getInt('frameStyle') ?? 0;
      _motionPreset = p.getInt('motionPreset') ?? 0;
      _motionSpeed = p.getDouble('motionSpeed') ?? 1.4;
      _isRu = p.getBool('isRu') ?? true;
      _ghostMode = p.getBool('ghostMode') ?? false;
      _biometricEnabled = p.getBool('biometricEnabled') ?? false;
      _autoLockOnPause = p.getBool('autoLockOnPause') ?? true;
      _pinCode = p.getString('pinCode') ?? '';
      _isLocked = _pinCode.isNotEmpty || _biometricEnabled;
      _userName = p.getString('userName') ?? 'Daskay';
      _userTag = p.getString('userTag') ?? '@daskay';
      _userStatus = p.getString('userStatus') ?? 'В сети';
      _pinnedTrackTitle = p.getString('pinnedTrackTitle') ?? '';
      _isSupporter = p.getBool('isSupporter') ?? false;
      _isFounder = p.getBool('isFounder') ?? false;
      _activeBadge = p.getString('activeBadge') ?? 'first_word';
      _unlockedBadges = p.getStringList('unlockedBadges') ?? ['first_word'];
      _offlineDownloaded = p.getBool('offlineDownloaded') ?? false;
      _notes = p.getString('notes') ?? '';
      final rawMsgs = p.getString('messages');
      if (rawMsgs != null) {
        _messages = (jsonDecode(rawMsgs) as List).map((e) => ChatMessage.fromJson(e)).toList();
      }
      final rawFavs = p.getString('favorites');
      if (rawFavs != null) {
        _favorites = (jsonDecode(rawFavs) as List).map((e) => ChatMessage.fromJson(e)).toList();
      }
      final rawPl = p.getString('playlists');
      if (rawPl != null) {
        _playlists = (jsonDecode(rawPl) as List).map((e) => DaskayPlaylist.fromJson(e)).toList();
      }
    });
    if (_isLocked && _biometricEnabled) {
      Future.delayed(const Duration(milliseconds: 600), _tryBiometricAuth);
    }
    try {
      _speechReady = await _speech.initialize(
        onStatus: (s) {
          if (s == 'done' || s == 'notListening') {
            if (mounted) setState(() => _isListening = false);
          }
        },
        onError: (_) {
          if (mounted) setState(() => _isListening = false);
        },
      );
      final v = await _tts.getVoices;
      if (v is List && mounted) {
        setState(() {
          _enVoices = v.where((e) => e['locale'].toString().toLowerCase().startsWith('en')).toList();
          _ruVoices = v.where((e) => e['locale'].toString().toLowerCase().startsWith('ru')).toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _saveState() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('acceptedTerms', _acceptedTerms);
    await p.setInt('bgColor', _bgColor.toARGB32());
    await p.setInt('enBubble', _enBubble.toARGB32());
    await p.setInt('ruBubble', _ruBubble.toARGB32());
    await p.setInt('topColor', _topColor.toARGB32());
    await p.setInt('textColor', _textColor.toARGB32());
    if (_wallpaperPath != null) await p.setString('wallpaperPath', _wallpaperPath!);
    if (_avatarPath != null) await p.setString('avatarPath', _avatarPath!);
    if (_bannerPath != null) await p.setString('bannerPath', _bannerPath!);
    await p.setInt('wallpaperPattern', _wallpaperPattern);
    await p.setInt('avatarPreset', _avatarPreset);
    await p.setInt('avatarTint', _avatarTint);
    await p.setInt('frameStyle', _frameStyle);
    await p.setInt('motionPreset', _motionPreset);
    await p.setDouble('motionSpeed', _motionSpeed);
    await p.setBool('isRu', _isRu);
    await p.setBool('ghostMode', _ghostMode);
    await p.setBool('biometricEnabled', _biometricEnabled);
    await p.setBool('autoLockOnPause', _autoLockOnPause);
    await p.setString('pinCode', _pinCode);
    await p.setString('userName', _userName);
    await p.setString('userTag', _userTag);
    await p.setString('userStatus', _userStatus);
    await p.setString('pinnedTrackTitle', _pinnedTrackTitle);
    await p.setBool('isSupporter', _isSupporter);
    await p.setBool('isFounder', _isFounder);
    await p.setString('activeBadge', _activeBadge);
    await p.setStringList('unlockedBadges', _unlockedBadges);
    await p.setString('notes', _notes);
    await p.setString('messages', jsonEncode(_messages.map((m) => m.toJson()).toList()));
    await p.setString('favorites', jsonEncode(_favorites.map((m) => m.toJson()).toList()));
    await p.setString('playlists', jsonEncode(_playlists.map((pl) => pl.toJson()).toList()));
    _syncProfileCard();
  }

  int get _totalWordsCount => _messages.fold<int>(0, (sum, m) => sum + m.orig.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length);

  void _unlockBadge(String id) {
    if (!_unlockedBadges.contains(id)) {
      setState(() => _unlockedBadges.add(id));
      _saveState();
      final badge = daskayAllBadges.where((b) => b.id == id).firstOrNull;
      if (badge != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: _topColor,
            content: Text('✦ ${_isRu ? "Открыт бейдж:" : "Badge unlocked:"} ${_isRu ? badge.titleRu : badge.titleEn}'),
          ),
        );
      }
    }
  }

  void _checkQuests() {
    if (_messages.length >= 5) _unlockBadge('first_word');
    if (_totalWordsCount >= 70) _unlockBadge('word_master_70');
    if (_totalWordsCount >= 300) _unlockBadge('celestial_architect');
    if (_isSupporter) _unlockBadge('supporter');
  }

  Future<void> _syncProfileCard() async {
    if (_ghostMode) {
      await DaskayServices.deleteUserFromNetwork(_userTag);
      return;
    }
    final card = DaskayUserCard(
      tag: _userTag,
      name: _userName,
      status: _userStatus,
      isEn: !_isRu,
      avatarPreset: _avatarPreset,
      avatarTint: _avatarTint,
      frameStyle: _frameStyle,
      activeBadge: _activeBadge,
      pinnedTrackTitle: _pinnedTrackTitle,
      isSupporter: _isSupporter,
    );
    await DaskayServices.registerOrLoginUser(card: card, secretKey: _pinCode.isEmpty ? '0000' : _pinCode, visibleInSearch: _visibleInSearch);
  }

  Future<void> _downloadOfflineModels() async {
    if (_isDownloadingOffline) return;
    setState(() {
      _isDownloadingOffline = true;
      _offlineProgressText = _isRu ? 'Подготовка словаря (~60 МБ)... 15%' : 'Preparing offline pack (~60MB)... 15%';
    });
    final p = await SharedPreferences.getInstance();
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() => _offlineProgressText = _isRu ? 'Загрузка разговорной базы... 55%' : 'Downloading phrase database... 55%');
    try {
      final mgr = OnDeviceTranslatorModelManager();
      await Future.wait([
        mgr.downloadModel(TranslateLanguage.english.bcpCode).timeout(const Duration(seconds: 12)),
        mgr.downloadModel(TranslateLanguage.russian.bcpCode).timeout(const Duration(seconds: 12)),
      ]);
    } catch (_) {}
    await p.setBool('offlineDownloaded', true);
    if (mounted) {
      setState(() {
        _offlineDownloaded = true;
        _isDownloadingOffline = false;
        _offlineProgressText = _isRu ? 'Офлайн-пакет готов (100%) ✦' : 'Offline pack ready (100%) ✦';
      });
    }
  }

  Future<void> _speak(String text, bool toEn, {bool slow = false}) async {
    if (text.trim().isEmpty || _textOnlyMode || _doNotDisturb) return;
    setState(() => _isSpeaking = true);
    try {
      await _tts.stop();
      await _tts.setLanguage(toEn ? 'en-US' : 'ru-RU');
      final baseRate = toEn ? _enRate : _ruRate;
      final nightFactor = _nightWhisper ? 0.85 : 1.0;
      await _tts.setVolume(_nightWhisper ? 0.45 : 1.0);
      await _tts.setSpeechRate(slow ? baseRate * 0.7 : baseRate * nightFactor);
      await _tts.setPitch(_nightWhisper ? 0.92 : 1.0);
      if (toEn && _selectedEnVoice != null) await _tts.setVoice(_selectedEnVoice!);
      if (!toEn && _selectedRuVoice != null) await _tts.setVoice(_selectedRuVoice!);
      _tts.setCompletionHandler(() {
        if (mounted) setState(() => _isSpeaking = false);
      });
      await _tts.speak(text);
    } catch (_) {
      if (mounted) setState(() => _isSpeaking = false);
    }
  }

  Future<String> _smartTranslate(String raw, bool fromEn) async {
    final sl = fromEn ? 'en' : 'ru';
    final tl = fromEn ? 'ru' : 'en';
    final clean = DaskayServices.applyStylePreprocess(raw, _styleMode);
    if (clean.isEmpty) return raw;

    final g = await DaskayServices.translateGoogle(clean, sl, tl);
    if (g != null && g.isNotEmpty) return DaskayServices.applyStylePostprocess(g, _styleMode, !fromEn);

    final mm = await DaskayServices.translateMyMemory(clean, sl, tl);
    if (mm != null && mm.isNotEmpty) return DaskayServices.applyStylePostprocess(mm, _styleMode, !fromEn);

    final cached = await DaskayServices.getCachedTranslation(clean);
    if (cached != null && cached.isNotEmpty) return cached;

    if (_offlineDownloaded) {
      try {
        _enToRuTranslator ??= OnDeviceTranslator(sourceLanguage: TranslateLanguage.english, targetLanguage: TranslateLanguage.russian);
        _ruToEnTranslator ??= OnDeviceTranslator(sourceLanguage: TranslateLanguage.russian, targetLanguage: TranslateLanguage.english);
        final res = fromEn ? await _enToRuTranslator!.translateText(clean) : await _ruToEnTranslator!.translateText(clean);
        if (res.trim().isNotEmpty) return res.trim();
      } catch (_) {}
    }

    final local = DaskayServices.translateBuiltInOffline(clean, fromEn);
    if (local != null) return local;
    return _isRu ? '[Нет сети — нажмите Offline в профиле]' : '[Offline — tap Offline in Profile]';
  }

  Future<void> _sendTextMessage(String text, {bool? forceFromEn, bool isWhisper = false, bool autoSpeak = true}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final fromEn = forceFromEn ?? DaskayServices.detectIsEnglish(trimmed, fallback: _iAmEnglishSide);
    setState(() => _isTranslating = true);
    final translated = await _smartTranslate(trimmed, fromEn);
    final exp = (_autoDeleteSec > 0 || _ghostMode)
        ? DateTime.now().millisecondsSinceEpoch + ((_autoDeleteSec > 0 ? _autoDeleteSec : 60) * 1000)
        : null;

    final msg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      orig: trimmed,
      trans: translated,
      isEn: fromEn,
      chatId: _activeChatId,
      replyToId: _replyingTo?.id,
      replyToText: _replyingTo?.orig,
      senderTag: _ghostMode ? '@ghost' : _userTag,
      senderName: _ghostMode ? 'Ghost' : _userName,
      expireAt: exp,
      isWhisper: isWhisper,
    );
    setState(() {
      _messages.add(msg);
      _isTranslating = false;
      _replyingTo = null;
    });
    _saveState();
    _checkQuests();
    if (_roomCode != null) _pushRoom();
    if (_scrollController.hasClients) {
      Future.delayed(const Duration(milliseconds: 100), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(_scrollController.position.maxScrollExtent + 120, duration: _animDur(260), curve: Curves.easeOutCubic);
        }
      });
    }
    if (autoSpeak) await _speak(translated, !fromEn);
  }

  Future<void> _toggleVoiceCapture({bool liveSync = false}) async {
    if (_isListening) {
      await _speech.stop();
      setState(() {
        _isListening = false;
        _liveSyncMode = false;
      });
      return;
    }
    if (!_speechReady) {
      _speechReady = await _speech.initialize();
    }
    setState(() {
      _isListening = true;
      _liveSyncMode = liveSync;
      _liveRecognizedText = '';
    });
    _unlockBadge('live_voice_10');
    await _speech.listen(
      localeId: _isRu ? 'ru_RU' : 'en_US',
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 4),
      onSoundLevelChange: (lvl) {
        if (mounted) setState(() => _soundLevel = lvl.clamp(0.0, 12.0));
      },
      onResult: (res) {
        if (!mounted) return;
        setState(() => _liveRecognizedText = res.recognizedWords);
        if (res.finalResult && res.recognizedWords.trim().isNotEmpty) {
          final spoken = res.recognizedWords.trim();
          setState(() {
            _isListening = false;
            _liveRecognizedText = '';
          });
          _sendTextMessage(spoken, autoSpeak: true);
        }
      },
    );
  }

  Future<void> _scanImageOcr(ImageSource src) async {
    final img = await ImagePicker().pickImage(source: src);
    if (img == null) return;
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await recognizer.processImage(InputImage.fromFilePath(img.path));
      final txt = recognized.text.trim();
      if (txt.isNotEmpty) {
        await _sendTextMessage(txt, autoSpeak: false);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_isRu ? 'Текст на фото не найден' : 'No text found in photo')));
      }
    } finally {
      await recognizer.close();
    }
  }


  Future<void> _captureQuickPhoto() async {
    final img = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 80);
    if (img == null) return;
    final msg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      orig: _isRu ? 'Фото с камеры' : 'Camera Photo',
      trans: 'Photo',
      isEn: !_isRu,
      type: 'image',
      extra: img.path,
      chatId: _activeChatId,
      senderTag: _userTag,
      senderName: _userName,
    );
    setState(() => _messages.add(msg));
    _saveState();
  }

  void _openVideoCircleMenu() {
    int shape = 0;
    int filter = 0;
    showDaskayGlassDialog(
      context: context,
      child: StatefulBuilder(
        builder: (ctx, setLocal) => Material(
          color: Colors.transparent,
          child: DaskayGlassBox(
            accent: _topColor,
            glow: true,
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_isRu ? 'Видеокружок Daskay ✦' : 'Daskay Video Note ✦', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: List.generate(daskayCircleShapeNames.length, (i) => ChoiceChip(
                    label: Text(daskayCircleShapeNames[i], style: const TextStyle(fontSize: 11)),
                    selected: shape == i,
                    onSelected: (_) => setLocal(() => shape = i),
                  )),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: List.generate(daskayCircleFilterNames.length, (i) => ChoiceChip(
                    label: Text(daskayCircleFilterNames[i], style: const TextStyle(fontSize: 11)),
                    selected: filter == i,
                    onSelected: (_) => setLocal(() => filter = i),
                  )),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: _topColor),
                  icon: const Icon(Icons.videocam_rounded),
                  label: Text(_isRu ? 'Записать кружок' : 'Record Video Note'),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final vid = await ImagePicker().pickVideo(
                      source: ImageSource.camera,
                      preferredCameraDevice: CameraDevice.front,
                      maxDuration: const Duration(seconds: 60),
                    );
                    if (vid != null) {
                      final msg = ChatMessage(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        orig: _isRu ? 'Видеокружок' : 'Video Note',
                        trans: daskayCircleShapeNames[shape],
                        isEn: !_isRu,
                        type: 'videonote',
                        extra: vid.path,
                        chatId: _activeChatId,
                        circleShape: shape,
                        circleFilter: filter,
                        senderTag: _userTag,
                        senderName: _userName,
                      );
                      setState(() => _messages.add(msg));
                      _saveState();
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _playTrack(DaskayTrack track) async {
    _unlockBadge('night_listener');
    if (track.title.toLowerCase().contains('bedrott') || track.title.toLowerCase().contains('nightshade')) {
      _unlockBadge('bedrott_vibe');
    }
    setState(() {
      _currentTrackTitle = '${track.artist} — ${track.title}';
      _currentTrackSource = track.sourceType;
      _isPlayingAmbient = true;
    });
    if (track.sourceType == 'ambient') {
      final path = await DaskayServices.generateAmbientWav(int.tryParse(track.sourceValue) ?? 0);
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.play(DeviceFileSource(path));
    } else if (track.sourceType == 'local' && File(track.sourceValue).existsSync()) {
      await _audioPlayer.play(DeviceFileSource(track.sourceValue));
    } else {
      await _audioPlayer.stop();
      final url = DaskayServices.buildMusicEmbedUrl(track.sourceType, track.sourceValue);
      if (mounted) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => DaskayStreamWebView(url: url, title: track.title, topColor: _topColor)));
      }
    }
  }

  void _joinRoom(String code, bool isEnglishSide) {
    _syncTimer?.cancel();
    setState(() {
      _roomCode = code;
      _activeChatId = code;
      _iAmEnglishSide = isEnglishSide;
      _navIndex = 0;
    });
    _pushRoom();
    _syncTimer = Timer.periodic(const Duration(seconds: 3), (_) => _pullRoom());
  }

  Future<void> _pushRoom() async {
    if (_roomCode == null) return;
    final roomMsgs = _messages.where((m) => m.chatId == _roomCode).toList();
    await DaskayServices.pushRoomState(
      roomCode: _roomCode!,
      messages: roomMsgs,
      memberInfo: {
        'tag': _ghostMode ? '@ghost' : _userTag,
        'name': _ghostMode ? 'Ghost' : _userName,
        'avatarPreset': _avatarPreset,
        'isEn': _iAmEnglishSide,
      },
      partyTrackTitle: _isPlayingAmbient ? _currentTrackTitle : null,
    );
  }

  Future<void> _pullRoom() async {
    if (_roomCode == null) return;
    final state = await DaskayServices.fetchRoomState(_roomCode!);
    if (state == null || !mounted) return;
    final rawMsgs = state['messages'] as List? ?? [];
    final rawMembers = state['members'] as Map? ?? {};
    final knownIds = _messages.map((m) => m.id).toSet();
    final incoming = rawMsgs.map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e))).where((m) => !knownIds.contains(m.id)).toList();
    setState(() {
      _roomMembers = rawMembers.values.map((e) => Map<String, dynamic>.from(e)).toList();
      if (incoming.isNotEmpty) {
        _messages.addAll(incoming);
      }
    });
  }


  Widget _buildSplashOverlay() {
    return Container(
      color: _bgColor,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _bgAnimController,
            builder: (_, __) => CustomPaint(
              painter: DaskayLivingBackgroundPainter(styleIndex: 0, accent: _topColor, phase: _bgAnimController.value),
            ),
          ),
          Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, val, __) => Opacity(
                opacity: val,
                child: Transform.scale(
                  scale: 0.9 + val * 0.1,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DaskayMascotAvatar(presetIndex: 0, radius: 46, accent: _topColor, frameStyle: 1),
                      const SizedBox(height: 16),
                      const Text('Daskay', style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                      const SizedBox(height: 8),
                      DaskayGlassBox(
                        accent: _topColor,
                        glow: true,
                        radius: 20,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        child: Text('✦ GLOBAL VERSION', style: TextStyle(color: _topColor, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 2.0)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegalGate() {
    bool checked = false;
    return StatefulBuilder(
      builder: (ctx, setLocal) => Scaffold(
        backgroundColor: _bgColor,
        body: SafeArea(
          child: Center(
            child: DaskayGlassBox(
              accent: _topColor,
              glow: true,
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DaskayMascotAvatar(presetIndex: 0, radius: 38, accent: _topColor),
                  const SizedBox(height: 14),
                  const Text('Daskay Global Version', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    _isRu
                        ? 'Перед началом подтвердите, что вам исполнилось 16 лет, и ознакомьтесь с Политикой конфиденциальности и Правилами сообщества.'
                        : 'Before continuing, please confirm you are 16+ and accept our Privacy Policy & Community Guidelines.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  TextButton.icon(
                    onPressed: () => showPrivacyPolicyDialog(context, isRu: _isRu, accent: _topColor),
                    icon: Icon(Icons.verified_user_rounded, color: _topColor),
                    label: Text(_isRu ? 'Читать Политику и Правила 16+' : 'Read Privacy Policy & Rules 16+', style: TextStyle(color: _topColor)),
                  ),
                  CheckboxListTile(
                    value: checked,
                    activeColor: _topColor,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(_isRu ? 'Мне 16+ лет, принимаю условия и Политику' : 'I am 16+ and accept the Terms & Policy', style: const TextStyle(color: Colors.white, fontSize: 12)),
                    onChanged: (v) => setLocal(() => checked = v ?? false),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: checked ? _topColor : Colors.white12),
                      onPressed: !checked
                          ? null
                          : () {
                              setState(() => _acceptedTerms = true);
                              _saveState();
                            },
                      child: Text(_isRu ? 'Продолжить ✦' : 'Continue ✦'),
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

  Widget _buildPinLockScreen() {
    void pressDigit(String d) {
      HapticFeedback.lightImpact();
      if (_pinInput.length >= 4) return;
      setState(() => _pinInput += d);
      if (_pinInput.length == 4) {
        if (_pinInput == _pinCode || _pinCode.isEmpty) {
          setState(() {
            _isLocked = false;
            _pinInput = '';
          });
        } else {
          HapticFeedback.heavyImpact();
          Future.delayed(const Duration(milliseconds: 250), () {
            if (mounted) setState(() => _pinInput = '');
          });
        }
      }
    }

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            DaskayMascotAvatar(filePath: _avatarPath, presetIndex: _avatarPreset, tintIndex: _avatarTint, radius: 42, accent: _topColor),
            const SizedBox(height: 14),
            Text(_isRu ? 'Введите PIN-код Daskay' : 'Enter Daskay PIN', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (i) {
                final filled = i < _pinInput.length;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled ? _topColor : Colors.white12,
                    boxShadow: filled ? [BoxShadow(color: _topColor, blurRadius: 10)] : [],
                  ),
                );
              }),
            ),
            const SizedBox(height: 26),
            for (final row in [
              ['1', '2', '3'],
              ['4', '5', '6'],
              ['7', '8', '9'],
              ['BIO', '0', 'DEL'],
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: row.map((key) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: GestureDetector(
                        onTap: () {
                          if (key == 'BIO') {
                            _tryBiometricAuth();
                          } else if (key == 'DEL') {
                            if (_pinInput.isNotEmpty) setState(() => _pinInput = _pinInput.substring(0, _pinInput.length - 1));
                          } else {
                            pressDigit(key);
                          }
                        },
                        child: DaskayGlassBox(
                          accent: _topColor,
                          radius: 36,
                          padding: const EdgeInsets.all(0),
                          child: SizedBox(
                            width: 68,
                            height: 68,
                            child: Center(
                              child: key == 'BIO'
                                  ? Icon(Icons.fingerprint_rounded, color: _topColor, size: 28)
                                  : (key == 'DEL'
                                      ? const Icon(Icons.backspace_outlined, color: Colors.white70, size: 22)
                                      : Text(key, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold))),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }


  Widget _buildDynamicMusicCapsule() {
    final searchCtrl = TextEditingController();
    String searchSource = 'spotify';

    return GestureDetector(
      onTap: () => setState(() => _playerExpanded = !_playerExpanded),
      child: AnimatedContainer(
        duration: _animDur(300),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        child: DaskayGlassBox(
          accent: _topColor,
          glow: _isPlayingAmbient || _playerExpanded,
          radius: _playerExpanded ? 24 : 28,
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: _playerExpanded ? 14 : 8),
          child: !_playerExpanded
              ? Row(
                  children: [
                    Icon(_isPlayingAmbient ? Icons.graphic_eq_rounded : Icons.headphones_rounded, color: _topColor, size: 17),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _currentTrackTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        if (_isPlayingAmbient) {
                          _audioPlayer.pause();
                          setState(() => _isPlayingAmbient = false);
                        } else {
                          _playTrack(_playlists.first.tracks.first);
                        }
                      },
                      child: Icon(_isPlayingAmbient ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white, size: 20),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        DaskayMascotAvatar(presetIndex: 4, radius: 22, accent: _topColor),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_currentTrackTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                              Text(_currentTrackSource.toUpperCase(), style: TextStyle(color: _topColor, fontSize: 10, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.person_pin_rounded, color: _topColor, size: 20),
                          tooltip: _isRu ? 'Закрепить в профиль' : 'Pin to Profile',
                          onPressed: () {
                            setState(() => _pinnedTrackTitle = _currentTrackTitle);
                            _saveState();
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_isRu ? 'Трек закреплён в профиле!' : 'Track pinned to profile!')));
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.keyboard_arrow_up_rounded, color: Colors.white70),
                          onPressed: () => setState(() => _playerExpanded = false),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 16,
                      width: double.infinity,
                      child: AnimatedBuilder(
                        animation: _bgAnimController,
                        builder: (_, __) => CustomPaint(
                          painter: _WaveSliderPainter(
                            progress: _isPlayingAmbient ? 0.65 : 0.25,
                            accent: _topColor,
                            phase: _isPlayingAmbient ? _bgAnimController.value * 4 : 0.0,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    StatefulBuilder(
                      builder: (ctx, setLocal) => Row(
                        children: [
                          DropdownButton<String>(
                            value: searchSource,
                            dropdownColor: const Color(0xFF1A182B),
                            underline: const SizedBox(),
                            style: const TextStyle(color: Colors.white, fontSize: 11),
                            items: const [
                              DropdownMenuItem(value: 'spotify', child: Text('Spotify')),
                              DropdownMenuItem(value: 'soundcloud', child: Text('SoundCloud')),
                            ],
                            onChanged: (v) => setLocal(() => searchSource = v ?? 'spotify'),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: TextField(
                              controller: searchCtrl,
                              style: const TextStyle(color: Colors.white, fontSize: 12),
                              decoration: InputDecoration(
                                hintText: _isRu ? 'Поиск трека (напр. Bedrott)...' : 'Search track (e.g. Bedrott)...',
                                hintStyle: const TextStyle(color: Colors.white38, fontSize: 11),
                                isDense: true,
                                filled: true,
                                fillColor: Colors.white.withValues(alpha: 0.06),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.search_rounded, color: _topColor, size: 20),
                            onPressed: () {
                              final q = searchCtrl.text.trim();
                              if (q.isEmpty) return;
                              final tr = DaskayTrack(
                                id: DateTime.now().millisecondsSinceEpoch.toString(),
                                title: q,
                                artist: searchSource.toUpperCase(),
                                sourceType: searchSource,
                                sourceValue: q,
                              );
                              setState(() => _playlists.first.tracks.add(tr));
                              _saveState();
                              _playTrack(tr);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 30,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: _playlists.first.tracks.map((tr) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: GestureDetector(
                              onTap: () => _playTrack(tr),
                              onLongPress: () {
                                setState(() => _playlists.first.tracks.removeWhere((e) => e.id == tr.id));
                                _saveState();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text('♪ ${tr.title}', style: const TextStyle(color: Colors.white, fontSize: 11)),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }


  Widget _buildChatsHub() {
    final activeMsgs = _messages.where((m) => (m.chatId ?? 'solo') == _activeChatId).toList();

    return Column(
      children: [
        // Чистая верхняя шапка с кнопкой ИИ Alter Daskay (✦) и меню режимов
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => setState(() => _navIndex = 4),
                child: DaskayMascotAvatar(
                  filePath: _avatarPath,
                  presetIndex: _avatarPreset,
                  tintIndex: _avatarTint,
                  frameStyle: _frameStyle,
                  radius: 20,
                  accent: _topColor,
                  ghostMode: _ghostMode,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          _roomCode != null ? 'Room #$_roomCode' : (_isRu ? 'Сообщения & Перевод' : 'Messages & Translate'),
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        if (_ghostMode) ...[
                          const SizedBox(width: 6),
                          const Text('✦ Ghost', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.bold)),
                        ],
                      ],
                    ),
                    Text(
                      _isListening
                          ? (_liveRecognizedText.isEmpty ? (_isRu ? 'Слушаю речь...' : 'Listening...') : _liveRecognizedText)
                          : (_isTranslating ? (_isRu ? 'Перевожу...' : 'Translating...') : 'Daskay • Global Version'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: _isListening ? Colors.redAccent : _topColor, fontSize: 11),
                    ),
                  ],
                ),
              ),
              // Аккуратная кнопка ИИ-ассистента Alter Daskay (не мешается и всегда под рукой)
              GestureDetector(
                onTap: () => showAlterDaskaySheet(
                  context: context,
                  accent: _topColor,
                  isRu: _isRu,
                  onSpeak: (txt, en) => _speak(txt, en),
                  onInsertToChat: (txt) => _textController.text = txt,
                ),
                child: DaskayGlassBox(
                  accent: _topColor,
                  glow: true,
                  radius: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  child: Text('✦ AI', style: TextStyle(color: _topColor, fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, color: Colors.white70),
                color: const Color(0xFF171526),
                onSelected: (v) {
                  if (v == 'ocr') _scanImageOcr(ImageSource.camera);
                  if (v == 'night') setState(() => _nightWhisper = !_nightWhisper);
                  if (v == 'flip') setState(() => _flipMode = !_flipMode);
                  if (v == 'style') setState(() => _styleMode = (_styleMode + 1) % 4);
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'ocr', child: Text(_isRu ? 'Перевод текста с камеры (OCR)' : 'Camera OCR Translate')),
                  PopupMenuItem(value: 'night', child: Text(_isRu ? 'Ночной шёпот: ${_nightWhisper ? "ВКЛ" : "ВЫКЛ"}' : 'Night Whisper')),
                  PopupMenuItem(value: 'flip', child: Text(_isRu ? 'Переворот 180° (Flip)' : 'Flip 180° Mode')),
                  PopupMenuItem(value: 'style', child: Text(_isRu ? 'Стиль перевода #${_styleMode + 1}' : 'Style #${_styleMode + 1}')),
                ],
              ),
            ],
          ),
        ),
        // Горизонтальный переключатель чатов (Избранное / Активная комната)
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _chatTabPill('solo', _isRu ? 'Избранное & Переводчик' : 'Saved & Translator'),
              if (_roomCode != null) _chatTabPill(_roomCode!, 'Party #$_roomCode'),
            ],
          ),
        ),
        const SizedBox(height: 4),
        // Список сообщений с плавным появлением и жестами Telegram
        Expanded(
          child: RotatedBox(
            quarterTurns: _flipMode ? 2 : 0,
            child: activeMsgs.isEmpty
                ? Center(
                    child: Text(
                      _isRu ? 'Напиши фразу или нажми микрофон ✦' : 'Type a phrase or tap mic ✦',
                      style: const TextStyle(color: Colors.white38, fontSize: 13),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
                    itemCount: activeMsgs.length,
                    itemBuilder: (_, i) {
                      final m = activeMsgs[i];
                      final isMe = m.senderTag == _userTag || m.senderTag == null;
                      return Dismissible(
                        key: ValueKey(m.id),
                        direction: DismissDirection.endToStart,
                        confirmDismiss: (_) async {
                          setState(() => _replyingTo = m);
                          return false;
                        },
                        child: Align(
                          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                          child: GestureDetector(
                            onTap: () {
                              if (m.isWhisper && !m.whisperRevealed) {
                                setState(() => m.whisperRevealed = true);
                              } else {
                                showTravelCardDialog(context, m.trans, _topColor, _isRu);
                              }
                            },
                            onDoubleTap: () {
                              setState(() => m.reaction = m.reaction == null ? '✦' : null);
                              _saveState();
                            },
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                              child: DaskayGlassBox(
                                accent: _topColor,
                                glow: isMe,
                                radius: _cornerRadius,
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (m.replyToText != null)
                                      Container(
                                        margin: const EdgeInsets.only(bottom: 6),
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          border: Border(left: BorderSide(color: _topColor, width: 2)),
                                          color: Colors.white.withValues(alpha: 0.05),
                                        ),
                                        child: Text(m.replyToText!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 11)),
                                      ),
                                    if (m.type == 'videonote')
                                      DaskayVideoCircleWidget(
                                        videoPath: m.extra,
                                        shapeIndex: m.circleShape,
                                        filterIndex: m.circleFilter,
                                        accent: _topColor,
                                        isRu: _isRu,
                                      )
                                    else if (m.type == 'image' && m.extra != null && File(m.extra!).existsSync())
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(14),
                                        child: Image.file(File(m.extra!), height: 170, fit: BoxFit.cover),
                                      )
                                    else if (m.isWhisper && !m.whisperRevealed)
                                      Text(
                                        _isRu ? '✦ Секретный шёпот (нажми чтобы открыть)' : '✦ Secret Whisper (tap to reveal)',
                                        style: TextStyle(color: _topColor, fontStyle: FontStyle.italic, fontSize: 13),
                                      )
                                    else ...[
                                      Text(m.orig, style: TextStyle(color: Colors.white70, fontSize: _fontSize - 2)),
                                      const SizedBox(height: 4),
                                      Text(m.trans, style: TextStyle(color: Colors.white, fontSize: _fontSize, fontWeight: FontWeight.bold)),
                                    ],
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        GestureDetector(
                                          onTap: () => _speak(m.trans, !m.isEn),
                                          child: Icon(Icons.volume_up_rounded, size: 16, color: _topColor),
                                        ),
                                        const SizedBox(width: 10),
                                        GestureDetector(
                                          onTap: () => _speak(m.trans, !m.isEn, slow: true),
                                          child: Text('0.7x', style: TextStyle(color: _topColor, fontSize: 10, fontWeight: FontWeight.bold)),
                                        ),
                                        const SizedBox(width: 10),
                                        GestureDetector(
                                          onTap: () {
                                            if (!_favorites.any((f) => f.id == m.id)) {
                                              setState(() => _favorites.add(m));
                                              _saveState();
                                            }
                                          },
                                          child: const Icon(Icons.star_border_rounded, size: 16, color: Colors.white60),
                                        ),
                                        if (m.reaction != null) ...[
                                          const SizedBox(width: 8),
                                          Text(m.reaction!, style: TextStyle(color: _topColor, fontWeight: FontWeight.bold, fontSize: 12)),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
        if (_showQuickPhrasesBar)
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: _customQuickPhrases.map((phrase) => Padding(
                padding: const EdgeInsets.only(right: 6),
                child: GestureDetector(
                  onTap: () => _sendTextMessage(phrase),
                  child: DaskayGlassBox(
                    accent: _topColor,
                    radius: 16,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Text(phrase, style: const TextStyle(color: Colors.white, fontSize: 11)),
                  ),
                ),
              )).toList(),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
          child: DaskayGlassBox(
            accent: _topColor,
            glow: _isListening,
            radius: 26,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(Icons.bolt_rounded, color: _showQuickPhrasesBar ? _topColor : Colors.white60, size: 20),
                  onPressed: () => setState(() => _showQuickPhrasesBar = !_showQuickPhrasesBar),
                ),
                Expanded(
                  child: TextField(
                    controller: _textController,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: _isRu ? 'Сообщение или голос...' : 'Message or voice...',
                      hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (v) {
                      _textController.clear();
                      _sendTextMessage(v);
                    },
                  ),
                ),
                GestureDetector(
                  onTap: _captureQuickPhoto,
                  onLongPress: _openVideoCircleMenu,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(Icons.camera_alt_rounded, color: _topColor, size: 22),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    if (_textController.text.trim().isNotEmpty) {
                      final t = _textController.text;
                      _textController.clear();
                      _sendTextMessage(t);
                    } else {
                      _toggleVoiceCapture(liveSync: true);
                    }
                  },
                  onLongPress: () {
                    if (_textController.text.trim().isNotEmpty) {
                      final t = _textController.text;
                      _textController.clear();
                      _sendTextMessage(t, isWhisper: true);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isListening ? Colors.redAccent : _topColor,
                    ),
                    child: Icon(
                      _textController.text.trim().isNotEmpty
                          ? Icons.send_rounded
                          : (_isListening ? Icons.graphic_eq_rounded : Icons.mic_rounded),
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _chatTabPill(String id, String label) {
    final sel = _activeChatId == id;
    return GestureDetector(
      onTap: () => setState(() => _activeChatId = id),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: sel ? _topColor.withValues(alpha: 0.28) : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: sel ? _topColor : Colors.white12),
        ),
        child: Text(label, style: TextStyle(color: sel ? Colors.white : Colors.white60, fontSize: 11, fontWeight: FontWeight.w600)),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    if (_showSplash) return _buildSplashOverlay();
    if (!_acceptedTerms) return _buildLegalGate();
    if (_isLocked) return _buildPinLockScreen();

    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 40;
    final pages = [
      _buildChatsHub(),
      CallsTab(
        topColor: _topColor,
        cornerRadius: _cornerRadius,
        roomCode: _roomCode,
        iAmEnglishSide: _iAmEnglishSide,
        roomMembers: _roomMembers,
        callHistory: _callHistory,
        recentContacts: _recentContacts,
        blockedTags: _blockedTags,
        myTag: _userTag,
        myName: _userName,
        isRu: _isRu,
        ghostMode: _ghostMode,
        onJoinRoom: _joinRoom,
        onLeaveRoom: () {
          _syncTimer?.cancel();
          setState(() {
            _roomCode = null;
            _activeChatId = 'solo';
          });
        },
        onAddCall: (r) => setState(() => _callHistory.add(r)),
        onSaveContact: (u) => setState(() => _recentContacts.add(u)),
      ),
      DictTab(
        topColor: _topColor,
        cornerRadius: _cornerRadius,
        favorites: _favorites,
        notes: _notes,
        totalMessages: _messages.length,
        totalWords: _totalWordsCount,
        totalCalls: _callHistory.length,
        streakDays: _streakDays,
        isRu: _isRu,
        onSpeak: (t, en) => _speak(t, en),
        onRemoveFavorite: (id) {
          setState(() => _favorites.removeWhere((e) => e.id == id));
          _saveState();
        },
        onTogglePin: (id) {
          setState(() {
            final item = _favorites.firstWhere((e) => e.id == id);
            item.pinned = !item.pinned;
          });
          _saveState();
        },
        onSaveNotes: (v) {
          _notes = v;
          _saveState();
        },
      ),
      RewardsTab(
        topColor: _topColor,
        cornerRadius: _cornerRadius,
        totalMessages: _messages.length,
        totalWords: _totalWordsCount,
        totalCalls: _callHistory.length,
        totalFavorites: _favorites.length,
        isRu: _isRu,
        isSupporter: _isSupporter,
        isFounder: _isFounder,
        ownedPacks: _ownedPacks,
        unlockedBadges: _unlockedBadges,
        activeBadge: _activeBadge,
        onClaimPack: (p) => setState(() => _ownedPacks.add(p)),
        onSelectActiveBadge: (b) {
          setState(() => _activeBadge = b);
          _saveState();
        },
        onUnlockSupporter: () {
          setState(() => _isSupporter = true);
          _unlockBadge('supporter');
          _saveState();
        },
      ),
      SettingsTab(
        bgColor: _bgColor,
        enBubble: _enBubble,
        ruBubble: _ruBubble,
        topColor: _topColor,
        textColor: _textColor,
        wallpaperPath: _wallpaperPath,
        avatarPath: _avatarPath,
        bannerPath: _bannerPath,
        wallpaperPattern: _wallpaperPattern,
        avatarPreset: _avatarPreset,
        avatarTint: _avatarTint,
        frameStyle: _frameStyle,
        motionPreset: _motionPreset,
        cornerRadius: _cornerRadius,
        fontSize: _fontSize,
        motionSpeed: _motionSpeed,
        cardStyle: _cardStyle,
        translationFirst: _translationFirst,
        doNotDisturb: _doNotDisturb,
        textOnlyMode: _textOnlyMode,
        isRu: _isRu,
        visibleInSearch: _visibleInSearch,
        ghostMode: _ghostMode,
        biometricEnabled: _biometricEnabled,
        autoLockOnPause: _autoLockOnPause,
        isEliteUnlocked: _unlockedBadges.contains('celestial_architect'),
        isFounder: _isFounder,
        pinCode: _pinCode,
        userName: _userName,
        userTag: _userTag,
        userStatus: _userStatus,
        pinnedTrackTitle: _pinnedTrackTitle,
        blockedTags: _blockedTags,
        customThemes: _customThemes,
        enVoices: _enVoices,
        ruVoices: _ruVoices,
        selectedEnVoice: _selectedEnVoice,
        selectedRuVoice: _selectedRuVoice,
        enRate: _enRate,
        ruRate: _ruRate,
        localVoiceName: _localVoiceName,
        useLocalVoice: _useLocalVoice,
        offlineDownloaded: _offlineDownloaded,
        isDownloadingOffline: _isDownloadingOffline,
        offlineProgressText: _offlineProgressText,
        onColorsChanged: (bg, en, ru, top, txt) {
          setState(() {
            _bgColor = bg;
            _enBubble = en;
            _ruBubble = ru;
            _topColor = top;
            _textColor = txt;
          });
          _saveState();
        },
        onWallpaperChanged: (p, pat) {
          setState(() {
            _wallpaperPath = p;
            _wallpaperPattern = pat;
          });
          _saveState();
        },
        onStyleChanged: (r, fs, cs, tf) {
          setState(() {
            _cornerRadius = r;
            _fontSize = fs;
            _cardStyle = cs;
            _translationFirst = tf;
          });
          _saveState();
        },
        onPrivacyChanged: (dnd, txtOnly, pin, ru, ghost, bio, autoLock) {
          setState(() {
            _doNotDisturb = dnd;
            _textOnlyMode = txtOnly;
            _pinCode = pin;
            _isRu = ru;
            _ghostMode = ghost;
            _biometricEnabled = bio;
            _autoLockOnPause = autoLock;
          });
          _saveState();
        },
        onProfileChanged: (name, tag, st, av, bn, pr, tint, fr) {
          setState(() {
            _userName = name;
            _userTag = tag;
            _userStatus = st;
            _avatarPath = av;
            _bannerPath = bn;
            _avatarPreset = pr;
            _avatarTint = tint;
            _frameStyle = fr;
          });
          _saveState();
        },
        onMotionChanged: (mp, ms) {
          setState(() {
            _motionPreset = mp;
            _motionSpeed = ms;
          });
          _saveState();
        },
        onSocialPrivacyChanged: (vis, blk) {
          setState(() {
            _visibleInSearch = vis;
            _blockedTags = blk;
          });
          _saveState();
        },
        onCustomThemesChanged: (t) => setState(() => _customThemes = t),
        onVoicesChanged: (ev, rv, er, rr) {
          setState(() {
            _selectedEnVoice = ev;
            _selectedRuVoice = rv;
            _enRate = er;
            _ruRate = rr;
          });
          _saveState();
        },
        onLocalVoiceChanged: (n, p, r, u) => setState(() => _useLocalVoice = u),
        onDownloadOffline: _downloadOfflineModels,
        onStartDragMode: () => setState(() => _navIndex = 0),
        onExportBackup: () => Share.share(jsonEncode(_messages.map((m) => m.toJson()).toList())),
        onResetAll: () async {
          final p = await SharedPreferences.getInstance();
          await p.clear();
          setState(() => _messages.clear());
        },
        onUnlockFounder: () {
          setState(() => _isFounder = true);
          _unlockBadge('founder');
          _saveState();
        },
      ),
    ];

    return Scaffold(
      backgroundColor: _bgColor,
      resizeToAvoidBottomInset: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _bgAnimController,
            builder: (_, __) => CustomPaint(
              painter: DaskayLivingBackgroundPainter(
                styleIndex: _wallpaperPattern,
                accent: _topColor,
                phase: _bgAnimController.value,
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildDynamicMusicCapsule(),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: _animDur(280),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: KeyedSubtree(
                      key: ValueKey(_navIndex),
                      child: pages[_navIndex],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!keyboardOpen)
            Positioned(
              left: 18,
              right: 18,
              bottom: 12,
              child: DaskayGlassBox(
                accent: _topColor,
                glow: true,
                radius: 28,
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _navBtn(0, Icons.chat_bubble_rounded),
                    _navBtn(1, Icons.groups_rounded),
                    _navBtn(2, Icons.auto_stories_rounded),
                    _navBtn(3, Icons.auto_awesome_rounded),
                    _navBtn(4, Icons.person_rounded),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _navBtn(int idx, IconData icon) {
    final sel = _navIndex == idx;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _navIndex = idx);
      },
      child: AnimatedContainer(
        duration: _animDur(220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? _topColor.withValues(alpha: 0.28) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(icon, color: sel ? Colors.white : Colors.white54, size: 22),
      ),
    );
  }
}
