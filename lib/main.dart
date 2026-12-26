import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:local_auth/local_auth.dart';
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
      home: const DaskayRootShell(),
    );
  }
}

class DaskayRootShell extends StatefulWidget {
  const DaskayRootShell({super.key});
  @override
  State<DaskayRootShell> createState() => _DaskayRootShellState();
}

class _DaskayRootShellState extends State<DaskayRootShell> with TickerProviderStateMixin {
  bool _splashDone = false;
  bool _registered = false;
  bool _pinLocked = false;
  bool _decoyMode = false;
  bool _pinErrorFlash = false;
  String _pinInput = '';

  int _navIndex = 0;
  String? _activeThreadId;

  Color _bgColor = const Color(0xFF0A0912);
  Color _enBubbleColor = const Color(0xFF161426);
  Color _ruBubbleColor = const Color(0xFF231D3D);
  Color _topColor = const Color(0xFF9B6BFF);
  Color _textColor = Colors.white;
  bool _isLightTheme = false;
  bool _circadianAuto = false;
  int _surfaceMaterial = 0;
  int _wallpaperStyle = 0;
  double _cardRadius = 22.0;
  double _borderWidth = 1.1;
  double _glassOpacity = 0.08;
  int _textStyleMode = 0;
  double _fontSize = 15.0;
  bool _highRefreshMode = true;
  bool _ghostMode = false;
  bool _simpleMode = false;
  bool _layoutEditMode = false;
  bool _isRu = true;
  bool _isOriginCreator = false;
  bool _aiAutoSpeak = true;
  String _myName = 'Daskay User';
  String _myTag = '@user';
  String _myBio = '';
  String _myStatus = 'В сети';
  String _activeBadge = '';
  String? _avatarPath;
  String? _bannerPath;
  int _avatarPreset = 0;
  int _avatarTint = 0;
  int _frameStyle = 0;
  String _appPin = '';
  String _decoyPin = '';
  bool _biometricEnabled = false;
  double _speechRate = 0.52;
  bool _nightWhisper = false;
  String _notes = '';
  int _totalMessages = 0;
  int _totalWords = 0;
  final List<String> _unlockedBadges = ['first_word'];
  final List<DaskayThemePreset> _customThemes = [];

  final List<DaskayChatThread> _threads = [];
  final List<ChatMessage> _messages = [];
  final List<CallRecord> _callHistory = [];
  String? _roomCode;
  bool _roomEnSide = false;

  final AudioPlayer _musicPlayer = AudioPlayer();
  final FlutterTts _tts = FlutterTts();
  final SpeechToText _speech = SpeechToText();
  final TextEditingController _inputCtrl = TextEditingController();
  final TextEditingController _musicSearchCtrl = TextEditingController();

  DaskayTrack _currentTrack = const DaskayTrack(id: 'amb_0', title: 'Silk Rain Ambient', artist: 'Daskay Sound', sourceType: 'ambient', streamUrl: '0');
  List<DaskayTrack> _searchTracks = [];
  bool _isPlayingMusic = false;
  bool _playerExpanded = false;
  bool _isListening = false;
  bool _listenEn = false;

  late AnimationController _bgAnimCtrl;
  late AnimationController _shatterCtrl;
  Offset _inputPadOffset = Offset.zero;
  double _inputPadScale = 1.0;

