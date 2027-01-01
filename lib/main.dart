import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dict_tab.dart';
import 'models.dart';
import 'music_tab.dart';
import 'services.dart';
import 'settings_tab.dart';
import 'stickers_rewards.dart';
import 'widgets_extra.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.example.daskay_global.channel.audio',
      androidNotificationChannelName: 'Daskay Music Playback',
      androidNotificationOngoing: true,
    );
  } catch (_) {}
  await DaskayStickersManager.ensureLoaded();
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
  final DaskaySettingsState _cfg = DaskaySettingsState();
  final DaskayMusicHubController _musicCtrl = DaskayMusicHubController();
  final FlutterTts _tts = FlutterTts();
  static const MethodChannel _native = MethodChannel('daskay.global/native');

  bool _isAuthenticated = false;
  bool _isPinLocked = false;
  bool _showIntro = true;
  bool _simpleMode = false;
  int _tabIndex = 0;
  int _chatSubMode = 0; // 0 = Переводчик, 1 = Чаты
  String? _openedChatId;
  String? _speakingMsgId;

  DaskayThemePreset _savedDarkTheme = daskayBuiltInThemes.first;
  DaskayThemePreset _savedLightTheme = daskayBuiltInThemes[8];

  late final AnimationController _modeAnimCtrl;
  Offset _gyroOffset = Offset.zero;
  StreamSubscription? _accelSub;

  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _chatScrollCtrl = ScrollController();
  String _messageTone = 'casual';
  String _liveEchoPreview = '';
  bool _showPlusMenu = false;

  final List<DaskayChatThread> _threads = [
    DaskayChatThread(id: 'daskay_ai', title: 'Daskay AI', tag: '@daskay_ai', subtitle: 'Умный помощник и контекстный переводчик ✦', isPinned: true, isSecretE2EE: true, streakDays: 12),
    DaskayChatThread(id: 'channel_global', title: 'Daskay — сообщество', tag: '@DaskayGlobal', subtitle: 'Официальный канал обновлений', kind: 'channel', isPinned: true, subscribersCount: 128),
    DaskayChatThread(id: 'aria', title: 'Aria Sky', tag: '@aria_sky', subtitle: 'Hey! Have you tried the new Winter Frost theme?', isSecretE2EE: true, streakDays: 5),
  ];

  final List<ChatMessage> _messages = [
    ChatMessage(id: 'm1', chatId: 'daskay_ai', orig: 'Привет! Я обновлённый Daskay AI. Напиши фразу или нажми на камеру для перевода по фото!', trans: 'Hi! I am upgraded Daskay AI. Type a phrase or tap the camera for photo translation!', isEn: false, senderTag: '@daskay_ai', senderName: 'Daskay AI'),
    ChatMessage(id: 'm2', chatId: 'aria', orig: 'Hey! Have you tried the new Winter Frost theme?', trans: 'Привет! Ты уже попробовал новую тему «Зимний иней»?', isEn: true, senderTag: '@aria_sky', senderName: 'Aria Sky'),
  ];

  final Set<String> _favoritePackIds = {'pack_night'};
  int _callsCount = 1;

  @override
  void initState() {
    super.initState();
    _modeAnimCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _speakingMsgId = null);
    });
    _loadPrefs();
    _initSensorsAndHeadset();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _isAuthenticated = prefs.getBool('daskay_auth') ?? false;
      _cfg.userName = prefs.getString('daskay_name') ?? _cfg.userName;
      _cfg.userTag = prefs.getString('daskay_tag') ?? _cfg.userTag;
      _cfg.bio = prefs.getString('daskay_bio') ?? _cfg.bio;
      _cfg.introStyle = prefs.getInt('daskay_intro_style') ?? 0;
      _cfg.introSpeed = prefs.getDouble('daskay_intro_speed') ?? 1.0;
      _cfg.introEnabled = prefs.getBool('daskay_intro_on') ?? true;
      _cfg.isRuInterface = prefs.getBool('daskay_is_ru') ?? true;
      _cfg.pinCodeHash = prefs.getString('daskay_pin_hash') ?? '';
      _isPinLocked = _cfg.pinCodeHash.isNotEmpty;
      _showIntro = _cfg.introEnabled;
    });
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('daskay_auth', _isAuthenticated);
    await prefs.setString('daskay_name', _cfg.userName);
    await prefs.setString('daskay_tag', _cfg.userTag);
    await prefs.setString('daskay_bio', _cfg.bio);
    await prefs.setInt('daskay_intro_style', _cfg.introStyle);
    await prefs.setDouble('daskay_intro_speed', _cfg.introSpeed);
    await prefs.setBool('daskay_intro_on', _cfg.introEnabled);
    await prefs.setBool('daskay_is_ru', _cfg.isRuInterface);
    await prefs.setString('daskay_pin_hash', _cfg.pinCodeHash);
  }
  void _initSensorsAndHeadset() {
    _accelSub = accelerometerEventStream().listen((e) {
      if (!mounted || _simpleMode) return;
      final nx = (e.x / 9.8).clamp(-1.0, 1.0);
      final ny = ((e.y - 4.5) / 9.8).clamp(-1.0, 1.0);
      if ((nx - _gyroOffset.dx).abs() > 0.03 || (ny - _gyroOffset.dy).abs() > 0.03) {
        setState(() => _gyroOffset = Offset(nx, ny));
      }
    });
    Future.delayed(const Duration(seconds: 2), () async {
      try {
        final hs = await _native.invokeMethod<String>('getConnectedHeadset') ?? '';
        if (hs.isNotEmpty && mounted) {
          _musicCtrl.connectedHeadset = hs;
          _musicCtrl.notifyListeners();
        }
        final shared = await _native.invokeMethod<String>('consumeSharedText');
        if (shared != null && shared.isNotEmpty && mounted) {
          _msgCtrl.text = shared;
          _onTypingChanged(shared);
        }
      } catch (_) {}
    });
  }

  void _toggleSimpleFullMode() {
    HapticFeedback.heavyImpact();
    setState(() {
      _simpleMode = !_simpleMode;
      if (_simpleMode && _tabIndex > 2) _tabIndex = 0;
    });
    _modeAnimCtrl.forward(from: 0.0);
  }

  void _applyThemePreset(DaskayThemePreset preset) {
    setState(() {
      _cfg.themeIndex = daskayBuiltInThemes.indexOf(preset).clamp(0, daskayBuiltInThemes.length - 1);
      _cfg.isLight = preset.isLight;
      _cfg.bgColor = preset.bg;
      _cfg.accentColor = preset.accent;
      _cfg.wallpaperStyle = preset.wallpaperStyle;
      _cfg.radius = preset.radius;
      _cfg.blurSigma = preset.blurSigma;
      _cfg.glassOpacity = preset.glassOpacity;
      _cfg.borderWidth = preset.borderWidth;
      _cfg.rimStrength = preset.rimStrength;
      _cfg.glowStrength = preset.glowStrength;
      if (preset.isLight) {
        _savedLightTheme = preset;
      } else {
        _savedDarkTheme = preset;
      }
    });
  }

  void _toggleDayNight() {
    final target = _cfg.isLight ? _savedDarkTheme : _savedLightTheme;
    _applyThemePreset(target);
  }

  Future<void> _speakText(String text, {String? msgId}) async {
    if (text.trim().isEmpty) return;
    if (_speakingMsgId == msgId && msgId != null) {
      await _tts.stop();
      setState(() => _speakingMsgId = null);
      return;
    }
    setState(() => _speakingMsgId = msgId);
    final isEn = DaskayServices.isEnglishText(text);
    await _tts.setLanguage(isEn ? 'en-US' : 'ru-RU');
    await _tts.setSpeechRate(_cfg.ttsRate);
    await _tts.setPitch(_cfg.ttsPitch);
    await _tts.speak(text);
  }

  Future<void> _translateFromPhoto(ImageSource source) async {
    final picked = await ImagePicker().pickImage(source: source, maxWidth: 1600);
    if (picked == null) return;
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_cfg.isRuInterface ? 'Распознаю текст с фото...' : 'Scanning text from photo...')),
      );
    }
    final res = await DaskayServices.translateImageFile(picked.path, tone: _messageTone);
    if (!mounted) return;
    if (res.original.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_cfg.isRuInterface ? 'Текст на изображении не найден' : 'No text found on image')),
      );
      return;
    }
    final activeChat = _chatSubMode == 0 ? 'translator' : (_openedChatId ?? 'daskay_ai');
    setState(() {
      _messages.add(ChatMessage(
        id: 'ocr_${DateTime.now().millisecondsSinceEpoch}',
        chatId: activeChat,
        orig: '📷 ${res.original}',
        trans: res.translated,
        isEn: DaskayServices.isEnglishText(res.original),
        senderTag: _cfg.userTag,
        senderName: _cfg.userName,
      ));
    });
    _scrollToBottom();
  }

  void _onTypingChanged(String val) {
    final clean = val.trim();
    if (clean.isEmpty) {
      if (_liveEchoPreview.isNotEmpty) setState(() => _liveEchoPreview = '');
      return;
    }
    final isEn = DaskayServices.isEnglishText(clean);
    DaskayServices.translateGoogle(clean, isEn ? 'en' : 'ru', isEn ? 'ru' : 'en', tone: _messageTone).then((res) {
      if (mounted && _msgCtrl.text.trim() == clean) {
        setState(() => _liveEchoPreview = res);
      }
    });
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 60), () {
      if (_chatScrollCtrl.hasClients) {
        _chatScrollCtrl.animateTo(
          _chatScrollCtrl.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _sendMessage({String? customText, String type = 'text', String? extra}) async {
    final text = (customText ?? _msgCtrl.text).trim();
    if (text.isEmpty && type == 'text') return;

    final activeChat = _chatSubMode == 0 ? 'translator' : (_openedChatId ?? 'daskay_ai');
    final isEn = DaskayServices.isEnglishText(text);
    final cached = _liveEchoPreview.isNotEmpty
        ? _liveEchoPreview
        : (DaskayServices.getCachedTranslation(text, tone: _messageTone) ?? 'Перевод...');
    final msgId = 'msg_${DateTime.now().millisecondsSinceEpoch}';

    final msg = ChatMessage(
      id: msgId,
      chatId: activeChat,
      orig: text.isEmpty ? (type == 'sticker' ? 'Стикер' : 'Медиа') : text,
      trans: type == 'text' ? cached : '',
      isEn: isEn,
      type: type,
      extra: extra,
      senderTag: _cfg.userTag,
      senderName: _cfg.userName,
    );

    setState(() {
      _messages.add(msg);
      if (type == 'text') {
        _msgCtrl.clear();
        _liveEchoPreview = '';
      }
      _showPlusMenu = false;
    });
    _scrollToBottom();

    if (type == 'text') {
      final realTrans = await DaskayServices.translateGoogle(text, isEn ? 'en' : 'ru', isEn ? 'ru' : 'en', tone: _messageTone);
      if (mounted) {
        setState(() {
          final idx = _messages.indexWhere((m) => m.id == msgId);
          if (idx >= 0) {
            _messages[idx] = ChatMessage(
              id: msg.id,
              chatId: msg.chatId,
              orig: msg.orig,
              trans: realTrans,
              isEn: msg.isEn,
              senderTag: msg.senderTag,
              senderName: msg.senderName,
            );
          }
        });
      }
    }

    if (activeChat == 'daskay_ai' && type == 'text') {
      final aiReply = await DaskayServices.askDaskayAI(text);
      final aiIsEn = DaskayServices.isEnglishText(aiReply);
      final aiTrans = await DaskayServices.translateGoogle(aiReply, aiIsEn ? 'en' : 'ru', aiIsEn ? 'ru' : 'en');
      if (mounted) {
        setState(() {
          _messages.add(ChatMessage(
            id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
            chatId: 'daskay_ai',
            orig: aiReply,
            trans: aiTrans,
            isEn: aiIsEn,
            senderTag: '@daskay_ai',
            senderName: 'Daskay AI',
          ));
        });
        _scrollToBottom();
      }
    }
  }

  void _openProfileModal() {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => DaskayProfileSheet(
          cfg: _cfg,
          currentTrackTitle: _musicCtrl.currentTrack?.title,
          onChanged: () => setState(() {}),
          onOpenMusic: () => setState(() => _tabIndex = 1),
          onOpenSettings: () => setState(() => _tabIndex = _simpleMode ? 2 : 4),
          onPublishStory: (path, isVid, filter, cap) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('История опубликована на 24 часа ✦')));
          },
        ),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
            child: child,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _accelSub?.cancel();
    _modeAnimCtrl.dispose();
    _msgCtrl.dispose();
    _chatScrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAuthenticated) {
      return DaskayAuthGateway(
        accent: _cfg.accentColor,
        onComplete: (name, tag, contact, pass) {
          setState(() {
            _cfg.userName = name;
            _cfg.userTag = tag;
            if (contact.startsWith('+')) _cfg.phone = contact;
            _isAuthenticated = true;
            _showIntro = _cfg.introEnabled;
          });
          _savePrefs();
        },
      );
    }

    if (_isPinLocked) {
      return _buildPinLockScreen();
    }

    final textCol = _cfg.isLight ? const Color(0xFF0F172A) : Colors.white;
    final isRu = _cfg.isRuInterface;
    final effectiveScale = _simpleMode ? max(1.22, _cfg.fontScale) : _cfg.fontScale;

    final navItems = _simpleMode
        ? [
            (Icons.chat_bubble_rounded, DaskayStrings.t('tab_chats', isRu)),
            (Icons.translate_rounded, DaskayStrings.t('translator', isRu)),
            (Icons.settings_rounded, DaskayStrings.t('tab_studio', isRu)),
          ]
        : [
            (Icons.chat_bubble_rounded, DaskayStrings.t('tab_chats', isRu)),
            (Icons.music_note_rounded, DaskayStrings.t('tab_music', isRu)),
            (Icons.auto_stories_rounded, DaskayStrings.t('tab_book', isRu)),
            (Icons.auto_awesome_rounded, DaskayStrings.t('tab_rewards', isRu)),
            (Icons.tune_rounded, DaskayStrings.t('tab_studio', isRu)),
          ];

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(effectiveScale)),
      child: Scaffold(
        backgroundColor: _cfg.bgColor,
        resizeToAvoidBottomInset: true,
        body: Stack(
          children: [
            DaskayLivingWallpaper(
              styleIndex: _cfg.wallpaperStyle,
              bgColor: _cfg.bgColor,
              accent: _cfg.accentColor,
              isLight: _cfg.isLight,
              customImagePath: _cfg.customBgPath,
              bgDimming: _cfg.bgDimming,
              paused: _simpleMode,
            ),
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.97, end: 1.0).animate(anim),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey('tab_${_simpleMode}_$_tabIndex'),
                  child: _buildActiveScreen(textCol),
                ),
              ),
            ),
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              left: 14,
              right: 14,
              child: _buildTopDropIsland(textCol),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: MediaQuery.of(context).padding.bottom + 8,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!_simpleMode && _tabIndex != 1)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: DaskayMusicMiniBar(
                        ctrl: _musicCtrl,
                        accent: _cfg.accentColor,
                        isLight: _cfg.isLight,
                        onExpand: () => _openFullMusicSheet(),
                      ),
                    ),
                  DaskayLiquidDragDock(
                    items: navItems,
                    currentIndex: _tabIndex.clamp(0, navItems.length - 1),
                    accent: _cfg.accentColor,
                    isLight: _cfg.isLight,
                    dockStyle: _cfg.dockStyle,
                    labelMode: _simpleMode ? 1 : _cfg.dockLabelMode,
                    animMs: _cfg.dockAnimMs,
                    onSelect: (idx) {
                      setState(() {
                        _tabIndex = idx;
                        if (_simpleMode) _chatSubMode = idx == 1 ? 0 : 1;
                      });
                    },
                  ),
                ],
              ),
            ),
            AnimatedBuilder(
              animation: _modeAnimCtrl,
              builder: (_, __) => DaskayModeTransitionOverlay(
                progress: _modeAnimCtrl.value,
                toFullMode: !_simpleMode,
                accent: _cfg.accentColor,
              ),
            ),
            if (_showIntro)
              Positioned.fill(
                child: DaskayCinemaIntro(
                  styleIndex: _cfg.introStyle,
                  speedMultiplier: _cfg.introSpeed,
                  accent: _cfg.accentColor,
                  onFinished: () {
                    if (mounted) setState(() => _showIntro = false);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPinLockScreen() {
    final pinCtrl = TextEditingController();
    return Scaffold(
      backgroundColor: _cfg.bgColor,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: DaskayGlassBox(
            accent: _cfg.accentColor,
            radius: 26,
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_rounded, color: _cfg.accentColor, size: 42),
                const SizedBox(height: 10),
                const Text('Daskay Защищён', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextField(
                  controller: pinCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  obscureText: true,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 22, letterSpacing: 10),
                  decoration: const InputDecoration(hintText: '••••', counterText: ''),
                  onChanged: (v) {
                    if (v.length == 4 && DaskayServices.hashPinCode(v) == _cfg.pinCodeHash) {
                      setState(() => _isPinLocked = false);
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

  Widget _buildTopDropIsland(Color textCol) {
    final isRu = _cfg.isRuInterface;
    return DaskayGlassBox(
      accent: _cfg.accentColor,
      isLight: _cfg.isLight,
      radius: 26,
      gyroOffset: _gyroOffset,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Row(
        children: [
          GestureDetector(
            onTap: _openProfileModal,
            child: CircleAvatar(
              radius: 15,
              backgroundColor: _cfg.accentColor.withValues(alpha: 0.25),
              child: Icon(Icons.auto_awesome_rounded, color: _cfg.accentColor, size: 17),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: _openProfileModal,
              child: Text(
                'Daskay Global',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: textCol, fontSize: 14.5, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _cfg.isRuInterface = !_cfg.isRuInterface);
              _savePrefs();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: _cfg.accentColor.withValues(alpha: 0.20),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _cfg.accentColor.withValues(alpha: 0.5)),
              ),
              child: Text(
                isRu ? 'RU' : 'EN',
                style: TextStyle(color: textCol, fontSize: 11, fontWeight: FontWeight.w900),
              ),
            ),
          ),
          const SizedBox(width: 5),
          GestureDetector(
            onTap: _toggleSimpleFullMode,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _simpleMode ? _cfg.accentColor.withValues(alpha: 0.28) : textCol.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _simpleMode ? (isRu ? 'Простой' : 'Lite') : (isRu ? 'Полный' : 'Pro'),
                style: TextStyle(color: textCol, fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(width: 5),
          GestureDetector(
            onTap: _toggleDayNight,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(shape: BoxShape.circle, color: textCol.withValues(alpha: 0.08)),
              child: Icon(_cfg.isLight ? Icons.dark_mode_rounded : Icons.light_mode_rounded, color: textCol, size: 15),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveScreen(Color textCol) {
    if (_simpleMode) {
      if (_tabIndex == 2) return _buildSettingsTab();
      return _buildChatAndTranslatorScreen(textCol);
    }
    switch (_tabIndex) {
      case 1:
        return DaskayMusicHubTab(
          ctrl: _musicCtrl,
          accent: _cfg.accentColor,
          isLight: _cfg.isLight,
          userName: _cfg.userName,
          onShareTrackToChat: (track) {
            setState(() {
              _tabIndex = 0;
              _chatSubMode = 1;
            });
            _sendMessage(customText: '♫ ${track.title} — ${track.artist}', type: 'track', extra: track.streamUrl);
          },
        );
      case 2:
        return DaskayDictionaryBookTab(
          pinnedWords: _messages.where((m) => m.pinned).toList(),
          accent: _cfg.accentColor,
          isLight: _cfg.isLight,
          streakDays: 5,
          onSpeak: (t) => _speakText(t),
          onRemoveWord: (m) => setState(() => m.pinned = false),
          onAddManualWord: (o, t, isEn) {
            setState(() {
              _messages.add(ChatMessage(id: 'w_${DateTime.now().millisecondsSinceEpoch}', orig: o, trans: t, isEn: isEn, pinned: true));
            });
          },
          onLessonCompleted: () => setState(() {}),
        );
      case 3:
        return DaskayRewardsTimelineTab(
          accent: _cfg.accentColor,
          isLight: _cfg.isLight,
          msgCount: _messages.length,
          savedWordsCount: _messages.where((m) => m.pinned).length,
          callsCount: _callsCount,
          tracksPlayedCount: _musicCtrl.recentlyPlayed.length,
          activeBadge: _cfg.activeBadge,
          favoritePackIds: _favoritePackIds,
          onSelectBadge: (b) => setState(() => _cfg.activeBadge = b),
          onToggleFavoritePack: (id) {
            setState(() {
              if (_favoritePackIds.contains(id)) {
                _favoritePackIds.remove(id);
              } else {
                _favoritePackIds.add(id);
              }
            });
          },
        );
      case 4:
        return _buildSettingsTab();
      default:
        return _buildChatAndTranslatorScreen(textCol);
    }
  }

  Widget _buildSettingsTab() {
    return DaskaySettingsTab(
      cfg: _cfg,
      onChanged: () {
        _savePrefs();
        setState(() {});
      },
      onApplyTheme: _applyThemePreset,
      onPreviewIntro: () => setState(() => _showIntro = true),
      onOpenProfile: _openProfileModal,
      onStartTour: () {},
    );
  }

  void _openFullMusicSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DaskayFullMusicPlayerSheet(
        ctrl: _musicCtrl,
        accent: _cfg.accentColor,
        isLight: _cfg.isLight,
        onShareTrackToChat: (track) {
          setState(() {
            _tabIndex = 0;
            _chatSubMode = 1;
          });
          _sendMessage(customText: '♫ ${track.title} — ${track.artist}', type: 'track', extra: track.streamUrl);
        },
      ),
    );
  }

  Widget _buildModeToggleRow(Color textCol) {
    final isRu = _cfg.isRuInterface;
    return Row(
      children: [
        Expanded(
          child: _subModePill(DaskayStrings.t('translator', isRu), 0, textCol),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _subModePill(DaskayStrings.t('chats', isRu), 1, textCol),
        ),
      ],
    );
  }

  Widget _subModePill(String label, int idx, Color textCol) {
    final sel = _chatSubMode == idx;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _chatSubMode = idx);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: sel ? _cfg.accentColor.withValues(alpha: 0.24) : textCol.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: sel ? _cfg.accentColor : Colors.transparent),
        ),
        child: Center(
          child: Text(label, style: TextStyle(color: textCol, fontSize: 13, fontWeight: FontWeight.w800)),
        ),
      ),
    );
  }

  Widget _buildChatAndTranslatorScreen(Color textCol) {
    final isRu = _cfg.isRuInterface;
    if (_chatSubMode == 1 && _openedChatId == null) {
      return ListView(
        padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 74, 16, 150),
        children: [
          if (!_simpleMode) _buildModeToggleRow(textCol),
          const SizedBox(height: 10),
          DaskayGlassButton(
            onTap: () async {
              final uri = Uri.parse(DaskayServices.officialChannelUrl);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
              Share.share('Присоединяйся ко мне в Daskay Global! Наш канал: ${DaskayServices.officialChannelUrl}');
            },
            accent: _cfg.accentColor,
            isLight: _cfg.isLight,
            child: Center(
              child: Text(DaskayStrings.t('invite_friend', isRu), style: TextStyle(color: textCol, fontSize: 12.5, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 12),
          for (final th in _threads)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: textCol.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: th.isPinned ? _cfg.accentColor.withValues(alpha: 0.45) : Colors.transparent),
              ),
              child: ListTile(
                onTap: () => setState(() => _openedChatId = th.id),
                leading: CircleAvatar(
                  backgroundColor: _cfg.accentColor.withValues(alpha: 0.25),
                  child: Icon(th.isChannel ? Icons.campaign_rounded : Icons.person_rounded, color: _cfg.accentColor),
                ),
                title: Row(
                  children: [
                    Flexible(child: Text(th.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: textCol, fontWeight: FontWeight.w800))),
                    if (th.isSecretE2EE && _cfg.e2eeDefault) ...[
                      const SizedBox(width: 5),
                      Icon(Icons.lock_rounded, size: 13, color: _cfg.accentColor),
                    ],
                  ],
                ),
                subtitle: Text(th.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: textCol.withValues(alpha: 0.65), fontSize: 12)),
                trailing: th.streakDays > 0 ? Text('🔥 ${th.streakDays}', style: TextStyle(color: _cfg.accentColor, fontWeight: FontWeight.w700)) : null,
              ),
            ),
        ],
      );
    }

    final activeId = _chatSubMode == 0 ? 'translator' : (_openedChatId ?? 'daskay_ai');
    final chatMsgs = _messages.where((m) => m.chatId == activeId).toList();
    final activeThread = _threads.where((t) => t.id == activeId).firstOrNull;

    return Column(
      children: [
        SizedBox(height: MediaQuery.of(context).padding.top + 66),
        if (!_simpleMode && _chatSubMode == 0)
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: _buildModeToggleRow(textCol)),
        if (_chatSubMode == 1 && activeThread != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Row(
              children: [
                IconButton(icon: Icon(Icons.arrow_back_ios_new_rounded, color: textCol, size: 19), onPressed: () => setState(() => _openedChatId = null)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(activeThread.title, style: TextStyle(color: textCol, fontSize: 15.5, fontWeight: FontWeight.w800)),
                      if (activeThread.isSecretE2EE && _cfg.e2eeDefault)
                        Text('🔒 E2EE: ${DaskayServices.generateE2eeKeyFingerprint(activeId, _cfg.userTag)}', style: TextStyle(color: _cfg.accentColor, fontSize: 10.5)),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.call_rounded, color: _cfg.accentColor),
                  onPressed: () {
                    setState(() => _callsCount++);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Звонок ${activeThread.title} (Живой перевод активен)...')));
                  },
                ),
              ],
            ),
          ),
        Expanded(
          child: ListView.builder(
            controller: _chatScrollCtrl,
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
            itemCount: chatMsgs.length,
            itemBuilder: (ctx, i) => _buildBubble(chatMsgs[i], textCol),
          ),
        ),
        if (_liveEchoPreview.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Row(
              children: [
                Expanded(child: Text('✦ $_liveEchoPreview', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: _cfg.accentColor, fontSize: 12))),
                GestureDetector(
                  onTap: () {
                    const tones = ['casual', 'formal', 'literal', 'chat'];
                    setState(() => _messageTone = tones[(tones.indexOf(_messageTone) + 1) % tones.length]);
                    _onTypingChanged(_msgCtrl.text);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: _cfg.accentColor.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      DaskayStrings.t('tone_$_messageTone', isRu),
                      style: TextStyle(color: textCol, fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (_showPlusMenu) _buildPlusMiniMenu(textCol),
        Padding(
          padding: EdgeInsets.fromLTRB(12, 4, 12, MediaQuery.of(context).viewInsets.bottom > 0 ? 10 : 148),
          child: DaskayGlassBox(
            accent: _cfg.accentColor,
            isLight: _cfg.isLight,
            radius: 26,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(_showPlusMenu ? Icons.close_rounded : Icons.add_circle_outline_rounded, color: _cfg.accentColor),
                  onPressed: () => setState(() => _showPlusMenu = !_showPlusMenu),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: DaskayStrings.t('photo_translate', isRu),
                  icon: Icon(Icons.photo_camera_rounded, color: _cfg.accentColor, size: 20),
                  onPressed: () => _translateFromPhoto(ImageSource.gallery),
                ),
                Expanded(
                  child: TextField(
                    controller: _msgCtrl,
                    style: TextStyle(color: textCol),
                    onTap: _scrollToBottom,
                    onChanged: _onTypingChanged,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: InputDecoration(
                      hintText: _chatSubMode == 0 ? DaskayStrings.t('phrase_hint', isRu) : DaskayStrings.t('msg_hint', isRu),
                      hintStyle: TextStyle(color: textCol.withValues(alpha: 0.45)),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.send_rounded, color: _cfg.accentColor),
                  onPressed: () => _sendMessage(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBubble(ChatMessage m, Color textCol) {
    final isMine = m.senderTag == _cfg.userTag;
    final isSpeakingOrig = _speakingMsgId == '${m.id}_orig';
    final isSpeakingTrans = _speakingMsgId == '${m.id}_trans';

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: () => setState(() => m.pinned = !m.pinned),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.80),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isMine ? _cfg.accentColor.withValues(alpha: 0.22) : textCol.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(_cfg.bubbleRadius),
            border: Border.all(
              color: _cfg.bubblePreset == 1
                  ? _cfg.accentColor
                  : (m.pinned ? _cfg.accentColor : textCol.withValues(alpha: 0.14)),
              width: _cfg.bubblePreset == 1 ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(m.orig, style: TextStyle(color: textCol, fontSize: 14.5, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => _speakText(m.orig, msgId: '${m.id}_orig'),
                    child: Icon(
                      isSpeakingOrig ? Icons.graphic_eq_rounded : Icons.volume_up_rounded,
                      size: 17,
                      color: isSpeakingOrig ? _cfg.accentColor : textCol.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
              if (m.trans.isNotEmpty) ...[
                const SizedBox(height: 5),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(m.trans, style: TextStyle(color: _cfg.accentColor, fontSize: 13.5, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => _speakText(m.trans, msgId: '${m.id}_trans'),
                      child: Icon(
                        isSpeakingTrans ? Icons.graphic_eq_rounded : Icons.record_voice_over_rounded,
                        size: 16,
                        color: _cfg.accentColor,
                      ),
                    ),
                  ],
                ),
              ],
              if (m.pinned)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('✦ В Книге Словаря', style: TextStyle(color: _cfg.accentColor, fontSize: 10, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlusMiniMenu(Color textCol) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: Row(
        children: [
          ActionChip(
            avatar: Icon(Icons.public_rounded, size: 16, color: _cfg.accentColor),
            label: const Text('Браузер Daskay', style: TextStyle(fontSize: 12)),
            onPressed: () {
              setState(() => _showPlusMenu = false);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DaskayQuantumBrowser(
                    initialUrl: 'https://ya.ru',
                    accent: _cfg.accentColor,
                    isLight: _cfg.isLight,
                    onShareUrl: (u) => _sendMessage(customText: u),
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          ActionChip(
            avatar: Icon(Icons.camera_alt_rounded, size: 16, color: _cfg.accentColor),
            label: const Text('Камера OCR', style: TextStyle(fontSize: 12)),
            onPressed: () {
              setState(() => _showPlusMenu = false);
              _translateFromPhoto(ImageSource.camera);
            },
          ),
        ],
      ),
    );
  }
}
