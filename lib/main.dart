import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  bool _showIntro = true;
  bool _simpleMode = false; // false = Полный, true = Простой (для старшего поколения)
  int _tabIndex = 0;
  int _chatSubMode = 0; // 0 = Переводчик, 1 = Чаты
  String? _openedChatId;

  // Раздельная память Ночной и Дневной темы
  DaskayThemePreset _savedDarkTheme = daskayBuiltInThemes.first;
  DaskayThemePreset _savedLightTheme = daskayBuiltInThemes.last;

  // Анимации перехода режима (Lite/Full) и замедленной волны смены темы (900 мс)
  late final AnimationController _modeAnimCtrl;
  late final AnimationController _themeWaveCtrl;
  Color _prevBgColor = const Color(0xFF07060D);

  Offset _gyroOffset = Offset.zero;
  StreamSubscription? _accelSub;

  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _chatScrollCtrl = ScrollController();
  String _messageTone = 'normal';
  String _liveEchoPreview = '';
  bool _showPlusMenu = false;

  final List<DaskayChatThread> _threads = [
    DaskayChatThread(id: 'daskay_ai', title: 'Daskay AI', tag: '@daskay_ai', subtitle: 'Мгновенный умный помощник ✦', isPinned: true, streakDays: 12),
    DaskayChatThread(id: 'channel_global', title: 'Daskay — сообщество', tag: '@DaskayGlobal', subtitle: 'Официальный канал обновлений', kind: 'channel', isPinned: true, subscribersCount: 128),
    DaskayChatThread(id: 'aria', title: 'Aria Sky', tag: '@aria_sky', subtitle: 'Hey! Have you tried the new Winter Frost theme?', streakDays: 5),
  ];

  final List<ChatMessage> _messages = [
    ChatMessage(id: 'm1', chatId: 'daskay_ai', orig: 'Привет! Я прокачанный Daskay AI. Спроси меня о чём угодно или попроси перевести фразу!', trans: 'Hi! I am upgraded Daskay AI. Ask me anything or translate any phrase!', isEn: false, senderTag: '@daskay_ai', senderName: 'Daskay AI'),
    ChatMessage(id: 'm2', chatId: 'aria', orig: 'Hey! Have you tried the new Winter Frost theme?', trans: 'Привет! Ты уже попробовал новую тему «Зимний иней»?', isEn: true, senderTag: '@aria_sky', senderName: 'Aria Sky'),
  ];

  final List<String> _savedStickers = [
    'assets/stickers/sheet1_character01.png',
    'assets/stickers/sheet1_character02.png',
  ];
  final Set<String> _favoritePackIds = {'pack_night'};
  int _callsCount = 1;
  @override
  void initState() {
    super.initState();
    _modeAnimCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 850));
    _themeWaveCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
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
    _prevBgColor = _cfg.bgColor;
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
    _themeWaveCtrl.forward(from: 0.0);
  }

  void _toggleDayNight() {
    final target = _cfg.isLight ? _savedDarkTheme : _savedLightTheme;
    _applyThemePreset(target);
  }

  Future<void> _speakText(String text) async {
    final isEn = DaskayServices.isEnglishText(text);
    await _tts.setLanguage(isEn ? 'en-US' : 'ru-RU');
    await _tts.setSpeechRate(_cfg.ttsRate);
    await _tts.setPitch(_cfg.ttsPitch);
    await _tts.speak(text);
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
    final cached = _liveEchoPreview.isNotEmpty ? _liveEchoPreview : (DaskayServices.getCachedTranslation(text, tone: _messageTone) ?? 'Перевод...');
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

    // 0 мс Optimistic UI — сообщение мгновенно появляется в чате!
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

    // Если открыт чат с Daskay AI — мгновенный умный ответ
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
      MaterialPageRoute(
        builder: (_) => DaskayProfileSheet(
          cfg: _cfg,
          currentTrackTitle: _musicCtrl.currentTrack?.title,
          onChanged: () => setState(() {}),
          onOpenMusic: () => setState(() => _tabIndex = 1),
          onOpenSettings: () => setState(() => _tabIndex = _simpleMode ? 2 : 4),
          onPublishStory: (path, isVid, filter, cap) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('История опубликована на 24 часа ✦')));
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _accelSub?.cancel();
    _modeAnimCtrl.dispose();
    _themeWaveCtrl.dispose();
    _msgCtrl.dispose();
    _chatScrollCtrl.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    if (!_isAuthenticated) {
      return DaskayAuthGateway(
        accent: _cfg.accentColor,
        onComplete: (name, tag, email, pass) {
          setState(() {
            _cfg.userName = name;
            _cfg.userTag = tag;
            _isAuthenticated = true;
            _showIntro = _cfg.introEnabled;
          });
          _savePrefs();
        },
      );
    }

    final textCol = _cfg.isLight ? const Color(0xFF0F172A) : Colors.white;
    final effectiveScale = _simpleMode ? max(1.22, _cfg.fontScale) : _cfg.fontScale;

    final navItems = _simpleMode
        ? const [
            (Icons.chat_bubble_rounded, 'Чаты'),
            (Icons.translate_rounded, 'Перевод'),
            (Icons.settings_rounded, 'Настройки'),
          ]
        : const [
            (Icons.chat_bubble_rounded, 'Чаты'),
            (Icons.music_note_rounded, 'Музыка'),
            (Icons.auto_stories_rounded, 'Книга'),
            (Icons.auto_awesome_rounded, 'Награды'),
            (Icons.tune_rounded, 'Студия'),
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
            Positioned.fill(child: _buildActiveScreen(textCol)),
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
              DaskayCinemaIntro(
                styleIndex: _cfg.introStyle,
                speedMultiplier: _cfg.introSpeed,
                accent: _cfg.accentColor,
                onFinished: () {
                  if (mounted) setState(() => _showIntro = false);
                },
              ),
          ],
        ),
      ),
    );
  }
  Widget _buildTopDropIsland(Color textCol) {
    return DaskayGlassBox(
      accent: _cfg.accentColor,
      isLight: _cfg.isLight,
      radius: 26,
      gyroOffset: _gyroOffset,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                style: TextStyle(color: textCol, fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          GestureDetector(
            onTap: _toggleSimpleFullMode,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                color: _simpleMode ? _cfg.accentColor.withValues(alpha: 0.28) : textCol.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _cfg.accentColor.withValues(alpha: 0.5)),
              ),
              child: Text(
                _simpleMode ? 'Простой' : 'Полный',
                style: TextStyle(color: textCol, fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: _toggleDayNight,
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(shape: BoxShape.circle, color: textCol.withValues(alpha: 0.08)),
              child: Icon(_cfg.isLight ? Icons.dark_mode_rounded : Icons.light_mode_rounded, color: textCol, size: 16),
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
          onSpeak: _speakText,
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
  Widget _buildChatAndTranslatorScreen(Color textCol) {
    if (_chatSubMode == 1 && _openedChatId == null) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 108, 16, 150),
        children: [
          if (!_simpleMode) _buildModeToggleRow(textCol),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DaskayGlassButton(
                  onTap: () => Share.share('Присоединяйся ко мне в Daskay Global! Наш официальный канал: ${DaskayServices.officialChannelUrl}'),
                  accent: _cfg.accentColor,
                  isLight: _cfg.isLight,
                  child: Center(child: Text('+ Пригласить друга (@DaskayGlobal)', style: TextStyle(color: textCol, fontSize: 12.5, fontWeight: FontWeight.w700))),
                ),
              ),
            ],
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
                title: Text(th.title, style: TextStyle(color: textCol, fontWeight: FontWeight.w800)),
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
                Expanded(child: Text(activeThread.title, style: TextStyle(color: textCol, fontSize: 16, fontWeight: FontWeight.w800))),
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
                if (!_simpleMode)
                  GestureDetector(
                    onTap: () {
                      const tones = ['normal', 'casual', 'formal', 'warm'];
                      setState(() => _messageTone = tones[(tones.indexOf(_messageTone) + 1) % tones.length]);
                      _onTypingChanged(_msgCtrl.text);
                    },
                    child: Text('Тон: $_messageTone', style: TextStyle(color: textCol.withValues(alpha: 0.7), fontSize: 11, fontWeight: FontWeight.w700)),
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
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(_showPlusMenu ? Icons.close_rounded : Icons.add_circle_outline_rounded, color: _cfg.accentColor),
                  onPressed: () => setState(() => _showPlusMenu = !_showPlusMenu),
                ),
                Expanded(
                  child: TextField(
                    controller: _msgCtrl,
                    style: TextStyle(color: textCol),
                    onTap: _scrollToBottom,
                    onChanged: _onTypingChanged,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: InputDecoration(
                      hintText: _chatSubMode == 0 ? 'Фраза для перевода...' : 'Сообщение...',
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

  Widget _buildModeToggleRow(Color textCol) {
    return Row(
      children: [
        Expanded(child: _segBtn('Переводчик', _chatSubMode == 0, () => setState(() => _chatSubMode = 0), textCol)),
        const SizedBox(width: 8),
        Expanded(child: _segBtn('Чаты (${_threads.length})', _chatSubMode == 1, () => setState(() => _chatSubMode = 1), textCol)),
      ],
    );
  }

  Widget _segBtn(String lbl, bool sel, VoidCallback onTap, Color textCol) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: sel ? _cfg.accentColor.withValues(alpha: 0.25) : textCol.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: sel ? _cfg.accentColor : Colors.transparent),
        ),
        child: Center(child: Text(lbl, style: TextStyle(color: textCol, fontSize: 12.5, fontWeight: FontWeight.w700))),
      ),
    );
  }

  Widget _buildPlusMiniMenu(Color textCol) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
      child: DaskayGlassBox(
        accent: _cfg.accentColor,
        isLight: _cfg.isLight,
        radius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            IconButton(
              icon: Icon(Icons.photo_rounded, color: textCol),
              onPressed: () async {
                final f = await ImagePicker().pickImage(source: ImageSource.gallery);
                if (f != null) _sendMessage(customText: 'Фото', type: 'image', extra: f.path);
              },
            ),
            IconButton(
              icon: Icon(Icons.emoji_emotions_rounded, color: textCol),
              onPressed: () {
                setState(() => _showPlusMenu = false);
                showModalBottomSheet(
                  context: context,
                  backgroundColor: Colors.transparent,
                  builder: (_) => DaskayStickerPickerSheet(
                    accent: _cfg.accentColor,
                    isLight: _cfg.isLight,
                    savedStickers: _savedStickers,
                    unlockedPackIds: const {'pack_base'},
                    onSelectSticker: (path) {
                      Navigator.pop(context);
                      _sendMessage(customText: 'Стикер', type: 'sticker', extra: path);
                    },
                    onAddCustomSticker: (path) => setState(() => _savedStickers.insert(0, path)),
                  ),
                );
              },
            ),
            IconButton(
              icon: Icon(Icons.location_on_rounded, color: textCol),
              onPressed: () {
                setState(() => _showPlusMenu = false);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => Daskay3DMapSheet(
                      accent: _cfg.accentColor,
                      isLight: _cfg.isLight,
                      onSendLocation: (lat, lon, lbl) => _sendMessage(customText: lbl, type: 'location'),
                    ),
                  ),
                );
              },
            ),
            IconButton(
              icon: Icon(Icons.edit_rounded, color: _cfg.accentColor),
              onPressed: () {
                setState(() => _showPlusMenu = false);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DaskayQuantumBrowser(
                      initialUrl: 'google.com',
                      accent: _cfg.accentColor,
                      isLight: _cfg.isLight,
                      onShareUrl: (u) => _sendMessage(customText: u),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBubble(ChatMessage m, Color textCol) {
    final isMe = m.senderTag == _cfg.userTag;
    return GestureDetector(
      onLongPress: () {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: _cfg.isLight ? Colors.white : const Color(0xFF101524),
            title: Text('Действие', style: TextStyle(color: textCol)),
            actions: [
              if (m.type == 'sticker' && m.extra != null)
                TextButton(
                  onPressed: () {
                    setState(() => _savedStickers.insert(0, m.extra!));
                    Navigator.pop(context);
                  },
                  child: Text('Добавить стикер себе', style: TextStyle(color: _cfg.accentColor)),
                ),
              TextButton(
                onPressed: () {
                  setState(() => m.pinned = !m.pinned);
                  Navigator.pop(context);
                },
                child: Text(m.pinned ? 'Убрать из Словаря' : 'В Книгу Словаря', style: TextStyle(color: textCol)),
              ),
              TextButton(
                onPressed: () {
                  setState(() => _messages.removeWhere((e) => e.id == m.id));
                  Navigator.pop(context);
                },
                child: const Text('Удалить у всех', style: TextStyle(color: Colors.redAccent)),
              ),
            ],
          ),
        );
      },
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
          decoration: BoxDecoration(
            color: isMe ? _cfg.accentColor.withValues(alpha: 0.24) : textCol.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(_cfg.radius),
            border: Border.all(color: isMe ? _cfg.accentColor.withValues(alpha: 0.5) : textCol.withValues(alpha: 0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (m.type == 'sticker' && m.extra != null)
                SizedBox(
                  width: 110,
                  height: 110,
                  child: m.extra!.startsWith('assets/') ? Image.asset(m.extra!) : Image.file(File(m.extra!)),
                )
              else if (m.type == 'image' && m.extra != null && File(m.extra!).existsSync())
                ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.file(File(m.extra!), height: 160, fit: BoxFit.cover))
              else ...[
                Text(m.orig, style: TextStyle(color: textCol, fontSize: 14.5, fontWeight: FontWeight.w600)),
                if (m.trans.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(m.trans, style: TextStyle(color: _cfg.accentColor, fontSize: 13)),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
