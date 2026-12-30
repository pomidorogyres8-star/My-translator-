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
import 'package:path_provider/path_provider.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'models.dart';
import 'music_tab.dart';
import 'services.dart';
import 'settings_tab.dart';
import 'social_tabs.dart';
import 'stickers_rewards.dart';
import 'widgets_extra.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DaskayApp());
}

class DaskayApp extends StatelessWidget {
  const DaskayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Daskay Global',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const DaskayHomeScreen(),
    );
  }
}

class DaskayHomeScreen extends StatefulWidget {
  const DaskayHomeScreen({super.key});

  @override
  State<DaskayHomeScreen> createState() => _DaskayHomeScreenState();
}

class _DaskayHomeScreenState extends State<DaskayHomeScreen> with TickerProviderStateMixin {
  final _msgCtrl = TextEditingController();
  final _chatScrollCtrl = ScrollController();
  final _tts = FlutterTts();
  final _stt = SpeechToText();
  final _audio = AudioPlayer();
  final _localAuth = LocalAuthentication();

  bool _isRegistered = false;
  bool _isLocked = false;
  bool _isRu = true;
  bool _liteMode = false;
  int _tabIndex = 0;
  int _prevTabIndex = 0;

  String _myName = 'Explorer';
  String _myTag = '@explorer';
  String _myBio = 'Daskay Global';
  String _myStatus = 'Online';
  String? _myAvatarPath;
  int _avatarPreset = 0;
  int _avatarTint = 0;
  int _frameStyle = 0;
  String _activeBadge = '';

  Color _bgColor = const Color(0xFF07060D);
  Color _enBubbleColor = const Color(0xFF141122);
  Color _ruBubbleColor = const Color(0xFF211838);
  Color _topColor = const Color(0xFFC4B5FD);
  Color _textColor = Colors.white;
  Color _transColor = const Color(0xFFD8B4FE);

  int _wallpaperStyle = 0;
  String? _customWallpaperPath;
  double _wallpaperDim = 0.35;
  int _surfaceMaterial = 0;
  double _cardRadius = 20.0;
  double _blurSigma = 20.0;
  double _glassOpacity = 0.08;
  double _borderWidth = 1.3;
  double _rimStrength = 1.05;
  double _glowStrength = 0.18;
  double _shadowStrength = 1.0;

  bool _breathingEnabled = true;
  bool _gyroEnabled = true;
  bool _autoZenScroll = true;
  bool _liveGhostPreview = true;
  bool _barsVisible = true;
  double _lastScrollOffset = 0;

  int _transitionStyle = 0;
  int _customAnimDurationMs = 380;
  int _customAnimCurve = 0;
  double _customSlideX = 0.08;
  double _customSlideY = 0.04;
  double _customZoomFrom = 0.94;
  double _customTiltAngle = 0.0;
  int _popupDurationMs = 340;

  double _fontSize = 15.0;
  int _fontStyleIndex = 0;
  double _letterSpacing = 0.1;

  bool _autoCircadian = false;
  bool _highAccuracy = true;
  bool _biometricLock = false;
  bool _autoSpeak = false;
  double _speechRate = 0.5;
  double _speechPitch = 1.0;
  late final AnimationController _breathCtrl;
  late final AnimationController _shatterCtrl;
  late final AnimationController _themeWaveCtrl;
  Offset _themeWaveOrigin = const Offset(0.85, 0.08);
  Color _prevWaveBg = const Color(0xFF07060D);
  Offset _gyroOffset = Offset.zero;
  StreamSubscription? _gyroSub;

  List<DaskayChatThread> _threads = [];
  String _activeChatId = 'translator';
  final Map<String, List<ChatMessage>> _messagesByChat = {};
  final Set<String> _deletingMsgIds = {};
  final List<DaskayStory> _stories = [];
  List<String> _customStickers = [];
  List<String> _unlockedBadges = ['first_word'];

  String _ghostTranslation = '';
  Timer? _ghostDebounce;
  bool _isListening = false;
  int _totalCalls = 0;

  bool get _isLightTheme => _bgColor.computeLuminance() > 0.45;

