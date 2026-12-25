import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'models.dart';
import 'dialogs.dart';
import 'services.dart';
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

  // Дизайн и режимы
  Color bgColor = const Color(0xFFF4F6F9);
  Color enBubble = const Color(0xFFE0F2FE);
  Color ruBubble = const Color(0xFFDCFCE7);
  Color topColor = const Color(0xFF6D28D9);
  double cornerRadius = 18.0;
  double fontSize = 16.0;
  int cardStyle = 0;
  bool translationFirst = false;
  bool doNotDisturb = false;
  bool textOnlyMode = false;
  int translateMode = 0; // 0..4 (Режимы 1-5)

  // Перемещение кнопок (Stack/Positioned)
  bool _dragMode = false;
  Offset _enBtnPos = Offset.zero;
  Offset _ruBtnPos = Offset.zero;
  Offset _inputPos = Offset.zero;

  // Речь, озвучка, плеер
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _player = AudioPlayer();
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

  String _elevenApiKey = '';
  String? _clonedVoiceId;
  bool _useClonedVoice = false;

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
    _player.dispose();
    _enToRuOffline.close();
    _ruToEnOffline.close();
    super.dispose();
  }

  Future<void> _prewarmSpeech() async {
    _speechReady = await _speech.initialize(
      onStatus: (s) {
        if ((s == 'done' || s == 'notListening') && mounted) {
          setState(() => _isListening = false);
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
      bgColor = Color(p.getInt('bg') ?? bgColor.toARGB32());
      enBubble = Color(p.getInt('en') ?? enBubble.toARGB32());
      ruBubble = Color(p.getInt('ru') ?? ruBubble.toARGB32());
      topColor = Color(p.getInt('top') ?? topColor.toARGB32());
      cornerRadius = p.getDouble('radius') ?? 18.0;
      fontSize = p.getDouble('fontSize') ?? 16.0;
      cardStyle = p.getInt('cardStyle') ?? 0;
      translationFirst = p.getBool('transFirst') ?? false;
      doNotDisturb = p.getBool('dnd') ?? false;
      textOnlyMode = p.getBool('textOnly') ?? false;
      translateMode = p.getInt('transMode') ?? 0;
      _pinCode = p.getString('pinCode') ?? '';
      if (_pinCode.isNotEmpty) _unlocked = false;

      _enRate = p.getDouble('enRate') ?? 0.5;
      _ruRate = p.getDouble('ruRate') ?? 0.5;
      _selectedEnVoice = p.getString('enVoice');
      _selectedRuVoice = p.getString('ruVoice');
      _elevenApiKey = p.getString('elevenKey') ?? '';
      _clonedVoiceId = p.getString('clonedId');
      _useClonedVoice = p.getBool('useClone') ?? false;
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
    await p.setInt('bg', bgColor.toARGB32());
    await p.setInt('en', enBubble.toARGB32());
    await p.setInt('ru', ruBubble.toARGB32());
    await p.setInt('top', topColor.toARGB32());
    await p.setDouble('radius', cornerRadius);
    await p.setDouble('fontSize', fontSize);
    await p.setInt('cardStyle', cardStyle);
    await p.setBool('transFirst', translationFirst);
    await p.setBool('dnd', doNotDisturb);
    await p.setBool('textOnly', textOnlyMode);
    await p.setInt('transMode', translateMode);
    await p.setString('pinCode', _pinCode);
    await p.setDouble('enRate', _enRate);
    await p.setDouble('ruRate', _ruRate);
    if (_selectedEnVoice != null) await p.setString('enVoice', _selectedEnVoice!);
    if (_selectedRuVoice != null) await p.setString('ruVoice', _selectedRuVoice!);
    await p.setString('elevenKey', _elevenApiKey);
    if (_clonedVoiceId != null) await p.setString('clonedId', _clonedVoiceId!);
    await p.setBool('useClone', _useClonedVoice);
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
  Future<void> _initVoices() async {
    final raw = await _tts.getVoices;
    if (raw is List) {
      final enList = <Map<String, String>>[];
      final ruList = <Map<String, String>>[];
      for (final v in raw) {
        if (v is Map) {
          final name = v['name']?.toString() ?? '';
          final locale = v['locale']?.toString().toLowerCase() ?? '';
          if (locale.startsWith('en') && enList.length < 6) {
            final tag = locale.contains('gb') ? 'UK' : 'US';
            enList.add({'name': name, 'locale': v['locale'].toString(), 'label': 'Англ Голос ${enList.length + 1} ($tag)'});
          } else if (locale.startsWith('ru') && ruList.length < 6) {
            ruList.add({'name': name, 'locale': v['locale'].toString(), 'label': 'Русс Голос ${ruList.length + 1}'});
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
      _status = 'Скачиваю офлайн-базу (~60 МБ)...';
    });
    try {
      await _modelManager.downloadModel(TranslateLanguage.english.bcpCode);
      await _modelManager.downloadModel(TranslateLanguage.russian.bcpCode);
      await _checkOfflineModels();
      setState(() => _status = 'Офлайн-база готова');
    } catch (_) {
      setState(() => _status = 'Ошибка загрузки офлайн-базы');
    } finally {
      setState(() => _isDownloadingOffline = false);
    }
  }

  Future<String> _smartTranslate(String text, bool fromEn) async {
    final prepared = DuskayServices.applyStylePreprocess(text, translateMode);
    if (prepared.isEmpty) return text;

    try {
      final sl = fromEn ? 'en' : 'ru';
      final tl = fromEn ? 'ru' : 'en';
      final host = ['translate', 'googleapis', 'com'].join('.');
      final uri = Uri.https(host, '/translate_a/single', {
        'client': 'gtx',
        'sl': sl,
        'tl': tl,
        'dt': 't',
        'q': prepared,
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final parts = data[0] as List;
        final rawTrans = parts.map((e) => e[0].toString()).join('');
        return DuskayServices.applyStylePostprocess(rawTrans, translateMode, !fromEn);
      }
    } catch (_) {}

    if (_offlineDownloaded) {
      final off = fromEn
          ? await _enToRuOffline.translateText(prepared)
          : await _ruToEnOffline.translateText(prepared);
      return DuskayServices.applyStylePostprocess(off, translateMode, !fromEn);
    }
    return 'Нет сети (скачайте офлайн-базу в настройках)';
  }
  Future<void> _speak(String text, bool speakEn, {bool slow = false}) async {
    if (doNotDisturb && !slow) return;
    await _tts.stop();
    await _player.stop();

    if (_useClonedVoice && _elevenApiKey.isNotEmpty && _clonedVoiceId != null && !slow) {
      setState(() => _status = 'Озвучиваю твоим голосом...');
      final path = await DuskayServices.synthesizeClonedVoice(
        apiKey: _elevenApiKey,
        voiceId: _clonedVoiceId!,
        text: text,
      );
      setState(() => _status = _roomCode != null ? 'Комната $_roomCode' : 'Онлайн • Готов');
      if (path != null) {
        await _player.play(DeviceFileSource(path));
        return;
      }
    }

    await _tts.setLanguage(speakEn ? 'en-US' : 'ru-RU');
    final voiceName = speakEn ? _selectedEnVoice : _selectedRuVoice;
    if (voiceName != null) {
      final list = speakEn ? _enVoices : _ruVoices;
      final found = list.where((v) => v['name'] == voiceName).toList();
      if (found.isNotEmpty) {
        await _tts.setVoice({'name': found.first['name']!, 'locale': found.first['locale']!});
      }
    }
    final baseRate = speakEn ? _enRate : _ruRate;
    await _tts.setSpeechRate(slow ? baseRate * 0.65 : baseRate);
    await _tts.setPitch(1.0);
    await _tts.speak(text);
  }

  void _startRoomSync(String code, bool isEnglishSide) {
    _syncTimer?.cancel();
    setState(() {
      _roomCode = code;
      _iAmEnglishSide = isEnglishSide;
      _peerStatus = 'В сети • Комната $code';
      _status = 'Комната $code (${isEnglishSide ? "EN" : "RU"})';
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
                _peerStatus = 'Активен только что';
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
      _status = 'Перевожу...';
    });

    final translated = (type == 'text') ? await _smartTranslate(text, isEn) : text;
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    _seenIds.add(id);
    final msg = ChatMessage(id: id, orig: text, trans: translated, isEn: isEn, type: type, extra: extra);

    final wordsCount = text.trim().split(RegExp(r'\s+')).length;
    setState(() {
      _messages.add(msg);
      _totalWords += wordsCount;
      _status = _roomCode != null ? 'Комната $_roomCode' : 'Онлайн • Готов';
    });

    await _saveAll();
    await _saveLists();
    await _pushToRoom();
    if (type == 'text') {
      await _speak(translated, !isEn);
    }
  }

  Future<void> _listen(bool isEn) async {
    if (_isListening) {
      await _speech.stop();
      setState(() {
        _isListening = false;
        _liveWords = '';
        _status = 'Онлайн • Готов';
      });
      return;
    }

    if (!_speechReady) {
      _speechReady = await _speech.initialize();
      if (!_speechReady) {
        setState(() => _status = 'Нет доступа к микрофону');
        return;
      }
    }

    setState(() {
      _isListening = true;
      _listeningEn = isEn;
      _liveWords = '';
      _status = isEn ? 'Слушаю английский...' : 'Слушаю русский...';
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
    final stickers = ['👋', '👍', '❤️', '😂', '🙏', '🔥', '🎉', '🤝'];
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Стикеры и Эмодзи 😊', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              children: stickers.map((s) => GestureDetector(
                    onTap: () {
                      Navigator.pop(ctx);
                      _handleText(s, _manualIsEn, type: 'sticker');
                    },
                    child: Text(s, style: const TextStyle(fontSize: 30)),
                  )).toList(),
            ),
            const Divider(),
            ListTile(
              leading: Icon(Icons.attach_file, color: topColor),
              title: const Text('Отправить фото, аудио или документ'),
              onTap: () async {
                Navigator.pop(ctx);
                final res = await FilePicker.platform.pickFiles();
                if (res != null && res.files.single.name.isNotEmpty) {
                  _handleText('📎 Файл: ${res.files.single.name}', _manualIsEn, type: 'file', extra: res.files.single.path);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.location_on, color: Colors.red),
              title: const Text('Отправить мою геолокацию (по согласию)'),
              onTap: () async {
                Navigator.pop(ctx);
                setState(() => _status = 'Определяю координаты...');
                final link = await DuskayServices.getCurrentLocationLink();
                setState(() => _status = 'Онлайн • Готов');
                if (link != null) {
                  _handleText('📍 Моя геолокация на карте', _manualIsEn, type: 'location', extra: link);
                }
              },
            ),
            ListTile(
              leading: Icon(Icons.chat_bubble_outline, color: topColor),
              title: const Text('Шпаргалка быстрых фраз'),
              onTap: () {
                Navigator.pop(ctx);
                showQuickPhrasesSheet(context: context, onSelect: (txt, isEn) => _handleText(txt, isEn));
              },
            ),
          ],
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
      top: pos.dy.clamp(75.0, maxH),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanUpdate: _dragMode
            ? (d) {
                onMove(Offset(
                  (pos.dx + d.delta.dx).clamp(8.0, maxW),
                  (pos.dy + d.delta.dy).clamp(75.0, maxH),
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
    final modeNames = ['1. Разговорный', '2. Дружеский', '3. Деловой', '4. Краткий', '5. Дословный'];

    final defInput = Offset(12, h - (textOnlyMode ? 72 : 136));
    final defEn = Offset(12, h - 68);
    final defRu = Offset(w / 2 + 5, h - 68);

    final curInput = (_inputPos == Offset.zero) ? defInput : _inputPos;
    final curEn = (_enBtnPos == Offset.zero) ? defEn : _enBtnPos;
    final curRu = (_ruBtnPos == Offset.zero) ? defRu : _ruBtnPos;

    return Stack(
      children: [
        Column(
          children: [
            // Панель выбора 5 режимов перевода (1..5)
            SizedBox(
              height: 40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: 5,
                itemBuilder: (ctx, i) {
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
                },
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
                    const Text('Тяни кнопки пальцем ✥', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black87)),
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
                          child: const Text('Сброс'),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            setState(() => _dragMode = false);
                            _saveAll();
                          },
                          child: const Text('Готово'),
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
                decoration: BoxDecoration(color: topColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                child: Text('🎙 $_liveWords', style: TextStyle(fontStyle: FontStyle.italic, color: dark ? Colors.white : Colors.black87)),
              ),

            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 165),
                itemCount: _messages.length,
                itemBuilder: (ctx, i) {
                  final m = _messages[i];
                  final baseCard = m.isEn ? enBubble : ruBubble;
                  final darkCard = cardStyle == 0 ? baseCard.computeLuminance() < 0.4 : dark;
                  final isFav = _favorites.any((f) => f.id == m.id);

                  BoxDecoration cardDeco;
                  if (cardStyle == 1) {
                    cardDeco = BoxDecoration(
                      color: baseCard.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(cornerRadius),
                      border: Border.all(color: baseCard, width: 1.5),
                    );
                  } else if (cardStyle == 2) {
                    cardDeco = BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(cornerRadius),
                      border: Border.all(color: baseCard, width: 2.2),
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
                            Text(m.orig, style: const TextStyle(fontSize: 40))
                          else ...[
                            Text(
                              topText,
                              style: TextStyle(
                                fontSize: translationFirst ? fontSize : fontSize - 3,
                                fontWeight: translationFirst ? FontWeight.bold : FontWeight.normal,
                                color: darkCard ? Colors.white : Colors.black87,
                              ),
                            ),
                            if (m.type == 'text') ...[
                              const SizedBox(height: 4),
                              Text(
                                bottomText,
                                style: TextStyle(
                                  fontSize: translationFirst ? fontSize - 3 : fontSize,
                                  fontWeight: translationFirst ? FontWeight.normal : FontWeight.bold,
                                  color: darkCard ? Colors.white : Colors.black,
                                ),
                              ),
                            ],
                          ],
                          if (m.type == 'location' && m.extra != null)
                            TextButton.icon(
                              icon: const Icon(Icons.map, color: Colors.red),
                              label: const Text('Открыть точку на карте'),
                              onPressed: () => launchUrl(Uri.parse(m.extra!), mode: LaunchMode.externalApplication),
                            ),
                          if (m.type == 'text')
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(Icons.volume_up, size: 20, color: darkCard ? Colors.white : Colors.black87),
                                  onPressed: () => _speak(m.trans, !m.isEn),
                                ),
                                IconButton(
                                  icon: Text('0.7x', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: darkCard ? Colors.white70 : Colors.black54)),
                                  tooltip: 'Медленно',
                                  onPressed: () => _speak(m.trans, !m.isEn, slow: true),
                                ),
                                IconButton(
                                  icon: Icon(isFav ? Icons.star : Icons.star_border, size: 20, color: isFav ? Colors.amber : (darkCard ? Colors.white70 : Colors.black54)),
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

        // Перемещаемая панель ввода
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
                    decoration: const InputDecoration(hintText: 'Написать...', isDense: true, border: InputBorder.none),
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
                const Text('Введите PIN-код Duskay', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
                  child: const Text('Войти', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
        onJoinRoom: _startRoomSync,
        onLeaveRoom: () {
          _syncTimer?.cancel();
          setState(() {
            _roomCode = null;
            _peerStatus = 'Офлайн';
            _status = 'Онлайн • Готов';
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
      SettingsTab(
        bgColor: bgColor,
        enBubble: enBubble,
        ruBubble: ruBubble,
        topColor: topColor,
        cornerRadius: cornerRadius,
        fontSize: fontSize,
        cardStyle: cardStyle,
        translationFirst: translationFirst,
        doNotDisturb: doNotDisturb,
        textOnlyMode: textOnlyMode,
        pinCode: _pinCode,
        enVoices: _enVoices,
        ruVoices: _ruVoices,
        selectedEnVoice: _selectedEnVoice,
        selectedRuVoice: _selectedRuVoice,
        enRate: _enRate,
        ruRate: _ruRate,
        elevenApiKey: _elevenApiKey,
        clonedVoiceId: _clonedVoiceId,
        useClonedVoice: _useClonedVoice,
        offlineDownloaded: _offlineDownloaded,
        isDownloadingOffline: _isDownloadingOffline,
        onColorsChanged: (bg, en, ru, top) {
          setState(() {
            bgColor = bg;
            enBubble = en;
            ruBubble = ru;
            topColor = top;
          });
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
        onPrivacyChanged: (dnd, to, pin) {
          setState(() {
            doNotDisturb = dnd;
            textOnlyMode = to;
            _pinCode = pin;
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
        onCloneChanged: (key, id, use) {
          setState(() {
            _elevenApiKey = key;
            _clonedVoiceId = id;
            _useClonedVoice = use;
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
        onClearChat: () {
          setState(() {
            _messages.clear();
            _seenIds.clear();
          });
          _saveLists();
        },
        onTestSpeak: (t, en) => _speak(t, en),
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
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: topColor,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: topColor.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Row(
                children: [
                  const Icon(Icons.graphic_eq, color: Colors.white, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_roomCode == null ? 'Duskay' : 'Комната $_roomCode', style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                        Text(_status, style: const TextStyle(color: Colors.white70, fontSize: 11), overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  if (doNotDisturb) const Icon(Icons.notifications_off, color: Colors.amber, size: 20),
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
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble), label: 'Чат'),
          BottomNavigationBarItem(icon: Icon(Icons.call), label: 'Звонки'),
          BottomNavigationBarItem(icon: Icon(Icons.book), label: 'Словарь'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Настройки'),
        ],
      ),
    );
  }
}
