import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:share_plus/share_plus.dart';
import 'models.dart';
import 'dialogs.dart';
import 'services.dart';
import 'in_app_screens.dart';
import 'stickers_rewards.dart';
import 'calls_tab.dart';
import 'dict_tab.dart';
import 'settings_tab.dart';

void main() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: DaskayApp(),
  ));
}

// Векторные живые обои в стиле Telegram (0: нет, 1: дудлы, 2: звёзды, 3: сетка, 4: волны)
class DaskayWallpaperPainter extends CustomPainter {
  final int pattern;
  final Color color;

  DaskayWallpaperPainter({required this.pattern, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (pattern == 0) return;
    final p = Paint()
      ..color = color.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    if (pattern == 1) {
      // Daskay Doodles: звёздочки, ноты, крылышки и кружки
      const step = 76.0;
      for (double x = 24; x < size.width; x += step) {
        for (double y = 24; y < size.height; y += step) {
          final seed = ((x + y) ~/ step) % 4;
          if (seed == 0) {
            canvas.drawCircle(Offset(x, y), 10, p);
            canvas.drawOval(Rect.fromCenter(center: Offset(x, y - 16), width: 16, height: 5), p);
          } else if (seed == 1) {
            final path = Path()
              ..moveTo(x, y - 10)
              ..lineTo(x + 3, y - 3)
              ..lineTo(x + 10, y)
              ..lineTo(x + 3, y + 3)
              ..lineTo(x, y + 10)
              ..lineTo(x - 3, y + 3)
              ..lineTo(x - 10, y)
              ..lineTo(x - 3, y - 3)
              ..close();
            canvas.drawPath(path, p);
          } else if (seed == 2) {
            canvas.drawArc(Rect.fromLTWH(x - 12, y - 8, 24, 16), 0.2, 2.7, false, p);
          } else {
            canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y), width: 20, height: 14), const Radius.circular(6)), p);
          }
        }
      }
    } else if (pattern == 2) {
      final rnd = Random(77);
      final fill = Paint()..color = color.withValues(alpha: 0.14);
      for (int i = 0; i < 65; i++) {
        final dx = rnd.nextDouble() * size.width;
        final dy = rnd.nextDouble() * size.height;
        final r = 1.0 + rnd.nextDouble() * 2.2;
        canvas.drawCircle(Offset(dx, dy), r, fill);
      }
    } else if (pattern == 3) {
      const step = 42.0;
      for (double x = 0; x < size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
      }
      for (double y = 0; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
      }
    } else if (pattern == 4) {
      for (double y = 40; y < size.height; y += 54) {
        final path = Path()..moveTo(0, y);
        for (double x = 0; x <= size.width; x += 20) {
          path.lineTo(x, y + sin(x * 0.04 + y * 0.02) * 8);
        }
        canvas.drawPath(path, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant DaskayWallpaperPainter old) =>
      old.pattern != pattern || old.color != color;
}

class DaskayApp extends StatefulWidget {
  const DaskayApp({super.key});

  @override
  State<DaskayApp> createState() => _DaskayAppState();
}

class _DaskayAppState extends State<DaskayApp> with TickerProviderStateMixin {
  int _tabIndex = 0;
  bool _onboardingDone = true;
  bool _unlocked = true;
  String _pinCode = '';
  final TextEditingController _pinEnterCtrl = TextEditingController();

  bool isRu = true;
  String userName = 'Daskay User';
  String userTag = '@duskay';
  String userStatus = '🟢 В сети';
  String? avatarPath;
  int avatarPreset = 4;
  int avatarTint = 0;
  bool visibleInSearch = true;
  List<String> blockedTags = [];
  List<DaskayUserCard> recentContacts = [];
  List<DaskayThemePreset> customThemes = [];
  List<String> ownedPacks = ['angel', 'hoodie'];

  Color bgColor = const Color(0xFFE7EBF0);
  Color enBubble = const Color(0xFFFFFFFF);
  Color ruBubble = const Color(0xFFEEFFDE);
  Color topColor = const Color(0xFF517DA2);
  Color textColor = const Color(0xFF111827);
  String? wallpaperPath;
  int wallpaperPattern = 1;
  double cornerRadius = 18.0;
  double fontSize = 16.0;
  int cardStyle = 0;
  bool translationFirst = false;
  bool doNotDisturb = false;
  bool textOnlyMode = false;
  int translateMode = 0;
  int translateEngine = 0;
  bool _ambientMode = false;
  String _ambientLive = '';
  bool _flipMode = false; // Режим "Лицом к лицу" (переворот 180)
  int _ephemeralSec = 0; // 0 = выкл, 30 / 60 сек автоудаление
  ChatMessage? _replyTo;
  final Set<String> _expandedHints = {};

  // Конструктор кнопок (перемещение + масштаб)
  bool _dragMode = false;
  Offset _enBtnPos = Offset.zero;
  Offset _ruBtnPos = Offset.zero;
  Offset _inputPos = Offset.zero;
  double _btnScale = 1.0;

  // Мини-плеер Daskay Sound Deck + генератор эмбиента
  final AudioPlayer _audio = AudioPlayer();
  late AnimationController _vinylCtrl;
  bool _playerVisible = false;
  bool _playerMinimized = false;
  bool _isPlaying = false;
  int _ambientSoundType = -1; // -1 = свои треки, 0 = дождь, 1 = винил, 2 = космос
  List<String> _playlistPaths = [];
  int _trackIndex = 0;

  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final TextEditingController _inputCtrl = TextEditingController();

  final List<ChatMessage> _messages = [];
  final List<ChatMessage> _favorites = [];
  final List<CallRecord> _callHistory = [];
  String _notes = '';
  int _totalWords = 0;

  bool _speechReady = false;
  bool _isListening = false;
  bool _listeningEn = true;
  bool _manualIsEn = false;
  String _status = 'Онлайн • Готов';
  String _liveWords = '';
  List<Map<String, String>> _enVoices = [];
  List<Map<String, String>> _ruVoices = [];
  String? _selectedEnVoice;
  String? _selectedRuVoice;
  double _enRate = 0.5;
  double _ruRate = 0.5;

  String? _localVoiceName;
  double _localVoicePitch = 1.0;
  double _localVoiceRate = 0.5;
  bool _useLocalVoice = false;

  bool _offlineDownloaded = false;
  bool _isDownloadingOffline = false;
  String _offlineProgressText = '';
  final _modelManager = OnDeviceTranslatorModelManager();
  final _enToRuOffline = OnDeviceTranslator(
    sourceLanguage: TranslateLanguage.english,
    targetLanguage: TranslateLanguage.russian,
  );
  final _ruToEnOffline = OnDeviceTranslator(
    sourceLanguage: TranslateLanguage.russian,
    targetLanguage: TranslateLanguage.english,
  );

  String? _roomCode;
  bool _iAmEnglishSide = false;
  String _peerStatus = 'Офлайн';
  Timer? _syncTimer;
  Timer? _housekeepTimer;
  final Set<String> _seenIds = {};
  Map<String, dynamic>? _incomingInvite;

  String get _rankTitle {
    final n = _messages.length;
    if (n >= 100) return isRu ? 'Архитектор Daskay' : 'Daskay Architect';
    if (n >= 40) return isRu ? 'Голос Сумерек' : 'Voice of Dusk';
    if (n >= 15) return isRu ? 'Путник Слов' : 'Word Walker';
    return isRu ? 'Новичок' : 'Novice';
  }

  @override
  void initState() {
    super.initState();
    _vinylCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 6));
    _audio.onPlayerComplete.listen((_) {
      if (_ambientSoundType >= 0) {
        _playAmbient(_ambientSoundType);
      } else if (_playlistPaths.isNotEmpty) {
        _nextTrack();
      } else {
        setState(() => _isPlaying = false);
        _vinylCtrl.stop();
      }
    });
    _loadAll();
    _prewarmSpeech();
    _initVoices();
    _checkOfflineModels();
    _startHousekeeping();
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _housekeepTimer?.cancel();
    _vinylCtrl.dispose();
    _audio.dispose();
    _enToRuOffline.close();
    _ruToEnOffline.close();
    super.dispose();
  }

  void _startHousekeeping() {
    _housekeepTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      final now = DateTime.now().millisecondsSinceEpoch;
      final before = _messages.length;
      _messages.removeWhere((m) => m.expireAt != null && m.expireAt! <= now);
      if (_messages.length != before && mounted) {
        setState(() {});
        _saveLists();
      }
      if (_onboardingDone && userTag.length > 2) {
        final inv = await DaskayServices.checkIncomingInvite(userTag);
        if (inv != null && mounted) {
          final from = inv['fromTag']?.toString() ?? '';
          if (!blockedTags.contains(from)) {
            setState(() => _incomingInvite = inv);
          }
        }
      }
    });
  }
  Future<void> _prewarmSpeech() async {
    _speechReady = await _speech.initialize(
      onStatus: (s) {
        if ((s == 'done' || s == 'notListening') && mounted) {
          setState(() => _isListening = false);
          if (_ambientMode) {
            Future.delayed(const Duration(milliseconds: 300), _runAmbientCycle);
          }
        }
      },
      onError: (_) {
        if (mounted) setState(() => _isListening = false);
      },
    );
  }

  Future<void> _loadAll() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _onboardingDone = p.getBool('onboardingDone') ?? false;
      isRu = p.getBool('isRu') ?? true;
      _manualIsEn = !isRu;
      userName = p.getString('userName') ?? 'Daskay User';
      userTag = p.getString('userTag') ?? '@daskay';
      userStatus = p.getString('userStatus') ?? (isRu ? '🟢 В сети' : '🟢 Online');
      avatarPath = p.getString('avatarPath');
      avatarPreset = p.getInt('avatarPreset') ?? 4;
      avatarTint = p.getInt('avatarTint') ?? 0;
      visibleInSearch = p.getBool('visibleInSearch') ?? true;
      blockedTags = p.getStringList('blockedTags') ?? [];
      ownedPacks = p.getStringList('ownedPacks') ?? ['angel', 'hoodie'];
      wallpaperPath = p.getString('wallpaperPath');
      wallpaperPattern = p.getInt('wallpaperPattern') ?? 1;

      bgColor = Color(p.getInt('bg') ?? bgColor.toARGB32());
      enBubble = Color(p.getInt('en') ?? enBubble.toARGB32());
      ruBubble = Color(p.getInt('ru') ?? ruBubble.toARGB32());
      topColor = Color(p.getInt('top') ?? topColor.toARGB32());
      textColor = Color(p.getInt('txtCol') ?? textColor.toARGB32());
      cornerRadius = p.getDouble('radius') ?? 18.0;
      fontSize = p.getDouble('fontSize') ?? 16.0;
      cardStyle = p.getInt('cardStyle') ?? 0;
      translationFirst = p.getBool('transFirst') ?? false;
      doNotDisturb = p.getBool('dnd') ?? false;
      textOnlyMode = p.getBool('textOnly') ?? false;
      translateMode = p.getInt('transMode') ?? 0;
      translateEngine = p.getInt('transEngine') ?? 0;
      _pinCode = p.getString('pinCode') ?? '';
      if (_pinCode.isNotEmpty) _unlocked = false;

      _enRate = p.getDouble('enRate') ?? 0.5;
      _ruRate = p.getDouble('ruRate') ?? 0.5;
      _selectedEnVoice = p.getString('enVoice');
      _selectedRuVoice = p.getString('ruVoice');
      _localVoiceName = p.getString('locVName');
      _localVoicePitch = p.getDouble('locVPitch') ?? 1.0;
      _localVoiceRate = p.getDouble('locVRate') ?? 0.5;
      _useLocalVoice = p.getBool('useLocV') ?? false;
      _notes = p.getString('notes') ?? '';
      _totalWords = p.getInt('totalWords') ?? 0;
      _btnScale = p.getDouble('btnScale') ?? 1.0;

      _enBtnPos = Offset(p.getDouble('enDx') ?? 0, p.getDouble('enDy') ?? 0);
      _ruBtnPos = Offset(p.getDouble('ruDx') ?? 0, p.getDouble('ruDy') ?? 0);
      _inputPos = Offset(p.getDouble('inDx') ?? 0, p.getDouble('inDy') ?? 0);

      final chatStr = p.getString('chatHistory');
      if (chatStr != null && chatStr.isNotEmpty) {
        final List dec = jsonDecode(chatStr);
        _messages.addAll(dec.map((e) => ChatMessage.fromJson(e)));
        for (final m in _messages) {
          _seenIds.add(m.id);
        }
      }
      final favStr = p.getString('favorites');
      if (favStr != null && favStr.isNotEmpty) {
        final List dec = jsonDecode(favStr);
        _favorites.addAll(dec.map((e) => ChatMessage.fromJson(e)));
      }
      final callStr = p.getString('callHistory');
      if (callStr != null && callStr.isNotEmpty) {
        final List dec = jsonDecode(callStr);
        _callHistory.addAll(dec.map((e) => CallRecord.fromJson(e)));
      }
      final contStr = p.getString('recentContacts');
      if (contStr != null && contStr.isNotEmpty) {
        final List dec = jsonDecode(contStr);
        recentContacts.addAll(dec.map((e) => DaskayUserCard.fromJson(e)));
      }
      final thmStr = p.getString('customThemes');
      if (thmStr != null && thmStr.isNotEmpty) {
        final List dec = jsonDecode(thmStr);
        customThemes.addAll(dec.map((e) => DaskayThemePreset.fromJson(e)));
      }
    });
  }

  Future<void> _saveAll() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('onboardingDone', _onboardingDone);
    await p.setBool('isRu', isRu);
    await p.setString('userName', userName);
    await p.setString('userTag', userTag);
    await p.setString('userStatus', userStatus);
    await p.setInt('avatarPreset', avatarPreset);
    await p.setInt('avatarTint', avatarTint);
    await p.setBool('visibleInSearch', visibleInSearch);
    await p.setStringList('blockedTags', blockedTags);
    await p.setStringList('ownedPacks', ownedPacks);
    await p.setInt('wallpaperPattern', wallpaperPattern);

    if (avatarPath != null) {
      await p.setString('avatarPath', avatarPath!);
    } else {
      await p.remove('avatarPath');
    }
    if (wallpaperPath != null) {
      await p.setString('wallpaperPath', wallpaperPath!);
    } else {
      await p.remove('wallpaperPath');
    }

    await p.setInt('bg', bgColor.toARGB32());
    await p.setInt('en', enBubble.toARGB32());
    await p.setInt('ru', ruBubble.toARGB32());
    await p.setInt('top', topColor.toARGB32());
    await p.setInt('txtCol', textColor.toARGB32());
    await p.setDouble('radius', cornerRadius);
    await p.setDouble('fontSize', fontSize);
    await p.setInt('cardStyle', cardStyle);
    await p.setBool('transFirst', translationFirst);
    await p.setBool('dnd', doNotDisturb);
    await p.setBool('textOnly', textOnlyMode);
    await p.setInt('transMode', translateMode);
    await p.setInt('transEngine', translateEngine);
    await p.setString('pinCode', _pinCode);
    await p.setDouble('enRate', _enRate);
    await p.setDouble('ruRate', _ruRate);
    if (_selectedEnVoice != null) await p.setString('enVoice', _selectedEnVoice!);
    if (_selectedRuVoice != null) await p.setString('ruVoice', _selectedRuVoice!);
    if (_localVoiceName != null) await p.setString('locVName', _localVoiceName!);
    await p.setDouble('locVPitch', _localVoicePitch);
    await p.setDouble('locVRate', _localVoiceRate);
    await p.setBool('useLocV', _useLocalVoice);
    await p.setString('notes', _notes);
    await p.setInt('totalWords', _totalWords);
    await p.setDouble('btnScale', _btnScale);
    await p.setDouble('enDx', _enBtnPos.dx);
    await p.setDouble('enDy', _enBtnPos.dy);
    await p.setDouble('ruDx', _ruBtnPos.dx);
    await p.setDouble('ruDy', _ruBtnPos.dy);
    await p.setDouble('inDx', _inputPos.dx);
    await p.setDouble('inDy', _inputPos.dy);
    await p.setString('recentContacts', jsonEncode(recentContacts.map((e) => e.toJson()).toList()));
    await p.setString('customThemes', jsonEncode(customThemes.map((e) => e.toJson()).toList()));
  }

  Future<void> _saveLists() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('chatHistory', jsonEncode(_messages.map((m) => m.toJson()).toList()));
    await p.setString('favorites', jsonEncode(_favorites.map((m) => m.toJson()).toList()));
    await p.setString('callHistory', jsonEncode(_callHistory.map((c) => c.toJson()).toList()));
  }

  Future<void> _resetAllSettings() async {
    await DaskayServices.deleteUserFromNetwork(userTag);
    final p = await SharedPreferences.getInstance();
    await p.clear();
    setState(() {
      _onboardingDone = false;
      isRu = true;
      userName = 'Daskay User';
      userTag = '@daskay';
      avatarPath = null;
      avatarPreset = 4;
      avatarTint = 0;
      wallpaperPath = null;
      wallpaperPattern = 1;
      bgColor = const Color(0xFFE7EBF0);
      enBubble = const Color(0xFFFFFFFF);
      ruBubble = const Color(0xFFEEFFDE);
      topColor = const Color(0xFF517DA2);
      textColor = const Color(0xFF111827);
      cornerRadius = 18.0;
      fontSize = 16.0;
      _pinCode = '';
      _messages.clear();
      _favorites.clear();
      _callHistory.clear();
      recentContacts.clear();
      _seenIds.clear();
    });
  }

  Future<void> _initVoices() async {
    const enNames = ['Alex (US)', 'Emma (UK)', 'Liam (Studio)', 'Sophia (Soft)', 'Noah (Clear)', 'Olivia (Pro)'];
    const ruNames = ['Дмитрий (Бас)', 'Алиса (Мягкий)', 'Максим (Чёткий)', 'Елена (Диктор)', 'Артём (Живой)', 'Виктория (Студия)'];

    final raw = await _tts.getVoices;
    if (raw is List) {
      final enList = <Map<String, String>>[];
      final ruList = <Map<String, String>>[];
      for (final v in raw) {
        if (v is Map) {
          final name = v['name']?.toString() ?? '';
          final locale = v['locale']?.toString().toLowerCase() ?? '';
          if (locale.startsWith('en') && enList.length < 6) {
            enList.add({'name': name, 'locale': v['locale'].toString(), 'label': enNames[enList.length]});
          } else if (locale.startsWith('ru') && ruList.length < 6) {
            ruList.add({'name': name, 'locale': v['locale'].toString(), 'label': ruNames[ruList.length]});
          }
        }
      }
      if (mounted) {
        setState(() {
          _enVoices = enList;
          _ruVoices = ruList;
        });
      }
    }
  }

  Future<void> _checkOfflineModels() async {
    try {
      final hasEn = await _modelManager.isModelDownloaded(TranslateLanguage.english.bcpCode);
      final hasRu = await _modelManager.isModelDownloaded(TranslateLanguage.russian.bcpCode);
      if (mounted) setState(() => _offlineDownloaded = hasEn && hasRu);
    } catch (_) {}
  }

  // Надёжный загрузчик офлайн-базы с пошаговым прогрессом и защитой от зависаний
  Future<void> _downloadOfflineModels() async {
    if (_isDownloadingOffline) return;
    setState(() {
      _isDownloadingOffline = true;
      _offlineProgressText = isRu ? 'Шаг 1/2: Качаю английский (~30 МБ)...' : 'Step 1/2: English model (~30 MB)...';
    });
    try {
      await _modelManager
  Future<void> _downloadOfflineModels() async {
    if (_isDownloadingOffline) return;
    setState(() {
      _isDownloadingOffline = true;
      _offlineProgressText = isRu ? 'Шаг 1/2: Качаю английский (~30 МБ)...' : 'Step 1/2: English model (~30 MB)...';
    });
    try {
      await _modelManager
          .downloadModel(TranslateLanguage.english.bcpCode, isWifiRequired: false)
          .timeout(const Duration(seconds: 45));
      if (mounted) {
        setState(() {
          _offlineProgressText = isRu ? 'Шаг 2/2: Качаю русский (~30 МБ)...' : 'Step 2/2: Russian model (~30 MB)...';
        });
      }
      await _modelManager
          .downloadModel(TranslateLanguage.russian.bcpCode, isWifiRequired: false)
          .timeout(const Duration(seconds: 45));
      await _checkOfflineModels();
      if (mounted) {
        setState(() {
          _offlineProgressText = _offlineDownloaded
              ? (isRu ? 'Готово! Полный офлайн активен.' : 'Done! Full offline ready.')
              : (isRu ? 'Play Services задержал загрузку, работает базовый словарь.' : 'Delayed by Play Services; built-in dictionary active.');
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _offlineProgressText = isRu
              ? 'Нет связи с Google Play Services (проверьте VPN). Встроенный офлайн-словарь уже работает!'
              : 'Google Play Services timeout (check VPN). Built-in offline dictionary is active!';
        });
      }
    } finally {
      if (mounted) setState(() => _isDownloadingOffline = false);
    }
  }

  Future<String> _smartTranslate(String text, bool fromEn) async {
    final prepared = DaskayServices.applyStylePreprocess(text, translateMode);
    if (prepared.isEmpty) return text;
    final sl = fromEn ? 'en' : 'ru';
    final tl = fromEn ? 'ru' : 'en';

    if (translateEngine == 2) {
      if (_offlineDownloaded) {
        final off = fromEn
            ? await _enToRuOffline.translateText(prepared)
            : await _ruToEnOffline.translateText(prepared);
        return DaskayServices.applyStylePostprocess(off, translateMode, !fromEn);
      }
      final builtIn = DaskayServices.translateBuiltInOffline(prepared, fromEn);
      return builtIn ?? (isRu ? '[Офлайн] Скачайте базу в Настройках -> Голос' : '[Offline] Download pack in Settings');
    }

    if (translateEngine == 0) {
      final g = await DaskayServices.translateGoogle(prepared, sl, tl);
      if (g != null && g.isNotEmpty) {
        return DaskayServices.applyStylePostprocess(g, translateMode, !fromEn);
      }
    } else if (translateEngine == 1) {
      final m = await DaskayServices.translateMyMemory(prepared, sl, tl);
      if (m != null && m.isNotEmpty) {
        return DaskayServices.applyStylePostprocess(m, translateMode, !fromEn);
      }
    }

    if (_offlineDownloaded) {
      final off = fromEn
          ? await _enToRuOffline.translateText(prepared)
          : await _ruToEnOffline.translateText(prepared);
      return DaskayServices.applyStylePostprocess(off, translateMode, !fromEn);
    }
    final builtIn = DaskayServices.translateBuiltInOffline(prepared, fromEn);
    if (builtIn != null) return builtIn;

    final fallback = await DaskayServices.translateGoogle(prepared, sl, tl);
    return fallback ?? (isRu ? 'Нет сети (доступен базовый офлайн)' : 'No internet');
  }
  Future<void> _speak(String text, bool speakEn, {bool slow = false}) async {
    if (doNotDisturb && !slow) return;
    final wasMusicPlaying = _isPlaying;
    if (wasMusicPlaying) await _audio.setVolume(0.15);

    await _tts.stop();
    await _tts.setLanguage(speakEn ? 'en-US' : 'ru-RU');
    final voiceName = speakEn ? _selectedEnVoice : _selectedRuVoice;
    if (voiceName != null) {
      final list = speakEn ? _enVoices : _ruVoices;
      final found = list.where((v) => v['name'] == voiceName).toList();
      if (found.isNotEmpty) {
        await _tts.setVoice({'name': found.first['name']!, 'locale': found.first['locale']!});
      }
    }

    final baseRate = _useLocalVoice ? _localVoiceRate : (speakEn ? _enRate : _ruRate);
    final basePitch = _useLocalVoice ? _localVoicePitch : 1.0;

    await _tts.setSpeechRate(slow ? baseRate * 0.65 : baseRate);
    await _tts.setPitch(basePitch);
    await _tts.speak(text);

    if (wasMusicPlaying) {
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted && _isPlaying) _audio.setVolume(0.75);
      });
    }
  }

  Future<void> _pickMusicFiles() async {
    final res = await FilePicker.pickFiles(type: FileType.audio, allowMultiple: true);
    if (res.isNotEmpty) {
      final paths = res.where((f) => f.path != null).map((f) => f.path!).toList();
      if (paths.isNotEmpty) {
        setState(() {
          _playlistPaths = paths;
          _trackIndex = 0;
          _ambientSoundType = -1;
          _playerVisible = true;
          _playerMinimized = false;
        });
        await _playCurrentTrack();
      }
    }
  }

  Future<void> _playCurrentTrack() async {
    if (_playlistPaths.isEmpty) return;
    final path = _playlistPaths[_trackIndex % _playlistPaths.length];
    await _audio.stop();
    await _audio.setVolume(0.75);
    await _audio.play(DeviceFileSource(path));
    setState(() => _isPlaying = true);
    _vinylCtrl.repeat();
  }

  Future<void> _playAmbient(int type) async {
    final path = await DaskayServices.generateAmbientWav(type);
    await _audio.stop();
    await _audio.setVolume(0.6);
    await _audio.play(DeviceFileSource(path));
    setState(() {
      _ambientSoundType = type;
      _playerVisible = true;
      _isPlaying = true;
    });
    _vinylCtrl.repeat();
  }

  Future<void> _togglePlayPause() async {
    if (_isPlaying) {
      await _audio.pause();
      _vinylCtrl.stop();
      setState(() => _isPlaying = false);
    } else {
      await _audio.resume();
      _vinylCtrl.repeat();
      setState(() => _isPlaying = true);
    }
  }

  Future<void> _nextTrack() async {
    if (_ambientSoundType >= 0) {
      await _playAmbient((_ambientSoundType + 1) % 3);
      return;
    }
    if (_playlistPaths.isEmpty) return;
    setState(() => _trackIndex = (_trackIndex + 1) % _playlistPaths.length);
    await _playCurrentTrack();
  }

  String _currentTrackTitle() {
    if (_ambientSoundType == 0) return isRu ? 'Daskay Chill: Дождь за окном' : 'Daskay Chill: Rain';
    if (_ambientSoundType == 1) return isRu ? 'Daskay Chill: Ламповый винил' : 'Daskay Chill: Vinyl';
    if (_ambientSoundType == 2) return isRu ? 'Daskay Chill: Космос Void' : 'Daskay Chill: Void Space';
    if (_playlistPaths.isEmpty) return isRu ? 'Выбери треки с телефона' : 'Pick tracks from phone';
    return File(_playlistPaths[_trackIndex % _playlistPaths.length]).uri.pathSegments.last;
  }
  void _startRoomSync(String code, bool isEnglishSide) {
    _syncTimer?.cancel();
    setState(() {
      _roomCode = code;
      _iAmEnglishSide = isEnglishSide;
      _manualIsEn = isEnglishSide;
      _peerStatus = isRu ? 'В сети • Комната $code' : 'Online • Room $code';
      _status = '${isRu ? "Комната" : "Room"} $code';
      _tabIndex = 0;
    });

    _syncTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      if (_roomCode == null) return;
      try {
        final uri = Uri.https('kvdb.io', '/A7x9mPq2L8vR4nK1/$_roomCode');
        final res = await http.get(uri);
        if (res.statusCode == 200 && res.body.isNotEmpty) {
          final List list = jsonDecode(res.body);
          for (final item in list) {
            final id = item['id'].toString();
            if (!_seenIds.contains(id)) {
              _seenIds.add(id);
              final msg = ChatMessage.fromJson(item);
              setState(() {
                _messages.add(msg);
                _peerStatus = isRu ? 'Активен только что' : 'Active just now';
              });
              _saveLists();
              if (msg.isEn != _iAmEnglishSide && msg.type == 'text') {
                await _speak(msg.trans, !_iAmEnglishSide);
              }
            }
          }
        }
      } catch (_) {}
    });
  }

  Future<void> _pushToRoom() async {
    if (_roomCode == null) return;
    try {
      final uri = Uri.https('kvdb.io', '/A7x9mPq2L8vR4nK1/$_roomCode');
      final payload = _messages.map((m) => m.toJson()).toList();
      await http.post(uri, body: jsonEncode(payload));
    } catch (_) {}
  }

  Future<void> _handleText(String text, bool isEn, {String type = 'text', String? extra}) async {
    if (text.trim().isEmpty) return;
    setState(() {
      _liveWords = '';
      _status = isRu ? 'Перевожу...' : 'Translating...';
    });

    final translated = (type == 'text') ? await _smartTranslate(text, isEn) : text;
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    _seenIds.add(id);
    final exp = _ephemeralSec > 0
        ? DateTime.now().add(Duration(seconds: _ephemeralSec)).millisecondsSinceEpoch
        : null;

    final msg = ChatMessage(
      id: id,
      orig: text,
      trans: translated,
      isEn: isEn,
      type: type,
      extra: extra,
      replyToId: _replyTo?.id,
      replyToText: _replyTo?.trans ?? _replyTo?.orig,
      expireAt: exp,
    );

    final wordsCount = text.trim().split(RegExp(r'\s+')).length;
    setState(() {
      _messages.add(msg);
      _totalWords += wordsCount;
      _replyTo = null;
      _status = _roomCode != null
          ? '${isRu ? "Комната" : "Room"} $_roomCode'
          : (isRu ? 'Онлайн • Готов' : 'Online • Ready');
    });

    await _saveAll();
    await _saveLists();
    await _pushToRoom();
    if (type == 'text') {
      await _speak(translated, !isEn);
    }
  }

  Future<void> _runAmbientCycle() async {
    if (!_ambientMode || !_speechReady) return;
    setState(() => _isListening = true);
    _speech.listen(
      localeId: 'en_US',
      listenOptions: SpeechListenOptions(partialResults: true),
      onResult: (res) async {
        if (res.recognizedWords.isNotEmpty) {
          final tr = await _smartTranslate(res.recognizedWords, true);
          if (mounted) setState(() => _ambientLive = '${res.recognizedWords}\n-> $tr');
        }
      },
    );
  }

  Future<void> _listen(bool isEn) async {
    if (_ambientMode) {
      setState(() {
        _ambientMode = false;
        _ambientLive = '';
      });
      await _speech.stop();
      return;
    }

    if (_isListening) {
      await _speech.stop();
      setState(() {
        _isListening = false;
        _liveWords = '';
        _status = isRu ? 'Онлайн • Готов' : 'Online • Ready';
      });
      return;
    }

    if (!_speechReady) {
      _speechReady = await _speech.initialize();
      if (!_speechReady) {
        setState(() => _status = isRu ? 'Нет доступа к микрофону' : 'No mic access');
        return;
      }
    }

    setState(() {
      _isListening = true;
      _listeningEn = isEn;
      _liveWords = '';
      _status = isEn
          ? (isRu ? 'Слушаю английский...' : 'Listening EN...')
          : (isRu ? 'Слушаю русский...' : 'Listening RU...');
    });

    _speech.listen(
      localeId: isEn ? 'en_US' : 'ru_RU',
      listenOptions: SpeechListenOptions(partialResults: true),
      onResult: (res) {
        setState(() => _liveWords = res.recognizedWords);
        if (res.finalResult) {
          setState(() => _isListening = false);
          _handleText(res.recognizedWords, isEn);
        }
      },
    );
  }
  void _showAttachmentMenu() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isRu ? 'Стикеры Daskay' : 'Daskay Stickers',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      setState(() => _tabIndex = 3);
                    },
                    child: Text(isRu ? 'Магазин' : 'Store', style: TextStyle(color: topColor)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 94,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: daskayStickers.where((s) => ownedPacks.contains(s.packId) || s.isPremium).map((st) {
                    bool unlocked = true;
                    if (st.isPremium) {
                      if (st.id == 'rck_0' || st.id == 'rck_1') unlocked = _messages.length >= 15;
                      if (st.id == 'rck_2') unlocked = _callHistory.isNotEmpty;
                      if (st.id == 'rck_3' || st.id == 'rck_4' || st.id == 'rck_5') unlocked = _favorites.length >= 5;
                    }
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () {
                          if (!unlocked) {
                            Navigator.pop(ctx);
                            setState(() => _tabIndex = 3);
                            return;
                          }
                          Navigator.pop(ctx);
                          _handleText(
                            isRu ? st.titleRu : st.titleEn,
                            _manualIsEn,
                            type: 'sticker',
                            extra: st.encodedExtra,
                          );
                        },
                        child: DaskayStickerCard(item: st, unlocked: unlocked, isRu: isRu, size: 74),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const Divider(),
              ListTile(
                leading: Icon(Icons.photo_library, color: topColor),
                title: Text(isRu ? 'Фото из галереи' : 'Photo from Gallery'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final img = await ImagePicker().pickImage(source: ImageSource.gallery);
                  if (img != null) {
                    _handleText(isRu ? 'Фотография' : 'Photo', _manualIsEn, type: 'image', extra: img.path);
                  }
                },
              ),
              ListTile(
                leading: Icon(Icons.folder_open, color: topColor),
                title: Text(isRu ? 'Документ / Аудиофайл' : 'Document / Audio File'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final res = await FilePicker.pickFiles(type: FileType.any);
                  if (res.isNotEmpty && res.first.name.isNotEmpty) {
                    _handleText(res.first.name, _manualIsEn, type: 'file', extra: res.first.path);
                  }
                },
              ),
              ListTile(
                leading: Icon(Icons.location_on, color: topColor),
                title: Text(isRu ? 'Геолокация на карте' : 'In-App Location Map'),
                onTap: () async {
                  Navigator.pop(ctx);
                  setState(() => _status = isRu ? 'Определяю координаты...' : 'Getting location...');
                  final coords = await DaskayServices.getCoordinates();
                  setState(() => _status = isRu ? 'Онлайн • Готов' : 'Online • Ready');
                  if (coords != null) {
                    _handleText(isRu ? 'Моя геолокация' : 'My Location', _manualIsEn, type: 'location', extra: coords);
                  }
                },
              ),
              ListTile(
                leading: Icon(Icons.chat_bubble_outline, color: topColor),
                title: Text(isRu ? 'Быстрые фразы' : 'Quick Phrases'),
                onTap: () {
                  Navigator.pop(ctx);
                  showQuickPhrasesSheet(context: context, onSelect: (txt, isEn) => _handleText(txt, isEn));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Авторская карточка мини-плеера Daskay Sound Deck
  Widget _buildSoundDeckCard(bool dark) {
    if (!_playerVisible) return const SizedBox.shrink();
    if (_playerMinimized) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Align(
          alignment: Alignment.centerRight,
          child: GestureDetector(
            onTap: () => setState(() => _playerMinimized = false),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF14141D),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: topColor, width: 1.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RotationTransition(
                    turns: _vinylCtrl,
                    child: Icon(Icons.album, color: topColor, size: 18),
                  ),
                  const SizedBox(width: 6),
                  Text('Sound Deck', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF14141D),
        borderRadius: BorderRadius.circular(cornerRadius),
        border: Border.all(color: topColor.withValues(alpha: 0.8), width: 1.5),
        boxShadow: [BoxShadow(color: topColor.withValues(alpha: 0.25), blurRadius: 10)],
      ),
      child: Column(
        children: [
          Row(
            children: [
              RotationTransition(
                turns: _vinylCtrl,
                child: DaskayMascotAvatar(presetIndex: avatarPreset, tintIndex: avatarTint, radius: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _currentTrackTitle(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                    Text(
                      _isPlaying ? (isRu ? 'Играет фон...' : 'Playing...') : (isRu ? 'Пауза' : 'Paused'),
                      style: TextStyle(color: topColor, fontSize: 10),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(_isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled, color: topColor, size: 28),
                onPressed: _togglePlayPause,
              ),
              IconButton(
                icon: const Icon(Icons.skip_next, color: Colors.white70, size: 22),
                onPressed: _nextTrack,
              ),
              IconButton(
                icon: const Icon(Icons.send, color: Colors.white70, size: 18),
                tooltip: isRu ? 'Отправить трек в чат' : 'Share track',
                onPressed: () => _handleText('🎵 ${_currentTrackTitle()}', _manualIsEn, type: 'track'),
              ),
              IconButton(
                icon: const Icon(Icons.keyboard_arrow_up, color: Colors.white54, size: 20),
                onPressed: () => setState(() => _playerMinimized = true),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white54, size: 18),
                onPressed: () async {
                  await _audio.stop();
                  _vinylCtrl.stop();
                  setState(() {
                    _isPlaying = false;
                    _playerVisible = false;
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ActionChip(
                  label: Text(isRu ? 'Мои MP3' : 'My MP3', style: const TextStyle(fontSize: 11)),
                  onPressed: _pickMusicFiles,
                ),
                const SizedBox(width: 6),
                ChoiceChip(
                  label: Text(isRu ? 'Дождь' : 'Rain', style: const TextStyle(fontSize: 11)),
                  selected: _ambientSoundType == 0,
                  onSelected: (_) => _playAmbient(0),
                ),
                const SizedBox(width: 6),
                ChoiceChip(
                  label: Text(isRu ? 'Винил' : 'Vinyl', style: const TextStyle(fontSize: 11)),
                  selected: _ambientSoundType == 1,
                  onSelected: (_) => _playAmbient(1),
                ),
                const SizedBox(width: 6),
                ChoiceChip(
                  label: Text(isRu ? 'Космос' : 'Void', style: const TextStyle(fontSize: 11)),
                  selected: _ambientSoundType == 2,
                  onSelected: (_) => _playAmbient(2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  Widget _positionedControl({
    required Widget child,
    required Offset pos,
    required double maxW,
    required double maxH,
    required Function(Offset) onMove,
  }) {
    return Positioned(
      left: pos.dx.clamp(8.0, maxW),
      top: pos.dy.clamp(70.0, maxH),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanUpdate: _dragMode
            ? (d) {
                onMove(Offset(
                  (pos.dx + d.delta.dx).clamp(8.0, maxW),
                  (pos.dy + d.delta.dy).clamp(70.0, maxH),
                ));
              }
            : null,
        child: Transform.scale(
          scale: _btnScale,
          child: Container(
            decoration: _dragMode
                ? BoxDecoration(
                    border: Border.all(color: topColor, width: 2.5),
                    borderRadius: BorderRadius.circular(cornerRadius + 4),
                    color: topColor.withValues(alpha: 0.15),
                  )
                : null,
            child: AbsorbPointer(absorbing: _dragMode, child: child),
          ),
        ),
      ),
    );
  }

  void _showLargeCard(String text) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: topColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 18),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: topColor),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatPage(double w, double h, bool dark) {
    final modeNames = isRu
        ? ['1. Разговорный', '2. Дружеский', '3. Деловой', '4. Краткий', '5. Дословный']
        : ['1. Casual', '2. Friendly', '3. Formal', '4. Brief', '5. Literal'];
    final engines = ['Google AI', 'MyMemory', isRu ? 'Офлайн' : 'Offline'];

    final defInput = Offset(12, h - (textOnlyMode ? 124 : 182));
    final defEn = Offset(12, h - 122);
    final defRu = Offset(w / 2 + 4, h - 122);

    final curInput = (_inputPos == Offset.zero) ? defInput : _inputPos;
    final curEn = (_enBtnPos == Offset.zero) ? defEn : _enBtnPos;
    final curRu = (_ruBtnPos == Offset.zero) ? defRu : _ruBtnPos;

    return Stack(
      children: [
        if (wallpaperPath != null && File(wallpaperPath!).existsSync())
          Positioned.fill(
            child: Opacity(opacity: 0.35, child: Image.file(File(wallpaperPath!), fit: BoxFit.cover)),
          )
        else
          Positioned.fill(
            child: CustomPaint(painter: DaskayWallpaperPainter(pattern: wallpaperPattern, color: topColor)),
          ),

        Column(
          children: [
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  ActionChip(
                    avatar: Icon(Icons.bolt, size: 15, color: topColor),
                    label: Text(engines[translateEngine], style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    onPressed: () {
                      setState(() => translateEngine = (translateEngine + 1) % 3);
                      _saveAll();
                    },
                  ),
                  const SizedBox(width: 6),
                  ...List.generate(5, (i) {
                    final sel = translateMode == i;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(modeNames[i], style: TextStyle(fontSize: 11, color: sel ? Colors.white : null)),
                        selected: sel,
                        selectedColor: topColor,
                        onSelected: (_) {
                          setState(() => translateMode = i);
                          _saveAll();
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
            _buildSoundDeckCard(dark),
            if (_incomingInvite != null)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF14141D),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: topColor, width: 1.5),
                ),
                child: Row(
                  children: [
                    Icon(Icons.notifications_active, color: topColor, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isRu
                            ? '${_incomingInvite!['fromName']} (${_incomingInvite!['fromTag']}) зовёт в чат!'
                            : '${_incomingInvite!['fromName']} (${_incomingInvite!['fromTag']}) invites you!',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final code = _incomingInvite!['roomCode'].toString();
                        final from = _incomingInvite!['fromTag'].toString();
                        setState(() => _incomingInvite = null);
                        await DaskayServices.clearIncomingInvite(userTag);
                        _startRoomSync(code, !isRu);
                        if (from.isNotEmpty) {
                          final u = await DaskayServices.findUserByTag(from);
                          if (u != null) {
                            recentContacts.removeWhere((x) => x.tag == u.tag);
                            recentContacts.insert(0, u);
                            _saveAll();
                          }
                        }
                      },
                      child: Text(isRu ? 'Принять' : 'Accept', style: TextStyle(color: topColor, fontWeight: FontWeight.bold)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.block, color: Colors.white54, size: 18),
                      tooltip: isRu ? 'В чёрный список' : 'Block',
                      onPressed: () async {
                        final from = _incomingInvite!['fromTag'].toString();
                        setState(() {
                          blockedTags = {...blockedTags, from}.toList();
                          _incomingInvite = null;
                        });
                        await DaskayServices.clearIncomingInvite(userTag);
                        _saveAll();
                      },
                    ),
                  ],
                ),
              ),

            if (_ambientMode)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF14141D),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: topColor, width: 1.5),
                ),
                child: Row(
                  children: [
                    Icon(Icons.hearing, color: topColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _ambientLive.isEmpty ? (isRu ? 'Слушаю окружение...' : 'Listening ambient...') : _ambientLive,
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () async {
                        setState(() {
                          _ambientMode = false;
                          _ambientLive = '';
                        });
                        await _speech.stop();
                      },
                    ),
                  ],
                ),
              ),

            if (_dragMode)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(color: topColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(14)),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(isRu ? 'Перетащи и измени размер' : 'Drag & resize buttons', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        Row(
                          children: [
                            TextButton(
                              onPressed: () => setState(() {
                                _enBtnPos = Offset.zero;
                                _ruBtnPos = Offset.zero;
                                _inputPos = Offset.zero;
                                _btnScale = 1.0;
                              }),
                              child: Text(isRu ? 'Сброс' : 'Reset'),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: topColor),
                              onPressed: () {
                                setState(() => _dragMode = false);
                                _saveAll();
                              },
                              child: const Text('OK'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Slider(
                      activeColor: topColor,
                      value: _btnScale,
                      min: 0.75,
                      max: 1.25,
                      onChanged: (v) => setState(() => _btnScale = v),
                    ),
                  ],
                ),
              ),

            Expanded(
              child: Transform.rotate(
                angle: _flipMode ? pi : 0,
                child: ListView.builder(
                  padding: EdgeInsets.fromLTRB(12, 6, 12, textOnlyMode ? 135 : 195),
                  itemCount: _messages.length,
                  itemBuilder: (_, i) {
                    final m = _messages[i];
                    final isMine = m.isEn == _manualIsEn;
                    final bubbleCol = m.isEn ? enBubble : ruBubble;
                    final isFav = _favorites.any((f) => f.id == m.id);
                    final showHint = _expandedHints.contains(m.id);

                    return Align(
                      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
                      child: GestureDetector(
                        onDoubleTap: () {
                          setState(() => m.reaction = (m.reaction == '❤️') ? null : '❤️');
                          _saveLists();
                        },
                        onLongPress: () => _showMessageActions(m),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          constraints: BoxConstraints(maxWidth: w * 0.8),
                          decoration: BoxDecoration(
                            color: m.type == 'sticker' ? Colors.transparent : bubbleCol,
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(cornerRadius),
                              topRight: Radius.circular(cornerRadius),
                              bottomLeft: Radius.circular(isMine ? cornerRadius : 4),
                              bottomRight: Radius.circular(isMine ? 4 : cornerRadius),
                            ),
                            border: m.type == 'sticker' ? null : Border.all(color: topColor.withValues(alpha: 0.22)),
                            boxShadow: m.type == 'sticker'
                                ? []
                                : [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 6, offset: const Offset(0, 2))],
                          ),
                          child: _buildMessageContent(m, isFav, showHint),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),

        if (_liveWords.isNotEmpty)
          Positioned(
            left: 16,
            right: 16,
            bottom: textOnlyMode ? 128 : 186,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: topColor, borderRadius: BorderRadius.circular(14)),
              child: Text(_liveWords, style: const TextStyle(color: Colors.white, fontSize: 13)),
            ),
          ),

        _positionedControl(
          pos: curInput,
          maxW: w - 24,
          maxH: h - 60,
          onMove: (o) => setState(() => _inputPos = o),
          child: SizedBox(
            width: w - 24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_replyTo != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: enBubble,
                      borderRadius: BorderRadius.circular(12),
                      border: Border(left: BorderSide(color: topColor, width: 4)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _replyTo!.trans,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: textColor, fontSize: 12),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => setState(() => _replyTo = null),
                          child: Icon(Icons.close, size: 16, color: topColor),
                        ),
                      ],
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: BoxDecoration(
                    color: enBubble,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: topColor.withValues(alpha: 0.3)),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 8)],
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => setState(() => _manualIsEn = !_manualIsEn),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(color: topColor, borderRadius: BorderRadius.circular(16)),
                          child: Text(
                            _manualIsEn ? 'EN' : 'RU',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.add_circle_outline, color: topColor, size: 22),
                        onPressed: _showAttachmentMenu,
                      ),
                      Expanded(
                        child: TextField(
                          controller: _inputCtrl,
                          style: TextStyle(color: textColor, fontSize: 14),
                          decoration: InputDecoration(
                            hintText: isRu ? 'Сообщение...' : 'Message...',
                            hintStyle: TextStyle(color: textColor.withValues(alpha: 0.45)),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                          onSubmitted: (v) {
                            _inputCtrl.clear();
                            _handleText(v, _manualIsEn);
                          },
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.send_rounded, color: topColor, size: 22),
                        onPressed: () {
                          final v = _inputCtrl.text;
                          _inputCtrl.clear();
                          _handleText(v, _manualIsEn);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        if (!textOnlyMode) ...[
          _positionedControl(
            pos: curEn,
            maxW: w / 2,
            maxH: h - 55,
            onMove: (o) => setState(() => _enBtnPos = o),
            child: SizedBox(
              width: w / 2 - 16,
              child: BouncyButton(
                color: (_isListening && _listeningEn) ? const Color(0xFF14141D) : topColor,
                radius: cornerRadius,
                padding: const EdgeInsets.symmetric(vertical: 11),
                onTap: () => _listen(true),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon((_isListening && _listeningEn) ? Icons.stop : Icons.mic, color: Colors.white, size: 18),
                    const SizedBox(width: 6),
                    Text(isRu ? 'Англ' : 'Eng', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ),
          _positionedControl(
            pos: curRu,
            maxW: w - 40,
            maxH: h - 55,
            onMove: (o) => setState(() => _ruBtnPos = o),
            child: SizedBox(
              width: w / 2 - 16,
              child: BouncyButton(
                color: (_isListening && !_listeningEn) ? const Color(0xFF14141D) : topColor.withValues(alpha: 0.85),
                radius: cornerRadius,
                padding: const EdgeInsets.symmetric(vertical: 11),
                onTap: () => _listen(false),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon((_isListening && !_listeningEn) ? Icons.stop : Icons.mic, color: Colors.white, size: 18),
                    const SizedBox(width: 6),
                    Text(isRu ? 'Русс' : 'Rus', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
  void _showMessageActions(ChatMessage m) {
    const emojis = ['❤️', '👍', '🔥', '😂', '😢'];
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: emojis.map((e) => GestureDetector(
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() => m.reaction = (m.reaction == e) ? null : e);
                      _saveLists();
                    },
                    child: Text(e, style: const TextStyle(fontSize: 28)),
                  )).toList(),
            ),
            const Divider(height: 20),
            ListTile(
              leading: Icon(Icons.reply, color: topColor),
              title: Text(isRu ? 'Ответить' : 'Reply'),
              onTap: () {
                Navigator.pop(ctx);
                setState(() => _replyTo = m);
              },
            ),
            ListTile(
              leading: Icon(Icons.fullscreen, color: topColor),
              title: Text(isRu ? 'Показать крупно собеседнику' : 'Show Full-Screen Card'),
              onTap: () {
                Navigator.pop(ctx);
                _showLargeCard(m.trans);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline, color: topColor),
              title: Text(isRu ? 'Удалить сообщение' : 'Delete Message'),
              onTap: () {
                Navigator.pop(ctx);
                setState(() => _messages.removeWhere((x) => x.id == m.id));
                _saveLists();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageContent(ChatMessage m, bool isFav, bool showHint) {
    if (m.type == 'sticker') {
      return Stack(
        alignment: Alignment.bottomRight,
        children: [
          AnimatedDaskaySprite.fromExtra(m.extra, size: 112),
          if (m.reaction != null)
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: enBubble, shape: BoxShape.circle),
              child: Text(m.reaction!, style: const TextStyle(fontSize: 14)),
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (m.replyToText != null)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: topColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border(left: BorderSide(color: topColor, width: 3)),
            ),
            child: Text(
              m.replyToText!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: textColor.withValues(alpha: 0.75), fontSize: 11),
            ),
          ),
        if (m.type == 'image' && m.extra != null && File(m.extra!).existsSync())
          GestureDetector(
            onTap: () => showDialog(
              context: context,
              builder: (_) => Dialog(child: Image.file(File(m.extra!))),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(File(m.extra!), height: 180, width: double.infinity, fit: BoxFit.cover),
            ),
          )
        else if (m.type == 'location' && m.extra != null)
          InkWell(
            onTap: () {
              final parts = m.extra!.split(',');
              if (parts.length == 2) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => InAppMapScreen(
                      lat: double.tryParse(parts[0]) ?? 55.75,
                      lng: double.tryParse(parts[1]) ?? 37.61,
                      topColor: topColor,
                    ),
                  ),
                );
              }
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.map, color: topColor),
                const SizedBox(width: 6),
                Text(isRu ? 'Открыть карту Daskay' : 'Open Daskay Map', style: TextStyle(color: topColor, fontWeight: FontWeight.bold)),
              ],
            ),
          )
        else ...[
          Text(
            translationFirst ? m.trans : m.orig,
            style: TextStyle(
              color: textColor.withValues(alpha: translationFirst ? 1.0 : 0.75),
              fontSize: translationFirst ? fontSize + 1 : fontSize - 2,
              fontWeight: translationFirst ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          if (m.type == 'text') ...[
            const SizedBox(height: 4),
            Text(
              translationFirst ? m.orig : m.trans,
              style: TextStyle(
                color: textColor.withValues(alpha: translationFirst ? 0.75 : 1.0),
                fontSize: translationFirst ? fontSize - 2 : fontSize + 1,
                fontWeight: translationFirst ? FontWeight.normal : FontWeight.bold,
              ),
            ),
          ],
        ],
        if (showHint && m.type == 'text')
          Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: topColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
            child: Text(DaskayServices.explainNuance(m.orig, m.trans, isRu), style: TextStyle(color: textColor, fontSize: 11)),
          ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (m.type == 'text') ...[
              GestureDetector(
                onTap: () => _speak(m.trans, !m.isEn),
                child: Icon(Icons.volume_up, size: 18, color: topColor),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => _speak(m.trans, !m.isEn, slow: true),
                child: Text('0.7x', style: TextStyle(color: topColor, fontWeight: FontWeight.bold, fontSize: 12)),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => setState(() {
                  if (isFav) {
                    _expandedHints.remove(m.id);
                  } else if (_expandedHints.contains(m.id)) {
                    _expandedHints.remove(m.id);
                  } else {
                    _expandedHints.add(m.id);
                  }
                }),
                child: Icon(Icons.lightbulb_outline, size: 17, color: topColor),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () {
                  setState(() {
                    if (isFav) {
                      _favorites.removeWhere((f) => f.id == m.id);
                    } else {
                      _favorites.add(m);
                    }
                  });
                  _saveLists();
                },
                child: Icon(isFav ? Icons.star : Icons.star_border, size: 18, color: topColor),
              ),
            ],
            if (m.reaction != null) ...[
              const SizedBox(width: 8),
              Text(m.reaction!, style: const TextStyle(fontSize: 14)),
            ],
          ],
        ),
      ],
    );
  }
  Widget _buildOnboardingScreen() {
    final nameCtrl = TextEditingController(text: userName == 'Daskay User' ? '' : userName);
    final tagCtrl = TextEditingController();
    final keyCtrl = TextEditingController();
    bool agreed = false;
    bool searchVis = true;
    int selPreset = 4;
    String err = '';

    return StatefulBuilder(
      builder: (ctx, setLocal) => Scaffold(
        backgroundColor: const Color(0xFF0F0E17),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Daskay ID', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: true, label: Text('RU')),
                        ButtonSegment(value: false, label: Text('EN')),
                      ],
                      selected: {isRu},
                      onSelectionChanged: (s) {
                        setState(() {
                          isRu = s.first;
                          _manualIsEn = !isRu;
                        });
                        setLocal(() {});
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  isRu
                      ? 'Создайте профиль для общения без языковых границ'
                      : 'Create your profile to chat without language barriers',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 16),
                Center(child: DaskayMascotAvatar(presetIndex: selPreset, radius: 44)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 54,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(6, (idx) => GestureDetector(
                          onTap: () => setLocal(() => selPreset = idx),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: DaskayMascotAvatar(presetIndex: idx, radius: selPreset == idx ? 24 : 20),
                          ),
                        )),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: isRu ? 'Ваше имя' : 'Your Name',
                    labelStyle: const TextStyle(color: Colors.white60),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Colors.white24)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: topColor)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: tagCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: isRu ? 'Уникальный @username' : 'Unique @username',
                    labelStyle: const TextStyle(color: Colors.white60),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Colors.white24)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: topColor)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: keyCtrl,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: isRu ? 'Секретный ключ (для защиты ника)' : 'Secret Key (protects your @tag)',
                    labelStyle: const TextStyle(color: Colors.white60),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Colors.white24)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: topColor)),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: topColor,
                  title: Text(isRu ? 'Разрешить находить меня по @username' : 'Allow finding me by @username', style: const TextStyle(color: Colors.white, fontSize: 13)),
                  value: searchVis,
                  onChanged: (v) => setLocal(() => searchVis = v),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: topColor,
                  value: agreed,
                  onChanged: (v) => setLocal(() => agreed = v == true),
                  title: Text(
                    isRu ? 'Мне 16+ лет, принимаю Правила и Политику Daskay' : 'I am 16+, I accept Daskay Terms & Privacy Policy',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
                if (err.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(err, style: const TextStyle(color: Colors.amber, fontSize: 12)),
                  ),
                BouncyButton(
                  color: topColor,
                  radius: 16,
                  onTap: () async {
                    if (!agreed) {
                      setLocal(() => err = isRu ? 'Подтвердите согласие с правилами' : 'Please accept the terms');
                      return;
                    }
                    final clean = DaskayServices.cleanTag(tagCtrl.text.isEmpty ? 'daskay_${Random().nextInt(999)}' : tagCtrl.text);
                    final nm = nameCtrl.text.trim().isEmpty ? 'Daskay User' : nameCtrl.text.trim();
                    final card = DaskayUserCard(
                      tag: clean,
                      name: nm,
                      status: isRu ? '🟢 В сети' : '🟢 Online',
                      isEn: !isRu,
                      avatarPreset: selPreset,
                      rank: _rankTitle,
                    );
                    final res = await DaskayServices.registerOrLoginUser(
                      card: card,
                      secretKey: keyCtrl.text.trim(),
                      visibleInSearch: searchVis,
                    );
                    if (res == 'TAKEN') {
                      setLocal(() => err = isRu ? 'Этот @username занят другим ключом' : 'This @username is taken by another key');
                      return;
                    }
                    setState(() {
                      userName = nm;
                      userTag = clean;
                      avatarPreset = selPreset;
                      visibleInSearch = searchVis;
                      _onboardingDone = true;
                    });
                    await _saveAll();
                  },
                  child: Center(
                    child: Text(isRu ? 'Войти в Daskay' : 'Enter Daskay', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() => _onboardingDone = true);
                    _saveAll();
                  },
                  child: Text(isRu ? 'Продолжить как Гость' : 'Continue as Guest', style: const TextStyle(color: Colors.white54)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_onboardingDone) return _buildOnboardingScreen();

    if (!_unlocked && _pinCode.isNotEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFF0F0E17),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DaskayMascotAvatar(presetIndex: avatarPreset, tintIndex: avatarTint, radius: 42),
                const SizedBox(height: 16),
                Text(isRu ? 'Введите PIN-код Daskay' : 'Enter Daskay PIN', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                TextField(
                  controller: _pinEnterCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 24, letterSpacing: 8),
                  onChanged: (v) {
                    if (v == _pinCode) {
                      _pinEnterCtrl.clear();
                      setState(() => _unlocked = true);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    final size = MediaQuery.of(context).size;
    final dark = bgColor.computeLuminance() < 0.4;

    final pages = [
    final pages = [
      _buildChatPage(size.width, size.height - 90, dark),
      CallsTab(
        topColor: topColor,
        cornerRadius: cornerRadius,
        roomCode: _roomCode,
        iAmEnglishSide: _iAmEnglishSide,
        peerStatus: _peerStatus,
        callHistory: _callHistory,
        recentContacts: recentContacts,
        blockedTags: blockedTags,
        myTag: userTag,
        myName: userName,
        isRu: isRu,
        onJoinRoom: _startRoomSync,
        onLeaveRoom: () {
          _syncTimer?.cancel();
          setState(() {
            _roomCode = null;
            _peerStatus = isRu ? 'Офлайн' : 'Offline';
            _status = isRu ? 'Онлайн • Готов' : 'Online • Ready';
          });
        },
        onAddCall: (rec) {
          setState(() => _callHistory.add(rec));
          _saveLists();
        },
        onSaveContact: (u) {
          setState(() {
            recentContacts.removeWhere((x) => x.tag == u.tag);
            recentContacts.insert(0, u);
          });
          _saveAll();
        },
      ),
      DictTab(
        topColor: topColor,
        cornerRadius: cornerRadius,
        favorites: _favorites,
        notes: _notes,
        totalMessages: _messages.length,
        totalWords: _totalWords,
        totalCalls: _callHistory.length,
        isRu: isRu,
        onSpeak: (t, en) => _speak(t, en),
        onRemoveFavorite: (id) {
          setState(() => _favorites.removeWhere((f) => f.id == id));
          _saveLists();
        },
        onTogglePin: (id) {
          setState(() {
            final idx = _favorites.indexWhere((f) => f.id == id);
            if (idx >= 0) _favorites[idx].pinned = !_favorites[idx].pinned;
          });
          _saveLists();
        },
        onSaveNotes: (txt) {
          _notes = txt;
          _saveAll();
        },
      ),
      RewardsTab(
        topColor: topColor,
        cornerRadius: cornerRadius,
        totalMessages: _messages.length,
        totalCalls: _callHistory.length,
        totalFavorites: _favorites.length,
        isRu: isRu,
        ownedPacks: ownedPacks,
        onClaimPack: (pid) {
          setState(() => ownedPacks = {...ownedPacks, pid}.toList());
          _saveAll();
        },
      ),
      SettingsTab(
        bgColor: bgColor,
        enBubble: enBubble,
        ruBubble: ruBubble,
        topColor: topColor,
        textColor: textColor,
        wallpaperPath: wallpaperPath,
        wallpaperPattern: wallpaperPattern,
        cornerRadius: cornerRadius,
        fontSize: fontSize,
        cardStyle: cardStyle,
        translationFirst: translationFirst,
        doNotDisturb: doNotDisturb,
        textOnlyMode: textOnlyMode,
        isRu: isRu,
        pinCode: _pinCode,
        userName: userName,
        userTag: userTag,
        userStatus: userStatus,
        avatarPath: avatarPath,
        avatarPreset: avatarPreset,
        avatarTint: avatarTint,
        visibleInSearch: visibleInSearch,
        blockedTags: blockedTags,
        customThemes: customThemes,
        rankTitle: _rankTitle,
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
            bgColor = bg;
            enBubble = en;
            ruBubble = ru;
            topColor = top;
            textColor = txt;
          });
          _saveAll();
        },
        onWallpaperChanged: (path, pat) {
          setState(() {
            wallpaperPath = path;
            wallpaperPattern = pat;
          });
          _saveAll();
        },
        onStyleChanged: (rad, fnt, st, trFirst) {
          setState(() {
            cornerRadius = rad;
            fontSize = fnt;
            cardStyle = st;
            translationFirst = trFirst;
          });
          _saveAll();
        },
        onPrivacyChanged: (dnd, txtOnly, pin, ruLang) {
          setState(() {
            doNotDisturb = dnd;
            textOnlyMode = txtOnly;
            _pinCode = pin;
            isRu = ruLang;
          });
          _saveAll();
        },
        onProfileChanged: (nm, tg, st, av, pr, tn) async {
          final clean = DaskayServices.cleanTag(tg);
          setState(() {
            userName = nm;
            userTag = clean;
            userStatus = st;
            avatarPath = av;
            avatarPreset = pr;
            avatarTint = tn;
          });
          await _saveAll();
          await DaskayServices.registerOrLoginUser(
            card: DaskayUserCard(tag: clean, name: nm, status: st, isEn: !isRu, avatarPreset: pr, avatarTint: tn, rank: _rankTitle),
            secretKey: _pinCode,
            visibleInSearch: visibleInSearch,
          );
        },
        onSocialPrivacyChanged: (vis, blk) {
          setState(() {
            visibleInSearch = vis;
            blockedTags = blk;
          });
          _saveAll();
        },
        onCustomThemesChanged: (list) {
          setState(() => customThemes = list);
          _saveAll();
        },
        onVoicesChanged: (enV, ruV, enR, ruR) {
          setState(() {
            _selectedEnVoice = enV;
            _selectedRuVoice = ruV;
            _enRate = enR;
            _ruRate = ruR;
          });
          _saveAll();
        },
        onLocalVoiceChanged: (nm, pitch, rate, use) {
          setState(() {
            _localVoiceName = nm;
            _localVoicePitch = pitch;
            _localVoiceRate = rate;
            _useLocalVoice = use;
          });
          _saveAll();
        },
        onDownloadOffline: _downloadOfflineModels,
        onStartDragMode: () => setState(() {
          _tabIndex = 0;
          _dragMode = true;
        }),
        onExportBackup: () {
          final text = _messages.map((m) => '[${m.isEn ? "EN" : "RU"}] ${m.orig} -> ${m.trans}').join('\n');
          Share.share(text.isEmpty ? 'Daskay chat history is empty' : text);
        },
        onResetAll: _resetAllSettings,
      ),
    ];
    return Scaffold(
      backgroundColor: bgColor,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: topColor,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: topColor.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => setState(() => _tabIndex = 4),
                        child: DaskayMascotAvatar(
                          filePath: avatarPath,
                          presetIndex: _ambientMode ? 3 : (doNotDisturb ? 2 : avatarPreset),
                          tintIndex: avatarTint,
                          radius: 18,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _roomCode == null ? '$userName ($userTag)' : '${isRu ? "Комната" : "Room"} $_roomCode',
                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              _roomCode == null ? '$userStatus • $_status' : _status,
                              style: const TextStyle(color: Colors.white70, fontSize: 11),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.music_note, color: _playerVisible ? Colors.white : Colors.white70, size: 19),
                        tooltip: 'Daskay Sound Deck',
                        onPressed: () => setState(() {
                          _playerVisible = !_playerVisible;
                          _playerMinimized = false;
                        }),
                      ),
                      IconButton(
                        icon: Icon(Icons.timer, color: _ephemeralSec > 0 ? Colors.white : Colors.white70, size: 19),
                        tooltip: isRu ? 'Секретный таймер' : 'Self-destruct timer',
                        onPressed: () {
                          setState(() => _ephemeralSec = (_ephemeralSec == 0) ? 30 : (_ephemeralSec == 30 ? 60 : 0));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 1),
                              content: Text(_ephemeralSec == 0
                                  ? (isRu ? 'Автоудаление выкл' : 'Auto-delete off')
                                  : (isRu ? 'Автоудаление через $_ephemeralSec сек' : 'Auto-delete in $_ephemeralSec sec')),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: Icon(Icons.screen_rotation, color: _flipMode ? Colors.white : Colors.white70, size: 19),
                        tooltip: isRu ? 'Переворот 180°' : 'Flip 180°',
                        onPressed: () => setState(() => _flipMode = !_flipMode),
                      ),
                      IconButton(
                        icon: Icon(_ambientMode ? Icons.hearing : Icons.hearing_disabled, color: _ambientMode ? Colors.white : Colors.white70, size: 19),
                        onPressed: () {
                          setState(() {
                            _ambientMode = !_ambientMode;
                            _ambientLive = '';
                          });
                          if (_ambientMode) {
                            _runAmbientCycle();
                          } else {
                            _speech.stop();
                          }
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(child: pages[_tabIndex]),
              ],
            ),
          ),

          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF14141D),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: topColor.withValues(alpha: 0.45), width: 1.5),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.28), blurRadius: 14, offset: const Offset(0, 6))],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _navPill(0, Icons.chat_bubble_rounded, isRu ? 'Чат' : 'Chat'),
                  _navPill(1, Icons.alternate_email_rounded, isRu ? 'Связь' : 'Bridge'),
                  _navPill(2, Icons.bookmark_rounded, isRu ? 'Словарь' : 'Dict'),
                  _navPill(3, Icons.storefront_rounded, isRu ? 'Стикеры' : 'Stickers'),
                  _navPill(4, Icons.tune_rounded, isRu ? 'Профиль' : 'Profile'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navPill(int idx, IconData icon, String label) {
    final sel = _tabIndex == idx;
    return GestureDetector(
      onTap: () => setState(() => _tabIndex = idx),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(horizontal: sel ? 12 : 10, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? topColor : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(icon, color: sel ? Colors.white : Colors.white60, size: 20),
            if (sel) ...[
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ],
        ),
      ),
    );
  }
}