  @override
  void initState() {
    super.initState();
    _bgAnimCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
    _shatterCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 480));
    _loadAll();
  }

  @override
  void dispose() {
    _bgAnimCtrl.dispose();
    _shatterCtrl.dispose();
    _musicPlayer.dispose();
    _inputCtrl.dispose();
    _musicSearchCtrl.dispose();
    super.dispose();
  }

  void _seedInitialThreads() {
    if (_threads.isNotEmpty) return;
    _threads.addAll([
      DaskayChatThread(id: 'guide', title: 'Daskay Guide • Ознакомление', tag: '@guide', subtitle: 'Добро пожаловать в Daskay Global ✦', avatarPreset: 0, avatarTint: 0, frameStyle: 2, isPinned: true, isBot: true, botType: 'guide'),
      DaskayChatThread(id: 'alter', title: 'Alter Daskay ✦', tag: '@alter', subtitle: 'Живой голосовой ИИ-помощник', avatarPreset: 6, avatarTint: 5, frameStyle: 3, isPinned: true, isBot: true, botType: 'alter'),
      DaskayChatThread(id: 'saved', title: 'Избранное ☆', tag: '@saved', subtitle: 'Заметки, мысли и капсулы времени', avatarPreset: 3, avatarTint: 4, frameStyle: 1, isPinned: true),
      DaskayChatThread(id: 'alex_ny', title: 'Alex (New York) • Тест', tag: '@alex_ny', subtitle: 'Собеседник для проверки перевода', avatarPreset: 2, avatarTint: 2, frameStyle: 1, isBot: true, botType: 'alex_ny'),
      DaskayChatThread(id: 'mom', title: 'Мама ♡', tag: '@mom', subtitle: 'Личный чат', avatarPreset: 4, avatarTint: 3),
      DaskayChatThread(id: 'friend', title: 'Друг ✦', tag: '@friend', subtitle: 'Личный чат', avatarPreset: 1, avatarTint: 1),
    ]);
    _messages.addAll([
      ChatMessage(id: 'g1', chatId: 'guide', orig: 'Добро пожаловать в Daskay Global! Сверху крупная вкладка Переводчик ✦, рядом ваши Чаты, сверху — капсула музыки с полными треками.', trans: 'Welcome to Daskay Global! Smooth 120 FPS interface, top Translator ✦, Chats, and full-track music capsule.', isEn: false),
      ChatMessage(id: 'g2', chatId: 'guide', orig: 'Нажмите ◈ Нарисовать текст в строке ввода, поговорите с Alter Daskay ✦ или проверьте звонок с Alex (New York) на одном телефоне!', trans: 'Try AirWrite canvas, chat with Alter Daskay ✦, or test a solo call with Alex (New York)!', isEn: false),
    ]);
  }

  Future<void> _loadAll() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _registered = p.getBool('dask_reg') ?? false;
      _myName = p.getString('dask_name') ?? 'Daskay User';
      _myTag = p.getString('dask_tag') ?? '@user';
      _myBio = p.getString('dask_bio') ?? '';
      _activeBadge = p.getString('dask_badge') ?? '';
      _avatarPath = p.getString('dask_av_path');
      _bannerPath = p.getString('dask_bn_path');
      _avatarPreset = p.getInt('dask_av_preset') ?? 0;
      _avatarTint = p.getInt('dask_av_tint') ?? 0;
      _frameStyle = p.getInt('dask_frame') ?? 0;
      _appPin = p.getString('dask_pin') ?? '';
      _decoyPin = p.getString('dask_dpin') ?? '';
      _biometricEnabled = p.getBool('dask_bio_auth') ?? false;
      _isLightTheme = p.getBool('dask_light') ?? false;
      _circadianAuto = p.getBool('dask_circadian') ?? false;
      _surfaceMaterial = p.getInt('dask_material') ?? 0;
      _wallpaperStyle = p.getInt('dask_wall') ?? 0;
      _cardRadius = p.getDouble('dask_radius') ?? 22.0;
      _borderWidth = p.getDouble('dask_bwidth') ?? 1.1;
      _glassOpacity = p.getDouble('dask_gopacity') ?? 0.08;
      _textStyleMode = p.getInt('dask_tstyle') ?? 0;
      _ghostMode = p.getBool('dask_ghost') ?? false;
      _isRu = p.getBool('dask_ru') ?? true;
      _isOriginCreator = p.getBool('dask_origin') ?? false;
      _speechRate = p.getDouble('dask_rate') ?? 0.52;
      _nightWhisper = p.getBool('dask_whisper') ?? false;
      _notes = p.getString('dask_notes') ?? '';
      _totalMessages = p.getInt('dask_tmsg') ?? 0;
      _totalWords = p.getInt('dask_twords') ?? 0;
      final bgInt = p.getInt('dask_bg');
      final topInt = p.getInt('dask_top');
      if (bgInt != null) _bgColor = Color(bgInt);
      if (topInt != null) _topColor = Color(topInt);
      _textColor = _isLightTheme ? const Color(0xFF11131C) : Colors.white;
      final thRaw = p.getString('dask_threads');
      if (thRaw != null) {
        _threads.clear();
        for (final e in jsonDecode(thRaw)) {
          _threads.add(DaskayChatThread.fromJson(Map<String, dynamic>.from(e)));
        }
      }
      final msgRaw = p.getString('dask_msgs');
      if (msgRaw != null) {
        _messages.clear();
        for (final e in jsonDecode(msgRaw)) {
          _messages.add(ChatMessage.fromJson(Map<String, dynamic>.from(e)));
        }
      }
      _seedInitialThreads();
      if (_appPin.isNotEmpty) _pinLocked = true;
    });
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (mounted) setState(() => _splashDone = true);
    });
    if (_pinLocked && _biometricEnabled) {
      try {
        final ok = await LocalAuthentication().authenticate(localizedReason: 'Unlock Daskay');
        if (ok && mounted) setState(() => _pinLocked = false);
      } catch (_) {}
    }
  }

  Future<void> _saveState() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('dask_reg', _registered);
    await p.setString('dask_name', _myName);
    await p.setString('dask_tag', _myTag);
    await p.setString('dask_bio', _myBio);
    await p.setString('dask_badge', _activeBadge);
    if (_avatarPath != null) await p.setString('dask_av_path', _avatarPath!);
    if (_bannerPath != null) await p.setString('dask_bn_path', _bannerPath!);
    await p.setInt('dask_av_preset', _avatarPreset);
    await p.setInt('dask_av_tint', _avatarTint);
    await p.setInt('dask_frame', _frameStyle);
    await p.setString('dask_pin', _appPin);
    await p.setBool('dask_light', _isLightTheme);
    await p.setBool('dask_circadian', _circadianAuto);
    await p.setInt('dask_material', _surfaceMaterial);
    await p.setInt('dask_wall', _wallpaperStyle);
    await p.setDouble('dask_radius', _cardRadius);
    await p.setDouble('dask_bwidth', _borderWidth);
    await p.setDouble('dask_gopacity', _glassOpacity);
    await p.setInt('dask_tstyle', _textStyleMode);
    await p.setBool('dask_ghost', _ghostMode);
    await p.setBool('dask_ru', _isRu);
    await p.setBool('dask_origin', _isOriginCreator);
    await p.setInt('dask_bg', _bgColor.toARGB32());
    await p.setInt('dask_top', _topColor.toARGB32());
    await p.setString('dask_notes', _notes);
    await p.setInt('dask_tmsg', _totalMessages);
    await p.setInt('dask_twords', _totalWords);
    await p.setString('dask_threads', jsonEncode(_threads.map((e) => e.toJson()).toList()));
    await p.setString('dask_msgs', jsonEncode(_messages.map((e) => e.toJson()).toList()));
  }
  Future<void> _speakText(String text, bool isEn) async {
    await _tts.setLanguage(isEn ? 'en-US' : 'ru-RU');
    await _tts.setSpeechRate(_speechRate);
    await _tts.setVolume(_nightWhisper ? 0.35 : 1.0);
    await _tts.speak(text);
  }

  Future<String> _translateAuto(String text, bool fromEn) async {
    final sl = fromEn ? 'en' : 'ru';
    final tl = fromEn ? 'ru' : 'en';
    final cached = await DaskayServices.getCachedTranslation(text);
    if (cached != null) return cached;
    final g = await DaskayServices.translateGoogle(text, sl, tl);
    if (g != null) return g;
    final mm = await DaskayServices.translateMyMemory(text, sl, tl);
    if (mm != null) return mm;
    try {
      final tr = OnDeviceTranslator(
        sourceLanguage: fromEn ? TranslateLanguage.english : TranslateLanguage.russian,
        targetLanguage: fromEn ? TranslateLanguage.russian : TranslateLanguage.english,
      );
      final out = await tr.translateText(text);
      await tr.close();
      return out;
    } catch (_) {}
    return DaskayServices.translateBuiltInOffline(text, fromEn) ?? text;
  }

  Future<void> _playTrack(DaskayTrack t) async {
    setState(() {
      _currentTrack = t;
      _isPlayingMusic = true;
    });
    await _musicPlayer.stop();
    if (t.sourceType == 'ambient') {
      final path = await DaskayServices.generateAmbientWav(int.tryParse(t.streamUrl) ?? 0);
      await _musicPlayer.setReleaseMode(ReleaseMode.loop);
      await _musicPlayer.play(DeviceFileSource(path));
    } else if (t.sourceType == 'audius') {
      await _musicPlayer.setReleaseMode(ReleaseMode.release);
      await _musicPlayer.play(UrlSource(t.streamUrl));
    }
  }

  Future<void> _sendMessage(String rawText, {String? customChatId, String msgType = 'text', String? extraPath, int? unlockAtMs}) async {
    final text = rawText.trim();
    if (text.isEmpty && extraPath == null) return;
    final targetChat = customChatId ?? (_navIndex == 0 ? 'translator' : (_activeThreadId ?? 'saved'));
    final isEn = DaskayServices.detectIsEnglish(text);
    final trans = text.isEmpty ? '' : await _translateAuto(text, isEn);

    final msg = ChatMessage(
      id: '${DateTime.now().millisecondsSinceEpoch}',
      orig: text,
      trans: trans,
      isEn: isEn,
      type: msgType,
      extra: extraPath,
      chatId: targetChat,
      unlockAt: unlockAtMs,
      senderTag: _myTag,
      senderName: _myName,
      textStyleMode: _textStyleMode,
    );

    setState(() {
      _messages.add(msg);
      _totalMessages++;
      _totalWords += text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
      if (_totalMessages >= 5 && !_unlockedBadges.contains('first_word')) _unlockedBadges.add('first_word');
      if (_totalWords >= 70 && !_unlockedBadges.contains('word_master_70')) _unlockedBadges.add('word_master_70');
      if (_totalWords >= 300 && !_unlockedBadges.contains('celestial_architect')) _unlockedBadges.add('celestial_architect');
    });
    _saveState();

    if (targetChat == 'translator' && trans.isNotEmpty) {
      await _speakText(trans, !isEn);
    } else if (targetChat == 'alter') {
      final hist = _messages.where((m) => m.chatId == 'alter').toList();
      final reply = await DaskayServices.askAlterDaskayWithMemory(hist, text, _isRu);
      final botMsg = ChatMessage(id: '${DateTime.now().millisecondsSinceEpoch}_ai', orig: reply, trans: '', isEn: false, chatId: 'alter', senderTag: '@alter', senderName: 'Alter Daskay ✦');
      if (mounted) {
        setState(() => _messages.add(botMsg));
        _saveState();
        if (_aiAutoSpeak) await _speakText(reply, DaskayServices.detectIsEnglish(reply));
      }
    } else if (targetChat == 'alex_ny') {
      final enText = isEn ? text : trans;
      final hist = _messages.where((m) => m.chatId == 'alex_ny').toList();
      final alexEn = await DaskayServices.askAlexNewYorkBot(hist, enText);
      final alexRu = await _translateAuto(alexEn, true);
      final alexMsg = ChatMessage(id: '${DateTime.now().millisecondsSinceEpoch}_ax', orig: alexEn, trans: alexRu, isEn: true, chatId: 'alex_ny', senderTag: '@alex_ny', senderName: 'Alex (NY)');
      if (mounted) {
        setState(() => _messages.add(alexMsg));
        _saveState();
        await _speakText(alexEn, true);
      }
    }
  }

  Future<void> _startVoiceInput(bool englishMic) async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }
    final ok = await _speech.initialize();
    if (!ok) return;
    setState(() {
      _isListening = true;
      _listenEn = englishMic;
    });
    await _speech.listen(
      localeId: englishMic ? 'en_US' : 'ru_RU',
      pauseFor: const Duration(seconds: 3),
      onResult: (r) {
        if (r.finalResult) {
          setState(() => _isListening = false);
          if (r.recognizedWords.trim().isNotEmpty) {
            _sendMessage(r.recognizedWords.trim());
          }
        }
      },
    );
  }
  Future<void> _syncDeviceContacts() async {
    final nameCtrl = TextEditingController();
    final tagCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF141322),
        title: Text(_isRu ? 'Новый чат / Контакт ✦' : 'New Chat / Contact ✦', style: const TextStyle(color: Colors.white, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, style: const TextStyle(color: Colors.white), decoration: InputDecoration(hintText: _isRu ? 'Имя друга' : 'Friend Name', hintStyle: const TextStyle(color: Colors.white38))),
            const SizedBox(height: 8),
            TextField(controller: tagCtrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: '@username', hintStyle: TextStyle(color: Colors.white38))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_isRu ? 'Отмена' : 'Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _topColor),
            onPressed: () {
              final n = nameCtrl.text.trim();
              if (n.isNotEmpty) {
                setState(() {
                  _threads.add(DaskayChatThread(
                    id: 'c_${DateTime.now().millisecondsSinceEpoch}',
                    title: n,
                    tag: DaskayServices.cleanTag(tagCtrl.text.isEmpty ? n : tagCtrl.text),
                    subtitle: _isRu ? 'Личный чат' : 'Direct chat',
                    avatarPreset: n.length % 8,
                    avatarTint: n.codeUnitAt(0) % 8,
                  ));
                });
                _saveState();
              }
              Navigator.pop(ctx);
            },
            child: Text(_isRu ? 'Создать ✦' : 'Create ✦'),
          ),
        ],
      ),
    );
  }

  void _triggerSimpleModeWithShatter() {
    HapticFeedback.heavyImpact();
    _shatterCtrl.forward(from: 0.0);
    Future.delayed(const Duration(milliseconds: 160), () {
      if (mounted) setState(() => _simpleMode = !_simpleMode);
    });
  }

  void _onPinDigit(String d) {
    setState(() {
      _pinErrorFlash = false;
      _pinInput += d;
      if (_pinInput.length == 4) {
        if (_pinInput == _appPin) {
          _pinLocked = false;
          _decoyMode = false;
          _pinInput = '';
        } else if (_decoyPin.isNotEmpty && _pinInput == _decoyPin) {
          _pinLocked = false;
          _decoyMode = true;
          _pinInput = '';
        } else {
          HapticFeedback.heavyImpact();
          _pinErrorFlash = true;
          _pinInput = '';
        }
      }
    });
  }

  TextStyle _styledText(Color col, double size, {FontWeight weight = FontWeight.normal}) {
    if (_textStyleMode == 1) return TextStyle(color: col, fontSize: size, fontWeight: weight, letterSpacing: 1.1);
    if (_textStyleMode == 2) return TextStyle(color: col, fontSize: size, fontWeight: weight, fontStyle: FontStyle.italic);
    return TextStyle(color: col, fontSize: size, fontWeight: weight);
  }

  @override
  Widget build(BuildContext context) {
    final circadian = _circadianAuto ? DaskayServices.computeCircadianPalette(DateTime.now()) : [_bgColor, _topColor];
    final activeBg = circadian[0];
    final activeAccent = circadian[1];
    final isLight = _circadianAuto ? activeBg.computeLuminance() > 0.45 : _isLightTheme;
    final txt = isLight ? const Color(0xFF11131C) : Colors.white;

    if (!_splashDone) {
      return Scaffold(
        backgroundColor: const Color(0xFF0A0912),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Daskay', style: TextStyle(color: activeAccent, fontSize: 36, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
              const SizedBox(height: 6),
              const Text('GLOBAL VERSION', style: TextStyle(color: Colors.white54, fontSize: 11, letterSpacing: 3.5)),
            ],
          ),
        ),
      );
    }

    if (!_registered) {
      return DaskayAuthScreen(
        accent: activeAccent,
        isRu: _isRu,
        onAuthenticated: ({
          required name,
          required tag,
          required bio,
          required pin,
          required avatarPreset,
          required avatarTint,
          required isRuLang,
          loadedBadge,
          loadedTrack,
          loadedOrigin = false,
        }) {
          setState(() {
            _registered = true;
            _myName = name;
            _myTag = tag;
            _myBio = bio;
            _appPin = pin;
            _avatarPreset = avatarPreset;
            _avatarTint = avatarTint;
            _isRu = isRuLang;
            if (loadedBadge != null) _activeBadge = loadedBadge;
            if (loadedOrigin) _isOriginCreator = true;
          });
          _saveState();
        },
      );
    }

    if (_pinLocked) {
      return Scaffold(
        backgroundColor: activeBg,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Daskay Lock ✦', style: TextStyle(color: txt, fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _pinErrorFlash ? Colors.redAccent : (i < _pinInput.length ? activeAccent : txt.withValues(alpha: 0.18)),
                    boxShadow: _pinErrorFlash ? [const BoxShadow(color: Colors.redAccent, blurRadius: 12)] : [],
                  ),
                )),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                alignment: WrapAlignment.center,
                children: ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'].map((d) => SizedBox(
                  width: 68,
                  height: 54,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(foregroundColor: txt, side: BorderSide(color: activeAccent.withValues(alpha: 0.35))),
                    onPressed: () => _onPinDigit(d),
                    child: Text(d, style: const TextStyle(fontSize: 20)),
                  ),
                )).toList(),
              ),
            ],
          ),
        ),
      );
    }
    final visibleThreads = _decoyMode
        ? _threads.where((t) => t.id == 'guide' || t.id == 'saved').toList()
        : ([..._threads]..sort((a, b) => (b.isPinned ? 1 : 0).compareTo(a.isPinned ? 1 : 0)));

    Widget bodyView;
    if (_simpleMode) {
      bodyView = _buildSimpleZenView(txt, activeAccent, isLight);
    } else if (_navIndex == 0) {
      bodyView = _buildTranslatorView(txt, activeAccent, isLight);
    } else if (_navIndex == 1) {
      bodyView = _activeThreadId == null
          ? _buildChatsListView(visibleThreads, txt, activeAccent, isLight)
          : _buildSingleThreadView(_activeThreadId!, txt, activeAccent, isLight);
    } else if (_navIndex == 2) {
      bodyView = CallsTab(
        topColor: activeAccent,
        isLight: isLight,
        surfaceMaterial: _surfaceMaterial,
        roomCode: _roomCode,
        iAmEnglishSide: _roomEnSide,
        roomMembers: const [],
        callHistory: _callHistory,
        isRu: _isRu,
        onJoinRoom: (code, en) => setState(() { _roomCode = code; _roomEnSide = en; }),
        onLeaveRoom: () => setState(() => _roomCode = null),
        onAddCall: (rec) => setState(() => _callHistory.insert(0, rec)),
        onTranslate: _translateAuto,
        onSpeak: _speakText,
      );
    } else if (_navIndex == 3) {
      bodyView = DictTab(
        topColor: activeAccent,
        isLight: isLight,
        surfaceMaterial: _surfaceMaterial,
        favorites: _messages.where((m) => m.pinned).toList(),
        notes: _notes,
        totalMessages: _totalMessages,
        totalWords: _totalWords,
        isRu: _isRu,
        onSpeak: _speakText,
        onRemoveFavorite: (id) => setState(() {
          for (final m in _messages) { if (m.id == id) m.pinned = false; }
        }),
        onSaveNotes: (v) { _notes = v; _saveState(); },
      );
    } else if (_navIndex == 4) {
      bodyView = RewardsTab(
        topColor: activeAccent,
        isLight: isLight,
        surfaceMaterial: _surfaceMaterial,
        totalMessages: _totalMessages,
        totalWords: _totalWords,
        totalCalls: _callHistory.length,
        isRu: _isRu,
        isOrigin: _isOriginCreator,
        unlockedBadges: _unlockedBadges,
        activeBadge: _activeBadge,
        onSelectActiveBadge: (b) { setState(() => _activeBadge = b); _saveState(); },
      );
    } else {
      bodyView = SettingsTab(
        bgColor: activeBg,
        enBubbleColor: _enBubbleColor,
        ruBubbleColor: _ruBubbleColor,
        topColor: activeAccent,
        textColor: txt,
        isLightTheme: isLight,
        circadianAuto: _circadianAuto,
        surfaceMaterial: _surfaceMaterial,
        wallpaperStyle: _wallpaperStyle,
        cardRadius: _cardRadius,
        borderWidth: _borderWidth,
        glassOpacity: _glassOpacity,
        textStyleMode: _textStyleMode,
        fontSize: _fontSize,
        highRefreshMode: _highRefreshMode,
        ghostMode: _ghostMode,
        simpleMode: _simpleMode,
        layoutEditMode: _layoutEditMode,
        isRu: _isRu,
        isOriginCreator: _isOriginCreator,
        myName: _myName,
        myTag: _myTag,
        myBio: _myBio,
        myStatus: _myStatus,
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
        customThemes: _customThemes,
        onToggleLightDark: () { setState(() => _isLightTheme = !_isLightTheme); _saveState(); },
        onToggleSimpleMode: _triggerSimpleModeWithShatter,
        onToggleLayoutEdit: (v) => setState(() => _layoutEditMode = v),
        onOriginUnlocked: (v) { setState(() { _isOriginCreator = v; _activeBadge = 'origin_creator'; }); _saveState(); },
        onUpdate: ({bg, en, ru, top, txt, circadian, material, wall, radius, bWidth, gOpacity, tStyle, fSize, highFps, ghost, ruLang, name, tag, bio, status, badge, avPath, bnPath, avPreset, avTint, fStyle, pin, dPin, bioAuth, rate, whisper}) {
          setState(() {
            if (bg != null) _bgColor = bg;
            if (en != null) _enBubbleColor = en;
            if (ru != null) _ruBubbleColor = ru;
            if (top != null) _topColor = top;
            if (circadian != null) _circadianAuto = circadian;
            if (material != null) _surfaceMaterial = material;
            if (wall != null) _wallpaperStyle = wall;
            if (radius != null) _cardRadius = radius;
            if (bWidth != null) _borderWidth = bWidth;
            if (gOpacity != null) _glassOpacity = gOpacity;
            if (tStyle != null) _textStyleMode = tStyle;
            if (ghost != null) _ghostMode = ghost;
            if (ruLang != null) _isRu = ruLang;
            if (name != null) _myName = name;
            if (tag != null) _myTag = tag;
            if (bio != null) _myBio = bio;
            if (badge != null) _activeBadge = badge;
            if (avPath != null) _avatarPath = avPath.isEmpty ? null : avPath;
            if (bnPath != null) _bannerPath = bnPath;
            if (avPreset != null) _avatarPreset = avPreset;
            if (avTint != null) _avatarTint = avTint;
            if (fStyle != null) _frameStyle = fStyle;
            if (bioAuth != null) _biometricEnabled = bioAuth;
            if (rate != null) _speechRate = rate;
            if (whisper != null) _nightWhisper = whisper;
          });
          _saveState();
        },
        onSaveCustomTheme: _saveState,
        onResetCustom: () { setState(() { _surfaceMaterial = 0; _wallpaperStyle = 0; _cardRadius = 22; _borderWidth = 1.1; _glassOpacity = 0.08; _textStyleMode = 0; }); _saveState(); },
        onResetSettings: () { setState(() { _isLightTheme = false; _circadianAuto = false; _ghostMode = false; _speechRate = 0.52; }); _saveState(); },
        onResetAll: () async { final p = await SharedPreferences.getInstance(); await p.clear(); setState(() => _registered = false); },
      );
    }

    return Scaffold(
      backgroundColor: activeBg,
      body: Stack(
        children: [
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _bgAnimCtrl,
              builder: (ctx, child) => CustomPaint(
                size: Size.infinite,
                painter: DaskayLivingBackgroundPainter(styleIndex: _wallpaperStyle, accent: activeAccent, isLight: isLight, phase: _bgAnimCtrl.value),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                if (!_simpleMode) _buildTopMusicAndHeader(txt, activeAccent, isLight),
                if (_simpleMode)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Daskay Lite ◈', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 18)),
                        FilledButton.tonal(
                          onPressed: _triggerSimpleModeWithShatter,
                          child: Text(_isRu ? 'Полный режим ✦' : 'Full Mode ✦', style: const TextStyle(fontSize: 11)),
                        ),
                      ],
                    ),
                  ),
                Expanded(child: bodyView),
              ],
            ),
          ),
          if (!_simpleMode) _buildBottomDock(txt, activeAccent, isLight),
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _shatterCtrl,
              builder: (ctx, child) => CustomPaint(
                size: Size.infinite,
                painter: LiquidGlassShatterPainter(progress: _shatterCtrl.value, accent: activeAccent),
              ),
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildTopMusicAndHeader(Color txt, Color accent, bool isLight) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => setState(() => _playerExpanded = !_playerExpanded),
            child: DaskayGlassBox(
              accent: accent,
              isLight: isLight,
              surfaceMaterial: _surfaceMaterial,
              radius: 20,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(Icons.music_note_rounded, color: accent, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('${_currentTrack.title} • ${_currentTrack.artist}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: txt, fontSize: 12, fontWeight: FontWeight.w600)),
                      ),
                      GestureDetector(
                        onTap: () async {
                          if (_isPlayingMusic) {
                            await _musicPlayer.pause();
                            setState(() => _isPlayingMusic = false);
                          } else {
                            await _playTrack(_currentTrack);
                          }
                        },
                        child: Icon(_isPlayingMusic ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded, color: accent, size: 24),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: _triggerSimpleModeWithShatter,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: accent.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)),
                          child: Text('Lite ◈', style: TextStyle(color: txt, fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                  if (_playerExpanded) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _musicSearchCtrl,
                            style: TextStyle(color: txt, fontSize: 12),
                            decoration: InputDecoration(
                              hintText: _isRu ? 'Найти полный трек без VPN...' : 'Search full track...',
                              hintStyle: TextStyle(color: txt.withValues(alpha: 0.4), fontSize: 11),
                              isDense: true,
                            ),
                            onSubmitted: (q) async {
                              final list = await DaskayServices.searchFullTracksInApp(q);
                              if (mounted) setState(() => _searchTracks = list);
                            },
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.search_rounded, color: accent, size: 20),
                          onPressed: () async {
                            final list = await DaskayServices.searchFullTracksInApp(_musicSearchCtrl.text);
                            if (mounted) setState(() => _searchTracks = list);
                          },
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 6,
                      children: [
                        ActionChip(label: const Text('Яндекс ♪', style: TextStyle(fontSize: 10)), onPressed: () => openDaskBrowser(context, initialUrl: DaskayServices.buildWebMusicUrl('yandex', _musicSearchCtrl.text), accent: accent, isRu: _isRu)),
                        ActionChip(label: const Text('VK ♪', style: TextStyle(fontSize: 10)), onPressed: () => openDaskBrowser(context, initialUrl: DaskayServices.buildWebMusicUrl('vk', _musicSearchCtrl.text), accent: accent, isRu: _isRu)),
                        ActionChip(label: const Text('SoundCloud ♪', style: TextStyle(fontSize: 10)), onPressed: () => openDaskBrowser(context, initialUrl: DaskayServices.buildWebMusicUrl('soundcloud', _musicSearchCtrl.text), accent: accent, isRu: _isRu)),
                      ],
                    ),
                    if (_searchTracks.isNotEmpty)
                      SizedBox(
                        height: 115,
                        child: ListView.builder(
                          itemCount: _searchTracks.length,
                          itemBuilder: (ctx, i) {
                            final t = _searchTracks[i];
                            return ListTile(
                              dense: true,
                              title: Text(t.title, maxLines: 1, style: TextStyle(color: txt, fontSize: 12)),
                              subtitle: Text(t.artist, style: TextStyle(color: txt.withValues(alpha: 0.55), fontSize: 10)),
                              trailing: Icon(Icons.play_arrow_rounded, color: accent),
                              onTap: () => _playTrack(t),
                            );
                          },
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: GestureDetector(
                  onTap: () => setState(() { _navIndex = 0; _activeThreadId = null; }),
                  child: DaskayGlassBox(
                    accent: accent,
                    isLight: isLight,
                    surfaceMaterial: _surfaceMaterial,
                    glow: _navIndex == 0,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Center(
                      child: Text(_isRu ? 'Переводчик ✦' : 'Translator ✦', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 14)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: () => setState(() => _navIndex = 1),
                  child: DaskayGlassBox(
                    accent: accent,
                    isLight: isLight,
                    surfaceMaterial: _surfaceMaterial,
                    glow: _navIndex == 1,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Center(
                      child: Text(_isRu ? 'Чаты' : 'Chats', style: TextStyle(color: txt, fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  Widget _buildTranslatorView(Color txt, Color accent, bool isLight) {
    final trMsgs = _messages.where((m) => m.chatId == 'translator').toList();
    return Column(
      children: [
        Expanded(
          child: trMsgs.isEmpty
              ? Center(child: Text(_isRu ? 'Напиши или скажи фразу для живого перевода ✦' : 'Type or speak for live translation ✦', style: TextStyle(color: txt.withValues(alpha: 0.55), fontSize: 13)))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  itemCount: trMsgs.length,
                  itemBuilder: (ctx, i) => _buildMessageBubble(trMsgs[i], txt, accent, isLight),
                ),
        ),
        _buildInputPad(txt, accent, isLight, showVoicePair: true),
        const SizedBox(height: 84),
      ],
    );
  }

  Widget _buildChatsListView(List<DaskayChatThread> threads, Color txt, Color accent, bool isLight) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(_isRu ? 'Диалоги ✦' : 'Chats ✦', style: TextStyle(color: txt, fontSize: 18, fontWeight: FontWeight.bold)),
            TextButton.icon(
              icon: Icon(Icons.person_add_alt_1_rounded, color: accent, size: 16),
              label: Text(_isRu ? 'Новый чат' : 'New Chat', style: TextStyle(color: accent, fontSize: 12)),
              onPressed: _syncDeviceContacts,
            ),
          ],
        ),
        ...threads.map((t) => GestureDetector(
          onTap: () => setState(() => _activeThreadId = t.id),
          onLongPress: () => _showThreadActions(t, accent),
          child: DaskayGlassBox(
            accent: accent,
            isLight: isLight,
            surfaceMaterial: _surfaceMaterial,
            margin: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                DaskayMascotAvatar(presetIndex: t.avatarPreset, tintIndex: t.avatarTint, frameStyle: t.frameStyle, radius: 22, accent: accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(t.title, style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 14))),
                          if (t.isPinned) Icon(Icons.push_pin_rounded, color: accent, size: 14),
                          if (t.isMuted) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.volume_off_rounded, color: Colors.white38, size: 14)),
                        ],
                      ),
                      Text(t.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: txt.withValues(alpha: 0.6), fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        )),
      ],
    );
  }

  void _showThreadActions(DaskayChatThread t, Color accent) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF141322),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(Icons.push_pin_rounded, color: accent),
            title: Text(t.isPinned ? 'Открепить чат' : 'Закрепить сверху', style: const TextStyle(color: Colors.white)),
            onTap: () { Navigator.pop(ctx); setState(() => t.isPinned = !t.isPinned); _saveState(); },
          ),
          ListTile(
            leading: const Icon(Icons.notifications_off_outlined, color: Colors.white70),
            title: const Text('Без звука на 1 час', style: TextStyle(color: Colors.white)),
            onTap: () { Navigator.pop(ctx); setState(() => t.mutedUntil = DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch); _saveState(); },
          ),
          ListTile(
            leading: const Icon(Icons.volume_off_rounded, color: Colors.redAccent),
            title: const Text('Выключить звук навсегда', style: TextStyle(color: Colors.white)),
            onTap: () { Navigator.pop(ctx); setState(() => t.mutedUntil = t.isMuted ? 0 : -1); _saveState(); },
          ),
        ],
      ),
    );
  }

  Widget _buildSingleThreadView(String threadId, Color txt, Color accent, bool isLight) {
    final thread = _threads.firstWhere((t) => t.id == threadId, orElse: () => _threads.first);
    final list = _messages.where((m) => m.chatId == threadId).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              IconButton(icon: Icon(Icons.arrow_back_ios_new_rounded, color: txt, size: 18), onPressed: () => setState(() => _activeThreadId = null)),
              DaskayMascotAvatar(presetIndex: thread.avatarPreset, tintIndex: thread.avatarTint, frameStyle: thread.frameStyle, radius: 18, accent: accent),
              const SizedBox(width: 8),
              Expanded(child: Text(thread.title, style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 15))),
              if (thread.botType == 'alter')
                IconButton(
                  icon: Icon(_aiAutoSpeak ? Icons.volume_up_rounded : Icons.volume_off_rounded, color: accent, size: 20),
                  onPressed: () => setState(() => _aiAutoSpeak = !_aiAutoSpeak),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            itemCount: list.length,
            itemBuilder: (ctx, i) => _buildMessageBubble(list[i], txt, accent, isLight),
          ),
        ),
        _buildInputPad(txt, accent, isLight, showVoicePair: false),
        const SizedBox(height: 84),
      ],
    );
  }

  Widget _buildMessageBubble(ChatMessage m, Color txt, Color accent, bool isLight) {
    final locked = m.unlockAt != null && m.unlockAt! > DateTime.now().millisecondsSinceEpoch;
    return GestureDetector(
      onDoubleTap: () => setState(() => m.reaction = m.reaction == '✦' ? '♡' : '✦'),
      child: DaskayGlassBox(
        accent: accent,
        isLight: isLight,
        surfaceMaterial: _surfaceMaterial,
        radius: _cardRadius,
        borderWidth: _borderWidth,
        glassOpacity: _glassOpacity,
        margin: const EdgeInsets.only(bottom: 8),
        child: locked
            ? Row(
                children: [
                  Icon(Icons.lock_clock_rounded, color: accent, size: 18),
                  const SizedBox(width: 8),
                  Text(_isRu ? 'Капсула времени • раскроется позже ☾' : 'Time Capsule • opens later ☾', style: TextStyle(color: txt.withValues(alpha: 0.7), fontSize: 12)),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (m.extra != null && File(m.extra!).existsSync())
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.file(File(m.extra!), height: 110, fit: BoxFit.contain)),
                    ),
                  if (m.orig.isNotEmpty) Text(m.orig, style: _styledText(txt, _fontSize)),
                  if (m.trans.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(m.trans, style: _styledText(accent, _fontSize, weight: FontWeight.w600)),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (m.reaction != null) Text('${m.reaction} ', style: TextStyle(color: accent, fontSize: 13)),
                      GestureDetector(
                        onTap: () => _speakText(m.trans.isNotEmpty ? m.trans : m.orig, m.trans.isNotEmpty ? !m.isEn : m.isEn),
                        child: Icon(Icons.volume_up_rounded, color: txt.withValues(alpha: 0.55), size: 16),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () { setState(() => m.pinned = !m.pinned); _saveState(); },
                        child: Icon(m.pinned ? Icons.star_rounded : Icons.star_outline_rounded, color: m.pinned ? accent : txt.withValues(alpha: 0.45), size: 16),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildInputPad(Color txt, Color accent, bool isLight, {required bool showVoicePair}) {
    Widget pad = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: DaskayGlassBox(
        accent: accent,
        isLight: isLight,
        surfaceMaterial: _surfaceMaterial,
        radius: 24,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  icon: Icon(Icons.gesture_rounded, color: accent, size: 21),
                  onPressed: () => openHandwriteCanvasSheet(
                    context: context,
                    accent: accent,
                    isRu: _isRu,
                    onSendResult: (rec, path) => _sendMessage(rec, msgType: 'canvas', extraPath: path),
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _inputCtrl,
                    autocorrect: true,
                    enableSuggestions: true,
                    textCapitalization: TextCapitalization.sentences,
                    style: TextStyle(color: txt, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: _isRu ? 'Сообщение или перевод...' : 'Message or translate...',
                      hintStyle: TextStyle(color: txt.withValues(alpha: 0.4), fontSize: 13),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    onSubmitted: (v) { _inputCtrl.clear(); _sendMessage(v); },
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    final v = _inputCtrl.text;
                    _inputCtrl.clear();
                    _sendMessage(v);
                  },
                  onLongPress: () {
                    final v = _inputCtrl.text;
                    _inputCtrl.clear();
                    _sendMessage(v, unlockAtMs: DateTime.now().add(const Duration(minutes: 10)).millisecondsSinceEpoch);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
                    child: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 18),
                  ),
                ),
              ],
            ),
            if (showVoicePair) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: txt, side: BorderSide(color: accent.withValues(alpha: 0.4))),
                      icon: Icon(_isListening && !_listenEn ? Icons.stop_rounded : Icons.mic_rounded, color: accent, size: 17),
                      label: const Text('Говорить RU', style: TextStyle(fontSize: 12)),
                      onPressed: () => _startVoiceInput(false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: txt, side: BorderSide(color: accent.withValues(alpha: 0.4))),
                      icon: Icon(_isListening && _listenEn ? Icons.stop_rounded : Icons.mic_rounded, color: accent, size: 17),
                      label: const Text('Speak EN', style: TextStyle(fontSize: 12)),
                      onPressed: () => _startVoiceInput(true),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );

    if (_layoutEditMode) {
      return Transform.translate(
        offset: _inputPadOffset,
        child: Transform.scale(
          scale: _inputPadScale,
          child: GestureDetector(
            onPanUpdate: (d) => setState(() => _inputPadOffset += d.delta),
            child: pad,
          ),
        ),
      );
    }
    return pad;
  }

  Widget _buildSimpleZenView(Color txt, Color accent, bool isLight) {
    final trMsgs = _messages.where((m) => m.chatId == 'translator').toList();
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: trMsgs.length,
            itemBuilder: (ctx, i) => _buildMessageBubble(trMsgs[i], txt, accent, isLight),
          ),
        ),
        _buildInputPad(txt, accent, isLight, showVoicePair: true),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildBottomDock(Color txt, Color accent, bool isLight) {
    final items = [
      (Icons.call_rounded, _isRu ? 'Пати' : 'Calls', 2),
      (Icons.book_rounded, _isRu ? 'Словарь' : 'Study', 3),
      (Icons.auto_awesome_rounded, _isRu ? 'Бейджи' : 'Badges', 4),
      (Icons.person_rounded, _isRu ? 'Профиль' : 'Profile', 5),
    ];
    return Positioned(
      left: 16,
      right: 16,
      bottom: 14,
      child: DaskayGlassBox(
        accent: accent,
        isLight: isLight,
        surfaceMaterial: _surfaceMaterial,
        radius: 26,
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: items.map((it) {
            final active = _navIndex == it.$3;
            return GestureDetector(
              onTap: () => setState(() => _navIndex = it.$3),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(it.$1, color: active ? accent : txt.withValues(alpha: 0.55), size: 21),
                  const SizedBox(height: 2),
                  Text(it.$2, style: TextStyle(color: active ? accent : txt.withValues(alpha: 0.55), fontSize: 10, fontWeight: active ? FontWeight.bold : FontWeight.normal)),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
