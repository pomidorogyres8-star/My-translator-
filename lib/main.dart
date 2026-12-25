import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:file_picker/file_picker.dart';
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
    home: DuskayApp(),
  ));
}

class DuskayApp extends StatefulWidget {
  const DuskayApp({super.key});

  @override
  State<DuskayApp> createState() => _DuskayAppState();
}

class _DuskayAppState extends State<DuskayApp> {
  int _tabIndex = 0;
  bool _unlocked = true;
  String _pinCode = '';
  final TextEditingController _pinEnterCtrl = TextEditingController();

  bool isRu = true;
  String userName = 'Duskay User';
  String userTag = '@duskay';
  String? avatarPath;

  Color bgColor = const Color(0xFFE7EBF0);
  Color enBubble = const Color(0xFFFFFFFF);
  Color ruBubble = const Color(0xFFEEFFDE);
  Color topColor = const Color(0xFF517DA2);
  Color textColor = const Color(0xFF111827);
  String? wallpaperPath;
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

  bool _dragMode = false;
  Offset _enBtnPos = Offset.zero;
  Offset _ruBtnPos = Offset.zero;
  Offset _inputPos = Offset.zero;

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
  bool _manualIsEn = true;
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
  final Set<String> _seenIds = {};

  @override
  void initState() {
    super.initState();
    _loadAll();
    _prewarmSpeech();
    _initVoices();
    _checkOfflineModels();
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _enToRuOffline.close();
    _ruToEnOffline.close();
    super.dispose();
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
      isRu = p.getBool('isRu') ?? true;
      userName = p.getString('userName') ?? 'Duskay User';
      userTag = p.getString('userTag') ?? '@duskay';
      avatarPath = p.getString('avatarPath');
      wallpaperPath = p.getString('wallpaperPath');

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
    });
  }
  Future<void> _saveAll() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('isRu', isRu);
    await p.setString('userName', userName);
    await p.setString('userTag', userTag);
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
    await p.setDouble('enDx', _enBtnPos.dx);
    await p.setDouble('enDy', _enBtnPos.dy);
    await p.setDouble('ruDx', _ruBtnPos.dx);
    await p.setDouble('ruDy', _ruBtnPos.dy);
    await p.setDouble('inDx', _inputPos.dx);
    await p.setDouble('inDy', _inputPos.dy);
  }

  Future<void> _saveLists() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('chatHistory', jsonEncode(_messages.map((m) => m.toJson()).toList()));
    await p.setString('favorites', jsonEncode(_favorites.map((m) => m.toJson()).toList()));
    await p.setString('callHistory', jsonEncode(_callHistory.map((c) => c.toJson()).toList()));
  }

  Future<void> _resetAllSettings() async {
    final p = await SharedPreferences.getInstance();
    await p.clear();
    setState(() {
      isRu = true;
      userName = 'Duskay User';
      userTag = '@duskay';
      avatarPath = null;
      wallpaperPath = null;
      bgColor = const Color(0xFFE7EBF0);
      enBubble = const Color(0xFFFFFFFF);
      ruBubble = const Color(0xFFEEFFDE);
      topColor = const Color(0xFF517DA2);
      textColor = const Color(0xFF111827);
      cornerRadius = 18.0;
      fontSize = 16.0;
      cardStyle = 0;
      translationFirst = false;
      doNotDisturb = false;
      textOnlyMode = false;
      translateMode = 0;
      translateEngine = 0;
      _pinCode = '';
      _useLocalVoice = false;
      _localVoiceName = null;
      _enBtnPos = Offset.zero;
      _ruBtnPos = Offset.zero;
      _inputPos = Offset.zero;
      _messages.clear();
      _favorites.clear();
      _callHistory.clear();
      _seenIds.clear();
    });
  }
  Future<void> _initVoices() async {
    const enNames = ['Alex (США)', 'Emma (Британия)', 'Liam (Диктор)', 'Sophia (Мягкий)', 'Noah (Чёткий)', 'Olivia (Студия)'];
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
      setState(() {
        _enVoices = enList;
        _ruVoices = ruList;
      });
    }
  }

  Future<void> _checkOfflineModels() async {
    final hasEn = await _modelManager.isModelDownloaded(TranslateLanguage.english.bcpCode);
    final hasRu = await _modelManager.isModelDownloaded(TranslateLanguage.russian.bcpCode);
    setState(() => _offlineDownloaded = hasEn && hasRu);
  }

  Future<void> _downloadOfflineModels() async {
    if (_offlineDownloaded || _isDownloadingOffline) return;
    setState(() {
      _isDownloadingOffline = true;
      _status = isRu ? 'Скачиваю офлайн-базу (~60 МБ)...' : 'Downloading offline (~60 MB)...';
    });
    try {
      await _modelManager.downloadModel(TranslateLanguage.english.bcpCode, isWifiRequired: false);
      await _modelManager.downloadModel(TranslateLanguage.russian.bcpCode, isWifiRequired: false);
      await _checkOfflineModels();
      setState(() => _status = isRu ? 'Офлайн-база готова ✔' : 'Offline ready ✔');
    } catch (e) {
      setState(() => _status = '${isRu ? "Ошибка скачивания" : "Download error"}: $e');
    } finally {
      setState(() => _isDownloadingOffline = false);
    }
  }

  Future<String> _smartTranslate(String text, bool fromEn) async {
    final prepared = DuskayServices.applyStylePreprocess(text, translateMode);
    if (prepared.isEmpty) return text;
    final sl = fromEn ? 'en' : 'ru';
    final tl = fromEn ? 'ru' : 'en';

    if (translateEngine == 0) {
      final g = await DuskayServices.translateGoogle(prepared, sl, tl);
      if (g != null && g.isNotEmpty) return DuskayServices.applyStylePostprocess(g, translateMode, !fromEn);
    } else if (translateEngine == 1) {
      final m = await DuskayServices.translateMyMemory(prepared, sl, tl);
      if (m != null && m.isNotEmpty) return DuskayServices.applyStylePostprocess(m, translateMode, !fromEn);
    }

    if (_offlineDownloaded) {
      final off = fromEn
          ? await _enToRuOffline.translateText(prepared)
          : await _ruToEnOffline.translateText(prepared);
      return DuskayServices.applyStylePostprocess(off, translateMode, !fromEn);
    }

    final fallback = await DuskayServices.translateGoogle(prepared, sl, tl);
    return fallback ?? (isRu ? 'Нет сети (скачайте офлайн-базу)' : 'No internet');
  }
  Future<void> _speak(String text, bool speakEn, {bool slow = false}) async {
    if (doNotDisturb && !slow) return;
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
  }

  void _startRoomSync(String code, bool isEnglishSide) {
    _syncTimer?.cancel();
    setState(() {
      _roomCode = code;
      _iAmEnglishSide = isEnglishSide;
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
    final msg = ChatMessage(id: id, orig: text, trans: translated, isEn: isEn, type: type, extra: extra);

    final wordsCount = text.trim().split(RegExp(r'\s+')).length;
    setState(() {
      _messages.add(msg);
      _totalWords += wordsCount;
      _status = _roomCode != null ? '${isRu ? "Комната" : "Room"} $_roomCode' : (isRu ? 'Онлайн • Готов' : 'Online • Ready');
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
          if (mounted) setState(() => _ambientLive = '${res.recognizedWords}\n→ $tr');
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
      _status = isEn ? (isRu ? 'Слушаю английский...' : 'Listening EN...') : (isRu ? 'Слушаю русский...' : 'Listening RU...');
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
              Text(isRu ? 'Стикеры Lil Duskydemise 🪽' : 'Lil Duskydemise Stickers 🪽', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 10),
              SizedBox(
                height: 82,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: duskydemiseStickers.map((st) {
                    bool unlocked = true;
                    if (st.id == 'prem_seraph') unlocked = _messages.length >= 20;
                    if (st.id == 'prem_voice') unlocked = _callHistory.isNotEmpty;
                    if (st.id == 'prem_scholar') unlocked = _favorites.length >= 5;

                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: GestureDetector(
                        onTap: () {
                          if (!unlocked) {
                            Navigator.pop(ctx);
                            setState(() => _tabIndex = 3);
                            return;
                          }
                          Navigator.pop(ctx);
                          _handleText('${st.badge} ${st.title}', _manualIsEn, type: 'sticker');
                        },
                        child: LilAngelStickerCard(item: st, unlocked: unlocked, size: 76),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const Divider(),
              ListTile(
                leading: Icon(Icons.photo_library, color: topColor),
                title: Text(isRu ? 'Галерея / Файлы / Аудио' : 'Gallery / Files / Audio'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final res = await FilePicker.platform.pickFiles(type: FileType.any);
                  if (res != null && res.files.single.name.isNotEmpty) {
                    _handleText('📎 ${res.files.single.name}', _manualIsEn, type: 'file', extra: res.files.single.path);
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.location_on, color: Colors.red),
                title: Text(isRu ? 'Геолокация на карте (внутри Duskay)' : 'In-App Location Map'),
                onTap: () async {
                  Navigator.pop(ctx);
                  setState(() => _status = isRu ? 'Определяю координаты...' : 'Getting location...');
                  final coords = await DuskayServices.getCoordinates();
                  setState(() => _status = isRu ? 'Онлайн • Готов' : 'Online • Ready');
                  if (coords != null) {
                    _handleText(isRu ? '📍 Моя геолокация' : '📍 My Location', _manualIsEn, type: 'location', extra: coords);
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

  Widget _positionedControl({
    required Widget child,
    required Offset pos,
    required double maxW,
    required double maxH,
    required Function(Offset) onMove,
  }) {
    return Positioned(
      left: pos.dx.clamp(8.0, maxW),
      top: pos.dy.clamp(90.0, maxH),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanUpdate: _dragMode
            ? (d) {
                onMove(Offset(
                  (pos.dx + d.delta.dx).clamp(8.0, maxW),
                  (pos.dy + d.delta.dy).clamp(90.0, maxH),
                ));
              }
            : null,
        child: Container(
          decoration: _dragMode
              ? BoxDecoration(
                  border: Border.all(color: Colors.amber, width: 2.5),
                  borderRadius: BorderRadius.circular(cornerRadius + 4),
                  color: Colors.amber.withValues(alpha: 0.15),
                )
              : null,
          child: AbsorbPointer(absorbing: _dragMode, child: child),
        ),
      ),
    );
  }
  Widget _buildChatPage(double w, double h, bool dark) {
    final modeNames = isRu
        ? ['1. Разговорный', '2. Дружеский', '3. Деловой', '4. Краткий', '5. Дословный']
        : ['1. Casual', '2. Friendly', '3. Formal', '4. Brief', '5. Literal'];
    final engines = ['Google AI', 'MyMemory', isRu ? 'Офлайн' : 'Offline'];

    final defInput = Offset(12, h - (textOnlyMode ? 72 : 136));
    final defEn = Offset(12, h - 68);
    final defRu = Offset(w / 2 + 5, h - 68);

    final curInput = (_inputPos == Offset.zero) ? defInput : _inputPos;
    final curEn = (_enBtnPos == Offset.zero) ? defEn : _enBtnPos;
    final curRu = (_ruBtnPos == Offset.zero) ? defRu : _ruBtnPos;

    return Stack(
      children: [
        if (wallpaperPath != null && File(wallpaperPath!).existsSync())
          Positioned.fill(
            child: Image.file(File(wallpaperPath!), fit: BoxFit.cover),
          ),

        Column(
          children: [
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.bolt, size: 16),
                    label: Text(engines[translateEngine], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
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
                        label: Text(modeNames[i], style: TextStyle(fontSize: 12, color: sel ? Colors.white : null)),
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

            if (_ambientMode)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.amber, width: 1.5),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.hearing, color: Colors.amber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _ambientLive.isEmpty ? (isRu ? 'Слушаю окружение / динамик...' : 'Listening to ambient audio...') : _ambientLive,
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
                decoration: BoxDecoration(color: Colors.amber.shade100, borderRadius: BorderRadius.circular(14)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(isRu ? 'Тяни кнопки пальцем ✥' : 'Drag buttons ✥', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black87)),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _enBtnPos = Offset.zero;
                              _ruBtnPos = Offset.zero;
                              _inputPos = Offset.zero;
                            });
                            _saveAll();
                          },
                          child: Text(isRu ? 'Сброс' : 'Reset'),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            setState(() => _dragMode = false);
                            _saveAll();
                          },
                          child: Text(isRu ? 'Готово' : 'Done'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

            if (_liveWords.isNotEmpty)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: topColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                child: Text('🎙 $_liveWords', style: TextStyle(fontStyle: FontStyle.italic, color: textColor)),
              ),

            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 165),
                itemCount: _messages.length,
                itemBuilder: (ctx, i) {
                  final m = _messages[i];
                  final baseCard = m.isEn ? enBubble : ruBubble;
                  final isFav = _favorites.any((f) => f.id == m.id);

                  BoxDecoration cardDeco;
                  if (cardStyle == 1) {
                    cardDeco = BoxDecoration(
                      color: baseCard.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(cornerRadius),
                      border: Border.all(color: baseCard, width: 1.5),
                    );
                  } else if (cardStyle == 2) {
                    cardDeco = BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(cornerRadius),
                      border: Border.all(color: topColor, width: 2.2),
                      boxShadow: [BoxShadow(color: topColor.withValues(alpha: 0.35), blurRadius: 8)],
                    );
                  } else if (cardStyle == 3) {
                    cardDeco = BoxDecoration(
                      gradient: LinearGradient(colors: [baseCard, topColor.withValues(alpha: 0.35)]),
                      borderRadius: BorderRadius.circular(cornerRadius),
                    );
                  } else if (cardStyle == 4) {
                    cardDeco = BoxDecoration(
                      color: baseCard.withValues(alpha: 0.85),
                      border: Border(left: BorderSide(color: topColor, width: 5)),
                    );
                  } else {
                    cardDeco = BoxDecoration(
                      color: baseCard,
                      borderRadius: BorderRadius.circular(cornerRadius),
                      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                    );
                  }

                  final topText = translationFirst ? m.trans : m.orig;
                  final bottomText = translationFirst ? m.orig : m.trans;

                  return Align(
                    alignment: m.isEn ? Alignment.centerLeft : Alignment.centerRight,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      constraints: BoxConstraints(maxWidth: w * 0.84),
                      decoration: cardDeco,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (m.type == 'sticker')
                            Text(m.orig, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold))
                          else ...[
                            Text(
                              topText,
                              style: TextStyle(
                                fontSize: translationFirst ? fontSize : fontSize - 3,
                                fontWeight: translationFirst ? FontWeight.bold : FontWeight.normal,
                                color: textColor,
                              ),
                            ),
                            if (m.type == 'text') ...[
                              const SizedBox(height: 4),
                              Text(
                                bottomText,
                                style: TextStyle(
                                  fontSize: translationFirst ? fontSize - 3 : fontSize,
                                  fontWeight: translationFirst ? FontWeight.normal : FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                            ],
                          ],
                          if (m.type == 'location' && m.extra != null)
                            TextButton.icon(
                              icon: const Icon(Icons.map, color: Colors.red),
                              label: Text(isRu ? 'Открыть карту внутри Duskay' : 'Open In-App Map'),
                              onPressed: () {
                                final parts = m.extra!.split(',');
                                if (parts.length == 2) {
                                  final lat = double.tryParse(parts[0]) ?? 0;
                                  final lng = double.tryParse(parts[1]) ?? 0;
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => InAppMapScreen(lat: lat, lng: lng, topColor: topColor)),
                                  );
                                }
                              },
                            ),
                          if (m.type == 'text')
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(Icons.volume_up, size: 20, color: textColor),
                                  onPressed: () => _speak(m.trans, !m.isEn),
                                ),
                                IconButton(
                                  icon: Text('0.7x', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: textColor)),
                                  onPressed: () => _speak(m.trans, !m.isEn, slow: true),
                                ),
                                IconButton(
                                  icon: Icon(isFav ? Icons.star : Icons.star_border, size: 20, color: isFav ? Colors.amber : textColor),
                                  onPressed: () {
                                    setState(() {
                                      if (isFav) {
                                        _favorites.removeWhere((f) => f.id == m.id);
                                      } else {
                                        _favorites.add(m);
                                      }
                                    });
                                    _saveLists();
                                  },
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        _positionedControl(
          pos: curInput,
          maxW: 24.0,
          maxH: h - 65,
          onMove: (o) => setState(() => _inputPos = o),
          child: Container(
            width: w - 24,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: dark ? Colors.grey.shade900 : Colors.white,
              borderRadius: BorderRadius.circular(cornerRadius + 4),
              boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
            ),
            child: Row(
              children: [
                BouncyButton(
                  color: topColor,
                  radius: cornerRadius,
                  onTap: () => setState(() => _manualIsEn = !_manualIsEn),
                  child: Text(_manualIsEn ? 'EN' : 'RU', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
                IconButton(
                  icon: Icon(Icons.add_circle_outline, color: topColor),
                  onPressed: _showAttachmentMenu,
                ),
                Expanded(
                  child: TextField(
                    controller: _inputCtrl,
                    style: TextStyle(color: dark ? Colors.white : Colors.black),
                    decoration: InputDecoration(hintText: isRu ? 'Написать...' : 'Type...', isDense: true, border: InputBorder.none),
                  ),
                ),
                BouncyButton(
                  color: topColor,
                  radius: cornerRadius,
                  onTap: () {
                    _handleText(_inputCtrl.text, _manualIsEn);
                    _inputCtrl.clear();
                  },
                  child: const Icon(Icons.send, color: Colors.white, size: 20),
                ),
              ],
            ),
          ),
        ),
        if (!textOnlyMode) ...[
          _positionedControl(
            pos: curEn,
            maxW: w - (w / 2 - 17),
            maxH: h - 60,
            onMove: (o) => setState(() => _enBtnPos = o),
            child: SizedBox(
              width: w / 2 - 17,
              child: BouncyButton(
                color: (_isListening && _listeningEn) ? Colors.red : const Color(0xFF0284C7),
                radius: cornerRadius,
                onTap: () => _listen(true),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.mic, color: Colors.white),
                    SizedBox(width: 6),
                    Text('Англ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ),
          _positionedControl(
            pos: curRu,
            maxW: w - (w / 2 - 17),
            maxH: h - 60,
            onMove: (o) => setState(() => _ruBtnPos = o),
            child: SizedBox(
              width: w / 2 - 17,
              child: BouncyButton(
                color: (_isListening && !_listeningEn) ? Colors.red : const Color(0xFF16A34A),
                radius: cornerRadius,
                onTap: () => _listen(false),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.mic, color: Colors.white),
                    SizedBox(width: 6),
                    Text('Русс', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = bgColor.computeLuminance() < 0.4;

    if (!_unlocked && _pinCode.isNotEmpty) {
      return Scaffold(
        backgroundColor: bgColor,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock, size: 54, color: topColor),
                const SizedBox(height: 12),
                Text(isRu ? 'Введите PIN-код Duskay' : 'Enter Duskay PIN', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                TextField(
                  controller: _pinEnterCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                BouncyButton(
                  color: topColor,
                  radius: cornerRadius,
                  onTap: () {
                    if (_pinEnterCtrl.text.trim() == _pinCode) {
                      setState(() => _unlocked = true);
                    }
                  },
                  child: Text(isRu ? 'Войти' : 'Unlock', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final sz = MediaQuery.of(context).size;
    final pad = MediaQuery.of(context).padding;
    final bodyH = sz.height - pad.top - pad.bottom - 125;

    final pages = [
      _buildChatPage(sz.width, bodyH, dark),
      CallsTab(
        topColor: topColor,
        cornerRadius: cornerRadius,
        roomCode: _roomCode,
        iAmEnglishSide: _iAmEnglishSide,
        peerStatus: _peerStatus,
        callHistory: _callHistory,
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
      ),
      DictTab(
        topColor: topColor,
        cornerRadius: cornerRadius,
        favorites: _favorites,
        notes: _notes,
        totalMessages: _messages.length,
        totalWords: _totalWords,
        totalCalls: _callHistory.length,
        onSpeak: (t, en) => _speak(t, en),
        onRemoveFavorite: (id) {
          setState(() => _favorites.removeWhere((f) => f.id == id));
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
      ),
      SettingsTab(
        bgColor: bgColor,
        enBubble: enBubble,
        ruBubble: ruBubble,
        topColor: topColor,
        textColor: textColor,
        wallpaperPath: wallpaperPath,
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
        avatarPath: avatarPath,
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
        onWallpaperChanged: (p) {
          setState(() => wallpaperPath = p);
          _saveAll();
        },
        onStyleChanged: (rad, fnt, st, tf) {
          setState(() {
            cornerRadius = rad;
            fontSize = fnt;
            cardStyle = st;
            translationFirst = tf;
          });
          _saveAll();
        },
        onPrivacyChanged: (dnd, to, pin, ruLang) {
          setState(() {
            doNotDisturb = dnd;
            textOnlyMode = to;
            _pinCode = pin;
            isRu = ruLang;
          });
          _saveAll();
        },
        onProfileChanged: (nm, tg, av) {
          setState(() {
            userName = nm;
            userTag = tg;
            avatarPath = av;
          });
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
          Share.share(text.isEmpty ? 'История чата Duskay пуста' : text);
        },
        onResetAll: _resetAllSettings,
      ),
    ];

    return Scaffold(
      backgroundColor: bgColor,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: topColor,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: topColor.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: Colors.white24,
                    backgroundImage: (avatarPath != null && File(avatarPath!).existsSync()) ? FileImage(File(avatarPath!)) : null,
                    child: (avatarPath == null || !File(avatarPath!).existsSync()) ? const Icon(Icons.graphic_eq, color: Colors.white, size: 18) : null,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_roomCode == null ? '$userName ($userTag)' : '${isRu ? "Комната" : "Room"} $_roomCode', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                        Text(_status, style: const TextStyle(color: Colors.white70, fontSize: 11), overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(_ambientMode ? Icons.hearing : Icons.hearing_disabled, color: _ambientMode ? Colors.amber : Colors.white70, size: 20),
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
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tabIndex,
        onTap: (i) => setState(() => _tabIndex = i),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: topColor,
        selectedFontSize: 11,
        unselectedFontSize: 10,
        items: [
          BottomNavigationBarItem(icon: const Icon(Icons.chat_bubble), label: isRu ? 'Чат' : 'Chat'),
          BottomNavigationBarItem(icon: const Icon(Icons.call), label: isRu ? 'Звонки' : 'Calls'),
          BottomNavigationBarItem(icon: const Icon(Icons.book), label: isRu ? 'Словарь' : 'Dict'),
          BottomNavigationBarItem(icon: const Icon(Icons.emoji_events), label: isRu ? 'Награды' : 'Quests'),
          BottomNavigationBarItem(icon: const Icon(Icons.settings), label: isRu ? 'Настройки' : 'Settings'),
        ],
      ),
    );
  }
}