  @override
  void initState() {
    super.initState();
    _breathCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 5400))..repeat();
    _shatterCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 780));
    _themeWaveCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));

    _gyroSub = accelerometerEventStream().listen((e) {
      if (!_gyroEnabled || !mounted) return;
      final nx = (e.x / 9.8).clamp(-1.0, 1.0);
      final ny = ((e.y - 4.5) / 9.8).clamp(-1.0, 1.0);
      if ((nx - _gyroOffset.dx).abs() > 0.04 || (ny - _gyroOffset.dy).abs() > 0.04) {
        setState(() => _gyroOffset = Offset(nx, ny));
      }
    });

    _chatScrollCtrl.addListener(_onChatScroll);
    _msgCtrl.addListener(_onInputChanged);
    _initSeedData();
    _loadState();
  }

  @override
  void dispose() {
    _breathCtrl.dispose();
    _shatterCtrl.dispose();
    _themeWaveCtrl.dispose();
    _gyroSub?.cancel();
    _ghostDebounce?.cancel();
    _msgCtrl.dispose();
    _chatScrollCtrl.dispose();
    _audio.dispose();
    super.dispose();
  }

  void _onChatScroll() {
    if (!_autoZenScroll || !_chatScrollCtrl.hasClients) return;
    final cur = _chatScrollCtrl.offset;
    if (cur - _lastScrollOffset > 18 && _barsVisible) {
      setState(() => _barsVisible = false);
    } else if (_lastScrollOffset - cur > 14 && !_barsVisible) {
      setState(() => _barsVisible = true);
    }
    _lastScrollOffset = cur;
  }

  void _onInputChanged() {
    if (!_liveGhostPreview) {
      if (_ghostTranslation.isNotEmpty) setState(() => _ghostTranslation = '');
      return;
    }
    final txt = _msgCtrl.text.trim();
    _ghostDebounce?.cancel();
    if (txt.isEmpty) {
      if (_ghostTranslation.isNotEmpty) setState(() => _ghostTranslation = '');
      return;
    }
    _ghostDebounce = Timer(const Duration(milliseconds: 360), () async {
      final isEn = RegExp(r'[a-zA-Z]').hasMatch(txt) && !RegExp(r'[а-яА-ЯёЁ]').hasMatch(txt);
      final res = await DaskayServices.translateSmart(txt, isEn ? 'en' : 'ru', isEn ? 'ru' : 'en', highAccuracy: _highAccuracy);
      if (mounted && _msgCtrl.text.trim() == txt) {
        setState(() => _ghostTranslation = res);
      }
    });
  }

  void _initSeedData() {
    _threads = [
      DaskayChatThread(
        id: 'translator',
        title: _isRu ? 'Daskay Поток' : 'Daskay Flow',
        tag: '@flow',
        subtitle: _isRu ? 'Мгновенный двуязычный диалог' : 'Instant bilingual stream',
        isPinned: true,
        streakDays: 3,
      ),
      DaskayChatThread(
        id: 'sandbox',
        title: _isRu ? 'Песочница • Эхо' : 'Sandbox • Echo',
        tag: '@sandbox',
        subtitle: _isRu ? 'Тестовый собеседник с авто-переводом' : 'Live test peer with auto-translation',
        avatarPreset: 2,
        tintIndexOrPreset: 1,
        streakDays: 7,
      ),
      DaskayChatThread(
        id: 'daskay_news',
        title: 'Daskay Official',
        tag: '@daskay',
        subtitle: _isRu ? 'Новости и обновления платформы' : 'Platform news & updates',
        kind: 'channel',
        avatarPreset: 3,
        subscribersCount: 1420,
      ),
    ];

    _messagesByChat['translator'] = [
      ChatMessage(
        id: 'welcome_1',
        chatId: 'translator',
        orig: 'Welcome to Daskay Global! Write in any language — it translates smoothly.',
        trans: 'Добро пожаловать в Daskay Global! Пишите на любом языке — перевод появится плавно.',
        isEn: true,
        senderTag: '@flow',
        senderName: 'Daskay Flow',
      ),
    ];

    _stories.add(
      DaskayStory(
        id: 'st_1',
        authorName: 'Daskay Studio',
        authorTag: '@daskay',
        captionOrig: 'Optical Liquid Glass & 10 Living Wallpapers are live.',
        captionTrans: 'Оптическое жидкое стекло и 10 живых обоев уже работают.',
        cardAccent: const Color(0xFFC4B5FD),
        expiresAt: DateTime.now().add(const Duration(hours: 24)).millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> _loadState() async {
    final sp = await SharedPreferences.getInstance();
    setState(() {
      _isRegistered = sp.getBool('dk_reg') ?? false;
      _isRu = sp.getBool('dk_ru') ?? true;
      _liteMode = sp.getBool('dk_lite') ?? false;
      _myName = sp.getString('dk_name') ?? _myName;
      _myTag = sp.getString('dk_tag') ?? _myTag;
      _myBio = sp.getString('dk_bio') ?? _myBio;
      _myAvatarPath = sp.getString('dk_avatar_path');
      _avatarPreset = sp.getInt('dk_av_preset') ?? 0;
      _avatarTint = sp.getInt('dk_av_tint') ?? 0;
      _frameStyle = sp.getInt('dk_frame') ?? 0;
      _activeBadge = sp.getString('dk_badge') ?? '';
      _bgColor = Color(sp.getInt('dk_bg') ?? _bgColor.toARGB32());
      _enBubbleColor = Color(sp.getInt('dk_en') ?? _enBubbleColor.toARGB32());
      _ruBubbleColor = Color(sp.getInt('dk_ru_b') ?? _ruBubbleColor.toARGB32());
      _topColor = Color(sp.getInt('dk_top') ?? _topColor.toARGB32());
      _textColor = Color(sp.getInt('dk_txt') ?? _textColor.toARGB32());
      _transColor = Color(sp.getInt('dk_tr') ?? _transColor.toARGB32());
      _wallpaperStyle = sp.getInt('dk_wp') ?? 0;
      _customWallpaperPath = sp.getString('dk_custom_wp');
      _wallpaperDim = sp.getDouble('dk_wp_dim') ?? 0.35;
      _cardRadius = sp.getDouble('dk_rad') ?? 20.0;
      _blurSigma = sp.getDouble('dk_blur') ?? 20.0;
      _glassOpacity = sp.getDouble('dk_op') ?? 0.08;
      _borderWidth = sp.getDouble('dk_bw') ?? 1.3;
      _rimStrength = sp.getDouble('dk_rim') ?? 1.05;
      _glowStrength = sp.getDouble('dk_glow') ?? 0.18;
      _shadowStrength = sp.getDouble('dk_sh') ?? 1.0;
      _breathingEnabled = sp.getBool('dk_breath') ?? true;
      _gyroEnabled = sp.getBool('dk_gyro') ?? true;
      _autoZenScroll = sp.getBool('dk_zen') ?? true;
      _liveGhostPreview = sp.getBool('dk_ghost') ?? true;
      _transitionStyle = sp.getInt('dk_trans_st') ?? 0;
      _customAnimDurationMs = sp.getInt('dk_anim_dur') ?? 380;
      _popupDurationMs = sp.getInt('dk_pop_dur') ?? 340;
      _fontSize = sp.getDouble('dk_fsize') ?? 15.0;
      _fontStyleIndex = sp.getInt('dk_fstyle') ?? 0;
      _letterSpacing = sp.getDouble('dk_fspace') ?? 0.1;
      _customStickers = sp.getStringList('dk_stickers') ?? [];
      _biometricLock = sp.getBool('dk_bio_lock') ?? false;
      _autoSpeak = sp.getBool('dk_autospeak') ?? false;
    });

    if (_biometricLock) {
      _isLocked = true;
      final ok = await _localAuth.authenticate(localizedReason: _isRu ? 'Вход в Daskay' : 'Unlock Daskay');
      if (ok && mounted) setState(() => _isLocked = false);
    }
  }

  Future<void> _saveState() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool('dk_reg', _isRegistered);
    await sp.setBool('dk_ru', _isRu);
    await sp.setBool('dk_lite', _liteMode);
    await sp.setString('dk_name', _myName);
    await sp.setString('dk_tag', _myTag);
    await sp.setString('dk_bio', _myBio);
    if (_myAvatarPath != null) await sp.setString('dk_avatar_path', _myAvatarPath!);
    await sp.setInt('dk_av_preset', _avatarPreset);
    await sp.setInt('dk_av_tint', _avatarTint);
    await sp.setInt('dk_frame', _frameStyle);
    await sp.setString('dk_badge', _activeBadge);
    await sp.setInt('dk_bg', _bgColor.toARGB32());
    await sp.setInt('dk_en', _enBubbleColor.toARGB32());
    await sp.setInt('dk_ru_b', _ruBubbleColor.toARGB32());
    await sp.setInt('dk_top', _topColor.toARGB32());
    await sp.setInt('dk_txt', _textColor.toARGB32());
    await sp.setInt('dk_tr', _transColor.toARGB32());
    await sp.setInt('dk_wp', _wallpaperStyle);
    if (_customWallpaperPath != null) {
      await sp.setString('dk_custom_wp', _customWallpaperPath!);
    } else {
      await sp.remove('dk_custom_wp');
    }
    await sp.setDouble('dk_wp_dim', _wallpaperDim);
    await sp.setDouble('dk_rad', _cardRadius);
    await sp.setDouble('dk_blur', _blurSigma);
    await sp.setDouble('dk_op', _glassOpacity);
    await sp.setDouble('dk_bw', _borderWidth);
    await sp.setDouble('dk_rim', _rimStrength);
    await sp.setDouble('dk_glow', _glowStrength);
    await sp.setDouble('dk_sh', _shadowStrength);
    await sp.setBool('dk_breath', _breathingEnabled);
    await sp.setBool('dk_gyro', _gyroEnabled);
    await sp.setBool('dk_zen', _autoZenScroll);
    await sp.setBool('dk_ghost', _liveGhostPreview);
    await sp.setInt('dk_trans_st', _transitionStyle);
    await sp.setInt('dk_anim_dur', _customAnimDurationMs);
    await sp.setInt('dk_pop_dur', _popupDurationMs);
    await sp.setDouble('dk_fsize', _fontSize);
    await sp.setInt('dk_fstyle', _fontStyleIndex);
    await sp.setDouble('dk_fspace', _letterSpacing);
    await sp.setStringList('dk_stickers', _customStickers);
    await sp.setBool('dk_bio_lock', _biometricLock);
    await sp.setBool('dk_autospeak', _autoSpeak);
  }
  void _applyThemePreset(DaskayThemePreset preset) {
    setState(() {
      _prevWaveBg = _bgColor;
      _bgColor = preset.bg;
      _enBubbleColor = preset.enBubble;
      _ruBubbleColor = preset.ruBubble;
      _topColor = preset.accent;
      _textColor = preset.isLight ? const Color(0xFF0F172A) : Colors.white;
      _transColor = preset.isLight ? const Color(0xFF0369A1) : preset.accent.withValues(alpha: 0.85);
      _wallpaperStyle = preset.wallpaperStyle;
      _customWallpaperPath = null;
      _cardRadius = preset.radius;
      _blurSigma = preset.blurSigma;
      _glassOpacity = preset.glassOpacity;
      _borderWidth = preset.borderWidth;
      _rimStrength = preset.rimStrength;
      _glowStrength = preset.glowStrength;
    });
    _themeWaveCtrl.forward(from: 0.0);
    _saveState();
  }

  void _toggleDayNightWithWave(bool toLight, [Offset origin = const Offset(0.85, 0.08)]) {
    final targetPreset = toLight
        ? daskayBuiltInThemes.firstWhere((t) => t.isLight)
        : daskayBuiltInThemes.first;
    _themeWaveOrigin = origin;
    _applyThemePreset(targetPreset);
  }

  void _toggleLiteModeWithShatter() {
    HapticFeedback.mediumImpact();
    setState(() => _liteMode = !_liteMode);
    _shatterCtrl.forward(from: 0.0);
    _saveState();
  }

  Future<void> _sendMessage({String? overrideText, String type = 'text', String? extra}) async {
    final raw = (overrideText ?? _msgCtrl.text).trim();
    if (raw.isEmpty && type == 'text') return;
    if (overrideText == null) {
      _msgCtrl.clear();
      setState(() => _ghostTranslation = '');
    }

    final isEn = RegExp(r'[a-zA-Z]').hasMatch(raw) && !RegExp(r'[а-яА-ЯёЁ]').hasMatch(raw);
    String trans = '';
    if (type == 'text') {
      trans = await DaskayServices.translateSmart(raw, isEn ? 'en' : 'ru', isEn ? 'ru' : 'en', highAccuracy: _highAccuracy);
    }

    final msg = ChatMessage(
      id: 'm_${DateTime.now().millisecondsSinceEpoch}',
      chatId: _activeChatId,
      orig: raw,
      trans: trans,
      isEn: isEn,
      type: type,
      extra: extra,
      senderTag: _myTag,
      senderName: _myName,
    );

    setState(() {
      _messagesByChat.putIfAbsent(_activeChatId, () => []).add(msg);
      final idx = _threads.indexWhere((t) => t.id == _activeChatId);
      if (idx != -1) {
        _threads[idx].subtitle = type == 'text' ? raw : '[$type]';
        _threads[idx].streakDays += 1;
      }
    });

    if (_autoSpeak && trans.isNotEmpty) {
      await _tts.setLanguage(isEn ? 'ru-RU' : 'en-US');
      await _tts.speak(trans);
    }

    if (_activeChatId == 'sandbox' && type == 'text') {
      Future.delayed(const Duration(milliseconds: 650), () {
        if (!mounted) return;
        final replyOrig = isEn ? 'Принято! Сообщение пришло плавно.' : 'Got it! Your message arrived smoothly.';
        final replyTrans = isEn ? 'Got it! Your message arrived smoothly.' : 'Принято! Сообщение пришло плавно.';
        setState(() {
          _messagesByChat['sandbox']?.add(
            ChatMessage(
              id: 'm_echo_${DateTime.now().millisecondsSinceEpoch}',
              chatId: 'sandbox',
              orig: replyOrig,
              trans: replyTrans,
              isEn: !isEn,
              senderTag: '@sandbox',
              senderName: 'Sandbox',
            ),
          );
        });
      });
    }
  }

  Future<void> _smoothDeleteMessage(ChatMessage msg, {required bool forEveryone}) async {
    HapticFeedback.lightImpact();
    setState(() => _deletingMsgIds.add(msg.id));
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    setState(() {
      _messagesByChat[_activeChatId]?.removeWhere((m) => m.id == msg.id);
      _deletingMsgIds.remove(msg.id);
    });
    if (forEveryone && _activeChatId == 'sandbox') {
      Future.delayed(const Duration(milliseconds: 420), () {
        if (!mounted) return;
        setState(() {
          _messagesByChat['sandbox']?.add(
            ChatMessage(
              id: 'm_del_ack_${DateTime.now().millisecondsSinceEpoch}',
              chatId: 'sandbox',
              orig: _isRu ? 'Сообщение удалено у обоих собеседников.' : 'Message deleted for everyone.',
              trans: _isRu ? 'Message deleted for everyone.' : 'Сообщение удалено у обоих собеседников.',
              isEn: !_isRu,
              senderTag: '@sandbox',
              senderName: 'Sandbox',
            ),
          );
        });
      });
    }
  }

  void _openMessageActionMenu(ChatMessage msg) {
    final reactions = ['❤️', '🔥', '✨', '👍', '😂', '🤍'];
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'MsgMenu',
      barrierColor: Colors.black54,
      transitionDuration: Duration(milliseconds: _popupDurationMs),
      transitionBuilder: (_, anim, __, child) {
        final c = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
        return FadeTransition(
          opacity: c,
          child: ScaleTransition(scale: Tween<double>(begin: 0.88, end: 1.0).animate(c), child: child),
        );
      },
      pageBuilder: (ctx, _, __) => Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 26),
            child: DaskayGlassBox(
              accent: _topColor,
              isLight: _isLightTheme,
              radius: 26,
              blurSigma: 24,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: reactions.map((r) => GestureDetector(
                      onTap: () {
                        setState(() => msg.reaction = msg.reaction == r ? null : r);
                        Navigator.pop(ctx);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Text(r, style: const TextStyle(fontSize: 22)),
                      ),
                    )).toList(),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: DaskayButton(
                      accent: _topColor,
                      primary: false,
                      isLight: _isLightTheme,
                      onTap: () {
                        setState(() => msg.pinned = !msg.pinned);
                        Navigator.pop(ctx);
                      },
                      child: Center(
                        child: Text(
                          msg.pinned
                              ? (_isRu ? 'Убрать из словаря' : 'Unpin from Dictionary')
                              : (_isRu ? 'Закрепить в словарь' : 'Pin to Dictionary'),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: DaskayButton(
                      accent: Colors.orangeAccent,
                      primary: false,
                      isLight: _isLightTheme,
                      onTap: () {
                        Navigator.pop(ctx);
                        _smoothDeleteMessage(msg, forEveryone: false);
                      },
                      child: Center(child: Text(_isRu ? 'Удалить у себя' : 'Delete for Me')),
                    ),
                  ),
                  if (msg.senderTag == _myTag) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: DaskayButton(
                        accent: Colors.redAccent,
                        primary: false,
                        isLight: _isLightTheme,
                        onTap: () {
                          Navigator.pop(ctx);
                          _smoothDeleteMessage(msg, forEveryone: true);
                        },
                        child: Center(child: Text(_isRu ? 'Удалить у собеседника' : 'Delete for Everyone')),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  TextStyle _styledText(double size, {Color? color, FontWeight? weight}) {
    FontWeight fw = weight ?? FontWeight.normal;
    String? family;
    if (_fontStyleIndex == 1) fw = FontWeight.w300;
    if (_fontStyleIndex == 2) fw = FontWeight.w700;
    if (_fontStyleIndex == 3) family = 'monospace';
    return TextStyle(
      fontSize: size,
      color: color ?? _textColor,
      fontWeight: fw,
      fontFamily: family,
      letterSpacing: _letterSpacing,
    );
  }

  Widget _buildTransitionedTab(Widget child, Animation<double> anim) {
    if (_transitionStyle == 1) {
      final dir = _tabIndex >= _prevTabIndex ? 1.0 : -1.0;
      return SlideTransition(
        position: Tween<Offset>(begin: Offset(dir * 0.25, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutQuart)),
        child: FadeTransition(opacity: anim, child: child),
      );
    }
    if (_transitionStyle == 2) {
      return AnimatedBuilder(
        animation: anim,
        builder: (_, c) {
          final v = Curves.easeOutCubic.transform(anim.value);
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY((1.0 - v) * 0.45),
            child: Opacity(opacity: v, child: c),
          );
        },
        child: child,
      );
    }
    if (_transitionStyle == 3) {
      return FadeTransition(opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut), child: child);
    }
    if (_transitionStyle == 4) {
      return AnimatedBuilder(
        animation: anim,
        builder: (_, c) {
          final v = Curves.easeOutQuart.transform(anim.value);
          final sc = _customZoomFrom + (1.0 - _customZoomFrom) * v;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY((1.0 - v) * _customTiltAngle)
              ..scale(sc),
            child: FractionalTranslation(
              translation: Offset(_customSlideX * (1.0 - v), _customSlideY * (1.0 - v)),
              child: Opacity(opacity: v, child: c),
            ),
          );
        },
        child: child,
      );
    }
    final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutQuart);
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(scale: Tween<double>(begin: 0.95, end: 1.0).animate(curved), child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isRegistered) {
      return DaskayAuthScreen(
        accent: _topColor,
        isRu: _isRu,
        onComplete: ({
          required String name,
          required String tag,
          required String bio,
          required String secretKey,
          required bool isRu,
          required bool visibleInSearch,
        }) {
          setState(() {
            _myName = name;
            _myTag = tag;
            _myBio = bio;
            _isRu = isRu;
            _isRegistered = true;
          });
          _saveState();
        },
      );
    }

    if (_isLocked) {
      return Scaffold(
        backgroundColor: _bgColor,
        body: Center(
          child: DaskayButton(
            accent: _topColor,
            onTap: () async {
              final ok = await _localAuth.authenticate(localizedReason: _isRu ? 'Вход в Daskay' : 'Unlock Daskay');
              if (ok && mounted) setState(() => _isLocked = false);
            },
            child: Text(_isRu ? 'Разблокировать Daskay' : 'Unlock Daskay'),
          ),
        ),
      );
    }

    final isLight = _isLightTheme;
    final durMs = _transitionStyle == 4 ? _customAnimDurationMs : 360;

    return AnimatedBuilder(
      animation: Listenable.merge([_breathCtrl, _shatterCtrl, _themeWaveCtrl]),
      builder: (context, _) {
        final breathVal = _breathingEnabled ? _breathCtrl.value : 0.0;
        final gyroVal = _gyroEnabled ? _gyroOffset : Offset.zero;

        return Scaffold(
          backgroundColor: _bgColor,
          body: Stack(
            children: [
              DaskayLivingBackground(
                bgColor: _bgColor,
                accent: _topColor,
                style: _wallpaperStyle,
                isLight: isLight,
                phase: breathVal,
                customWallpaperPath: _customWallpaperPath,
                wallpaperDim: _wallpaperDim,
              ),
              if (_themeWaveCtrl.isAnimating)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _CircularThemeWavePainter(
                        progress: Curves.easeOutCubic.transform(_themeWaveCtrl.value),
                        origin: _themeWaveOrigin,
                        oldColor: _prevWaveBg,
                      ),
                    ),
                  ),
                ),
              SafeArea(
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutQuart,
                      height: _barsVisible ? 64 : 0,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 220),
                        opacity: _barsVisible ? 1.0 : 0.0,
                        child: _buildDynamicIslandTopBar(isLight, breathVal, gyroVal),
                      ),
                    ),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: Duration(milliseconds: durMs),
                        transitionBuilder: _buildTransitionedTab,
                        child: KeyedSubtree(
                          key: ValueKey(_tabIndex),
                          child: _buildCurrentTabBody(isLight, breathVal, gyroVal),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutQuart,
                left: 18,
                right: 18,
                bottom: _barsVisible ? 16 : -90,
                child: _buildFloatingDockBar(isLight, breathVal, gyroVal),
              ),
              if (_shatterCtrl.isAnimating)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: LiquidGlassShatterPainter(
                        progress: _shatterCtrl.value,
                        accent: _topColor,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDynamicIslandTopBar(bool isLight, double breath, Offset gyro) {
    final txt = isLight ? const Color(0xFF0F172A) : Colors.white;
    final activeThread = _threads.firstWhere((t) => t.id == _activeChatId, orElse: () => _threads.first);

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 4),
      child: DaskayGlassBox(
        accent: _topColor,
        isLight: isLight,
        surfaceMaterial: _surfaceMaterial,
        radius: 26,
        blurSigma: _liteMode ? 6.0 : _blurSigma,
        glassOpacity: _glassOpacity,
        borderWidth: _borderWidth,
        rimStrength: _rimStrength,
        glowStrength: _glowStrength,
        shadowStrength: _shadowStrength,
        breathingPhase: breath,
        gyroOffset: gyro,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        child: Row(
          children: [
            DaskayLiveSymbol(symbolType: 'crystal', size: 19),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _tabIndex == 0 ? activeThread.title : 'Daskay Global',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
            DaskayButton(
              accent: _topColor,
              primary: false,
              isLight: isLight,
              radius: 14,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              onTap: _toggleLiteModeWithShatter,
              child: Text(_liteMode ? 'Lite' : 'Full', style: const TextStyle(fontSize: 11)),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTapDown: (d) {
                final sz = MediaQuery.of(context).size;
                _toggleDayNightWithWave(
                  !isLight,
                  Offset(d.globalPosition.dx / sz.width, d.globalPosition.dy / sz.height),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: isLight ? 0.55 : 0.1),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                ),
                child: DaskayLiveSymbol(symbolType: isLight ? 'moon' : 'sun', size: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingDockBar(bool isLight, double breath, Offset gyro) {
    final icons = [
      Icons.chat_bubble_outline_rounded,
      Icons.people_outline_rounded,
      Icons.album_outlined,
      Icons.auto_awesome_outlined,
      Icons.tune_rounded,
    ];

    return DaskayGlassBox(
      accent: _topColor,
      isLight: isLight,
      surfaceMaterial: _surfaceMaterial,
      radius: 28,
      blurSigma: _liteMode ? 6.0 : _blurSigma,
      glassOpacity: _glassOpacity,
      borderWidth: _borderWidth,
      rimStrength: _rimStrength,
      glowStrength: _glowStrength,
      shadowStrength: _shadowStrength,
      breathingPhase: breath,
      gyroOffset: gyro,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(icons.length, (i) {
          final active = _tabIndex == i;
          return GestureDetector(
            onTap: () {
              if (_tabIndex == i) return;
              HapticFeedback.selectionClick();
              setState(() {
                _prevTabIndex = _tabIndex;
                _tabIndex = i;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutQuart,
              padding: EdgeInsets.symmetric(horizontal: active ? 16 : 12, vertical: 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: active ? _topColor.withValues(alpha: isLight ? 0.24 : 0.28) : Colors.transparent,
                border: active ? Border.all(color: Colors.white.withValues(alpha: 0.45), width: 1.1) : null,
              ),
              child: Icon(
                icons[i],
                size: 22,
                color: active
                    ? (isLight ? const Color(0xFF0F172A) : Colors.white)
                    : (isLight ? const Color(0xFF475569) : Colors.white60),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCurrentTabBody(bool isLight, double breath, Offset gyro) {
    if (_tabIndex == 1) {
      return ContactsSocialTab(
        threads: _threads,
        stories: _stories,
        topColor: _topColor,
        isLight: isLight,
        surfaceMaterial: _surfaceMaterial,
        isRu: _isRu,
        myTag: _myTag,
        onOpenChat: (id) => setState(() {
          _activeChatId = id;
          _tabIndex = 0;
        }),
        onCreateThread: (th) => setState(() => _threads.insert(0, th)),
        onAddStory: (st) => setState(() => _stories.insert(0, st)),
        onStartCall: (name, tag, video, stage) {
          setState(() => _totalCalls += 1);
          Navigator.of(context).push(
            PageRouteBuilder(
              pageBuilder: (_, __, ___) => DaskayCallOverlay(
                peerName: name,
                peerTag: tag,
                withVideo: video,
                isWorldStage: stage,
                accent: _topColor,
                isRu: _isRu,
                onEndCall: () => Navigator.pop(context),
              ),
              transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
            ),
          );
        },
        onInviteContacts: _openPhoneContactsInviteSheet,
      );
    }

    if (_tabIndex == 2) {
      return MusicLaneTab(
        audioPlayer: _audio,
        topColor: _topColor,
        isLight: isLight,
        surfaceMaterial: _surfaceMaterial,
        isRu: _isRu,
        myName: _myName,
      );
    }

    if (_tabIndex == 3) {
      return RewardsTab(
        topColor: _topColor,
        isLight: isLight,
        surfaceMaterial: _surfaceMaterial,
        totalMessages: _messagesByChat.values.fold(0, (s, l) => s + l.length),
        totalWords: _messagesByChat.values.fold(0, (s, l) => s + l.fold(0, (a, m) => a + m.orig.split(' ').length)),
        totalCalls: _totalCalls,
        isRu: _isRu,
        unlockedBadges: _unlockedBadges,
        activeBadge: _activeBadge,
        onSelectActiveBadge: (b) {
          setState(() => _activeBadge = b);
          _saveState();
        },
      );
    }

    if (_tabIndex == 4) {
      return SettingsTab(
        bgColor: _bgColor,
        enBubbleColor: _enBubbleColor,
        ruBubbleColor: _ruBubbleColor,
        topColor: _topColor,
        textColor: _textColor,
        transColor: _transColor,
        wallpaperStyle: _wallpaperStyle,
        customWallpaperPath: _customWallpaperPath,
        wallpaperDim: _wallpaperDim,
        surfaceMaterial: _surfaceMaterial,
        cardRadius: _cardRadius,
        blurSigma: _blurSigma,
        glassOpacity: _glassOpacity,
        borderWidth: _borderWidth,
        rimStrength: _rimStrength,
        glowStrength: _glowStrength,
        shadowStrength: _shadowStrength,
        breathingEnabled: _breathingEnabled,
        gyroEnabled: _gyroEnabled,
        autoZenScroll: _autoZenScroll,
        liveGhostPreview: _liveGhostPreview,
        transitionStyle: _transitionStyle,
        customAnimDurationMs: _customAnimDurationMs,
        customAnimCurve: _customAnimCurve,
        customSlideX: _customSlideX,
        customSlideY: _customSlideY,
        customZoomFrom: _customZoomFrom,
        customTiltAngle: _customTiltAngle,
        popupDurationMs: _popupDurationMs,
        fontSize: _fontSize,
        fontStyleIndex: _fontStyleIndex,
        letterSpacing: _letterSpacing,
        isRu: _isRu,
        autoCircadian: _autoCircadian,
        highAccuracy: _highAccuracy,
        biometricLock: _biometricLock,
        autoSpeak: _autoSpeak,
        speechRate: _speechRate,
        speechPitch: _speechPitch,
        onColorsChanged: (bg, en, ru, top, txt, tr) {
          setState(() {
            _bgColor = bg;
            _enBubbleColor = en;
            _ruBubbleColor = ru;
            _topColor = top;
            _textColor = txt;
            _transColor = tr;
          });
          _saveState();
        },
        onWallpaperStyleChanged: (v) {
          setState(() => _wallpaperStyle = v);
          _saveState();
        },
        onCustomWallpaperChanged: (p) {
          setState(() => _customWallpaperPath = p);
          _saveState();
        },
        onWallpaperDimChanged: (v) {
          setState(() => _wallpaperDim = v);
          _saveState();
        },
        onSurfaceMaterialChanged: (v) {
          setState(() => _surfaceMaterial = v);
          _saveState();
        },
        onGlassPhysicsChanged: (r, blur, op, bw, rim, glow, sh) {
          setState(() {
            _cardRadius = r;
            _blurSigma = blur;
            _glassOpacity = op;
            _borderWidth = bw;
            _rimStrength = rim;
            _glowStrength = glow;
            _shadowStrength = sh;
          });
          _saveState();
        },
        onBreathingChanged: (v) {
          setState(() => _breathingEnabled = v);
          _saveState();
        },
        onGyroChanged: (v) {
          setState(() => _gyroEnabled = v);
          _saveState();
        },
        onAutoZenChanged: (v) {
          setState(() => _autoZenScroll = v);
          _saveState();
        },
        onLiveGhostChanged: (v) {
          setState(() => _liveGhostPreview = v);
          _saveState();
        },
        onTransitionChanged: (v) {
          setState(() => _transitionStyle = v);
          _saveState();
        },
        onCustomAnimChanged: (dur, curve, sx, sy, zoom, tilt, popDur) {
          setState(() {
            _customAnimDurationMs = dur;
            _customAnimCurve = curve;
            _customSlideX = sx;
            _customSlideY = sy;
            _customZoomFrom = zoom;
            _customTiltAngle = tilt;
            _popupDurationMs = popDur;
          });
          _saveState();
        },
        onTypographyChanged: (sz, st, sp) {
          setState(() {
            _fontSize = sz;
            _fontStyleIndex = st;
            _letterSpacing = sp;
          });
          _saveState();
        },
        onApplyThemePreset: _applyThemePreset,
        onToggleDayNight: (toLight) => _toggleDayNightWithWave(toLight),
        onCircadianChanged: (v) => setState(() => _autoCircadian = v),
        onLangChanged: (v) {
          setState(() => _isRu = v);
          _saveState();
        },
        onAccuracyChanged: (v) => setState(() => _highAccuracy = v),
        onBiometricChanged: (v) {
          setState(() => _biometricLock = v);
          _saveState();
        },
        onAutoSpeakChanged: (v) {
          setState(() => _autoSpeak = v);
          _saveState();
        },
        onRateChanged: (v) => setState(() => _speechRate = v),
        onPitchChanged: (v) => setState(() => _speechPitch = v),
        onClearChat: () => setState(() => _messagesByChat[_activeChatId]?.clear()),
      );
    }

    return _buildCleanChatTab(isLight, breath, gyro);
  }
  Widget _buildCleanChatTab(bool isLight, double breath, Offset gyro) {
    final msgs = _messagesByChat[_activeChatId] ?? [];
    final txt = isLight ? const Color(0xFF0F172A) : Colors.white;

    return Column(
      children: [
        SizedBox(
          height: 44,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
            itemCount: _threads.length,
            itemBuilder: (_, i) {
              final th = _threads[i];
              final sel = th.id == _activeChatId;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: DaskayButton(
                  accent: _topColor,
                  primary: sel,
                  isLight: isLight,
                  radius: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  onTap: () => setState(() => _activeChatId = th.id),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(th.title, style: const TextStyle(fontSize: 12)),
                      if (th.streakDays > 0) ...[
                        const SizedBox(width: 5),
                        DaskayLiveSymbol(symbolType: 'flame', size: 13, badgeCount: '${th.streakDays}'),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: _chatScrollCtrl,
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
            itemCount: msgs.length,
            itemBuilder: (_, i) {
              final m = msgs[i];
              final isMine = m.senderTag == _myTag;
              final isDeleting = _deletingMsgIds.contains(m.id);

              return AnimatedSize(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutQuart,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 260),
                  opacity: isDeleting ? 0.0 : 1.0,
                  child: isDeleting
                      ? const SizedBox.shrink()
                      : TweenAnimationBuilder<double>(
                          key: ValueKey(m.id),
                          tween: Tween(begin: 0.0, end: 1.0),
                          duration: const Duration(milliseconds: 340),
                          curve: Curves.easeOutBack,
                          builder: (_, v, child) => Opacity(
                            opacity: v.clamp(0.0, 1.0),
                            child: Transform.translate(
                              offset: Offset(0, (1.0 - v) * 14),
                              child: Transform.scale(scale: 0.94 + v * 0.06, child: child),
                            ),
                          ),
                          child: GestureDetector(
                            onLongPress: () => _openMessageActionMenu(m),
                            child: Align(
                              alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
                              child: Container(
                                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                                margin: const EdgeInsets.only(bottom: 10),
                                child: DaskayGlassBox(
                                  accent: isMine ? _topColor : _enBubbleColor,
                                  isLight: isLight,
                                  surfaceMaterial: _surfaceMaterial,
                                  radius: _cardRadius * 0.85,
                                  blurSigma: _liteMode ? 6.0 : _blurSigma * 0.8,
                                  glassOpacity: _glassOpacity + 0.05,
                                  borderWidth: _borderWidth,
                                  rimStrength: _rimStrength,
                                  glowStrength: isMine ? _glowStrength : _glowStrength * 0.5,
                                  shadowStrength: _shadowStrength * 0.7,
                                  breathingPhase: breath,
                                  gyroOffset: gyro,
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  child: Column(
                                    crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                    children: [
                                      if (m.type == 'sticker' && m.extra != null)
                                        DaskayStickerArt(stickerId: m.extra!, size: 118)
                                      else if (m.type == 'live_symbol' && m.extra != null)
                                        DaskayLiveSymbol(symbolType: m.extra!, size: 46)
                                      else ...[
                                        Text(m.orig, style: _styledText(_fontSize, color: txt)),
                                        if (m.trans.isNotEmpty && m.trans != m.orig) ...[
                                          const SizedBox(height: 4),
                                          Text(m.trans, style: _styledText(_fontSize - 1.5, color: _transColor)),
                                        ],
                                      ],
                                      if (m.reaction != null) ...[
                                        const SizedBox(height: 4),
                                        Text(m.reaction!, style: const TextStyle(fontSize: 15)),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                ),
              );
            },
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutQuart,
          child: _ghostTranslation.isEmpty
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 6),
                  child: DaskayGlassBox(
                    accent: _topColor,
                    isLight: isLight,
                    radius: 16,
                    blurSigma: 14,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      children: [
                        const DaskayLiveSymbol(symbolType: 'crystal', size: 13),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _ghostTranslation,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: txt.withValues(alpha: 0.78), fontSize: 12, fontStyle: FontStyle.italic),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(18, 2, 18, _barsVisible ? 84 : 16),
          child: DaskayGlassBox(
            accent: _topColor,
            isLight: isLight,
            surfaceMaterial: _surfaceMaterial,
            radius: 26,
            blurSigma: _liteMode ? 6.0 : _blurSigma,
            glassOpacity: _glassOpacity,
            borderWidth: _borderWidth,
            rimStrength: _rimStrength,
            glowStrength: _glowStrength,
            shadowStrength: _shadowStrength,
            breathingPhase: breath,
            gyroOffset: gyro,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(Icons.add_circle_outline_rounded, color: txt, size: 22),
                  onPressed: () => openStickerStudioSheet(
                    context: context,
                    accent: _topColor,
                    isRu: _isRu,
                    customStickerPaths: _customStickers,
                    popupDurationMs: _popupDurationMs,
                    onAddCustomSticker: (path) {
                      setState(() => _customStickers.add(path));
                      _saveState();
                    },
                    onSelectItem: (payload, isLive) => _sendMessage(
                      overrideText: isLive ? '[$payload]' : '[Sticker]',
                      type: isLive ? 'live_symbol' : 'sticker',
                      extra: payload,
                    ),
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _msgCtrl,
                    style: _styledText(_fontSize, color: txt),
                    decoration: InputDecoration(
                      hintText: _isRu ? 'Сообщение или смайлики...' : 'Message or emojis...',
                      hintStyle: TextStyle(color: txt.withValues(alpha: 0.42), fontSize: 14),
                      border: InputBorder.none,
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                IconButton(
                  icon: Icon(_isListening ? Icons.graphic_eq_rounded : Icons.mic_none_rounded, color: _isListening ? _topColor : txt, size: 22),
                  onPressed: () async {
                    if (_isListening) {
                      await _stt.stop();
                      setState(() => _isListening = false);
                      return;
                    }
                    final ok = await _stt.initialize();
                    if (!ok) return;
                    setState(() => _isListening = true);
                    await _stt.listen(onResult: (r) => setState(() => _msgCtrl.text = r.recognizedWords));
                  },
                ),
                DaskayButton(
                  accent: _topColor,
                  radius: 18,
                  padding: const EdgeInsets.all(9),
                  onTap: () => _sendMessage(),
                  child: const Icon(Icons.arrow_upward_rounded, size: 19),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openPhoneContactsInviteSheet(Color accent) async {
    final granted = await FlutterContacts.requestPermission(readonly: true);
    final contacts = granted ? await FlutterContacts.getContacts(withProperties: true) : <Contact>[];
    if (!mounted) return;
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Contacts',
      barrierColor: Colors.black54,
      transitionDuration: Duration(milliseconds: _popupDurationMs),
      transitionBuilder: (_, anim, __, child) {
        final c = CurvedAnimation(parent: anim, curve: Curves.easeOutQuart);
        return FadeTransition(
          opacity: c,
          child: SlideTransition(position: Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(c), child: child),
        );
      },
      pageBuilder: (ctx, _, __) => Align(
        alignment: Alignment.bottomCenter,
        child: Material(
          color: Colors.transparent,
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 14),
            child: DaskayGlassBox(
              accent: accent,
              radius: 28,
              blurSigma: 24,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_isRu ? 'Пригласить в Daskay' : 'Invite to Daskay', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      DaskayButton(
                        accent: accent,
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                        onTap: () => Share.share('Присоединяйся ко мне в Daskay Global!'),
                        child: Text(_isRu ? 'Поделиться' : 'Share', style: const TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 180,
                    child: contacts.isEmpty
                        ? Center(child: Text(_isRu ? 'Нажмите «Поделиться», чтобы отправить ссылку' : 'Tap Share to send invite link', style: const TextStyle(color: Colors.white60, fontSize: 12)))
                        : ListView.builder(
                            itemCount: contacts.length,
                            itemBuilder: (_, i) => ListTile(
                              title: Text(contacts[i].displayName, style: const TextStyle(color: Colors.white, fontSize: 13)),
                              trailing: DaskayButton(
                                accent: accent,
                                primary: false,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                onTap: () => Share.share('Привет, ${contacts[i].displayName}! Жду тебя в Daskay Global!'),
                                child: Text(_isRu ? 'Позвать' : 'Invite', style: const TextStyle(fontSize: 11)),
                              ),
                            ),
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

class _CircularThemeWavePainter extends CustomPainter {
  final double progress;
  final Offset origin;
  final Color oldColor;

  _CircularThemeWavePainter({required this.progress, required this.origin, required this.oldColor});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0 || progress >= 1.0) return;
    final center = Offset(origin.dx * size.width, origin.dy * size.height);
    final maxR = sqrt(size.width * size.width + size.height * size.height);
    final holeR = maxR * progress;

    final path = Path()
      ..addRect(Offset.zero & size)
      ..addOval(Rect.fromCircle(center: center, radius: holeR))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(path, Paint()..color = oldColor);
  }

  @override
  bool shouldRepaint(covariant _CircularThemeWavePainter old) => old.progress != progress;
}
