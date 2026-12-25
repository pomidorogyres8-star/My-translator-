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
import 'models.dart';
import 'dialogs.dart';
import 'services.dart';

void main() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: DuskayHome(),
  ));
}

class DuskayHome extends StatefulWidget {
  const DuskayHome({super.key});

  @override
  State<DuskayHome> createState() => _DuskayHomeState();
}

class _DuskayHomeState extends State<DuskayHome> {
  // Настройки дизайна и карточек
  Color bgColor = const Color(0xFFF4F6F9);
  Color enBubble = const Color(0xFFE0F2FE);
  Color ruBubble = const Color(0xFFDCFCE7);
  Color topColor = const Color(0xFF6D28D9);
  double cornerRadius = 18.0;
  double fontSize = 16.0;
  int cardStyle = 0; // 0: Заливка, 1: Стекло, 2: Контур
  bool translationFirst = false;

  // Свободное перемещение кнопок (смещение от стандартной позиции)
  bool _dragMode = false;
  Offset _enBtnOffset = Offset.zero;
  Offset _ruBtnOffset = Offset.zero;
  Offset _inputBarOffset = Offset.zero;

  // Речь, озвучка и плеер
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _player = AudioPlayer();
  final TextEditingController _inputCtrl = TextEditingController();
  final List<ChatMessage> _messages = [];

  bool _speechReady = false;
  bool _isListening = false;
  bool _listeningEn = true;
  bool _manualIsEn = true;
  String _status = 'Готов к работе';
  String _liveWords = '';
  // 6 голосов EN + 6 голосов RU + Клонирование голоса
  List<Map<String, String>> _enVoices = [];
  List<Map<String, String>> _ruVoices = [];
  String? _selectedEnVoice;
  String? _selectedRuVoice;
  double _enRate = 0.5;
  double _ruRate = 0.5;
  double _enPitch = 1.0;
  double _ruPitch = 1.0;

  String _elevenApiKey = '';
  String? _clonedVoiceId;
  bool _useClonedVoice = false;
  bool _isCloning = false;

  // Офлайн-база и комнаты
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

  // Предзагрузка микрофона при открытии, чтобы не было задержки при нажатии
  Future<void> _prewarmSpeech() async {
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
      _enRate = p.getDouble('enRate') ?? 0.5;
      _ruRate = p.getDouble('ruRate') ?? 0.5;
      _enPitch = p.getDouble('enPitch') ?? 1.0;
      _ruPitch = p.getDouble('ruPitch') ?? 1.0;
      _selectedEnVoice = p.getString('enVoice');
      _selectedRuVoice = p.getString('ruVoice');
      _elevenApiKey = p.getString('elevenKey') ?? '';
      _clonedVoiceId = p.getString('clonedId');
      _useClonedVoice = p.getBool('useClone') ?? false;

      _enBtnOffset = Offset(p.getDouble('enDx') ?? 0, p.getDouble('enDy') ?? 0);
      _ruBtnOffset = Offset(p.getDouble('ruDx') ?? 0, p.getDouble('ruDy') ?? 0);
      _inputBarOffset = Offset(p.getDouble('inDx') ?? 0, p.getDouble('inDy') ?? 0);

      final savedChat = p.getString('chatHistory');
      if (savedChat != null && savedChat.isNotEmpty) {
        final List decoded = jsonDecode(savedChat);
        _messages.addAll(decoded.map((e) => ChatMessage.fromJson(e)));
        for (final m in _messages) {
          _seenIds.add(m.id);
        }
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
    await p.setDouble('enRate', _enRate);
    await p.setDouble('ruRate', _ruRate);
    await p.setDouble('enPitch', _enPitch);
    await p.setDouble('ruPitch', _ruPitch);
    if (_selectedEnVoice != null) await p.setString('enVoice', _selectedEnVoice!);
    if (_selectedRuVoice != null) await p.setString('ruVoice', _selectedRuVoice!);
    await p.setString('elevenKey', _elevenApiKey);
    if (_clonedVoiceId != null) await p.setString('clonedId', _clonedVoiceId!);
    await p.setBool('useClone', _useClonedVoice);
    await p.setDouble('enDx', _enBtnOffset.dx);
    await p.setDouble('enDy', _enBtnOffset.dy);
    await p.setDouble('ruDx', _ruBtnOffset.dx);
    await p.setDouble('ruDy', _ruBtnOffset.dy);
    await p.setDouble('inDx', _inputBarOffset.dx);
    await p.setDouble('inDy', _inputBarOffset.dy);
  }

  Future<void> _saveChat() async {
    final p = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_messages.map((m) => m.toJson()).toList());
    await p.setString('chatHistory', encoded);
  }
  // Ровно 6 понятных голосов для EN и 6 для RU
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
            enList.add({
              'name': name,
              'locale': v['locale'].toString(),
              'label': 'Англ Голос ${enList.length + 1} ($tag)',
            });
          } else if (locale.startsWith('ru') && ruList.length < 6) {
            ruList.add({
              'name': name,
              'locale': v['locale'].toString(),
              'label': 'Русс Голос ${ruList.length + 1}',
            });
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
      setState(() => _status = 'Ошибка загрузки офлайна');
    } finally {
      setState(() => _isDownloadingOffline = false);
    }
  }

  Future<String> _smartTranslate(String text, bool fromEn) async {
    try {
      final sl = fromEn ? 'en' : 'ru';
      final tl = fromEn ? 'ru' : 'en';
      final host = ['translate', 'googleapis', 'com'].join('.');
      final uri = Uri.https(host, '/translate_a/single', {
        'client': 'gtx',
        'sl': sl,
        'tl': tl,
        'dt': 't',
        'q': text,
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final parts = data[0] as List;
        return parts.map((e) => e[0].toString()).join('');
      }
    } catch (_) {}

    if (_offlineDownloaded) {
      return fromEn
          ? await _enToRuOffline.translateText(text)
          : await _ruToEnOffline.translateText(text);
    }
    return 'Нет сети (скачайте офлайн-базу в настройках)';
  }
  Future<void> _speak(String text, bool speakEn) async {
    await _tts.stop();
    await _player.stop();

    // Если включён свой клонированный голос из MP3/WAV
    if (_useClonedVoice && _elevenApiKey.isNotEmpty && _clonedVoiceId != null) {
      setState(() => _status = 'Озвучиваю твоим голосом...');
      final path = await DuskayServices.synthesizeClonedVoice(
        apiKey: _elevenApiKey,
        voiceId: _clonedVoiceId!,
        text: text,
      );
      setState(() => _status = _roomCode != null ? 'Комната $_roomCode' : 'Готов к работе');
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
    await _tts.setSpeechRate(speakEn ? _enRate : _ruRate);
    await _tts.setPitch(speakEn ? _enPitch : _ruPitch);
    await _tts.speak(text);
  }

  void _startRoomSync(String code, bool isEnglishSide) {
    _syncTimer?.cancel();
    setState(() {
      _roomCode = code;
      _iAmEnglishSide = isEnglishSide;
      _status = 'Комната $code (${isEnglishSide ? "EN" : "RU"})';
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
              setState(() => _messages.add(msg));
              _saveChat();
              if (msg.isEn != _iAmEnglishSide) {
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

  Future<void> _handleText(String text, bool isEn) async {
    if (text.trim().isEmpty) return;
    setState(() {
      _liveWords = '';
      _status = 'Перевожу...';
    });
    final translated = await _smartTranslate(text, isEn);
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    _seenIds.add(id);
    final msg = ChatMessage(id: id, orig: text, trans: translated, isEn: isEn);

    setState(() {
      _messages.add(msg);
      _status = _roomCode != null ? 'Комната $_roomCode' : 'Готов к работе';
    });

    await _saveChat();
    await _pushToRoom();
    await _speak(translated, !isEn);
  }

  // Мгновенный запуск микрофона без задержки + живой вывод слов
  Future<void> _listen(bool isEn) async {
    if (_isListening) {
      await _speech.stop();
      setState(() {
        _isListening = false;
        _liveWords = '';
        _status = 'Готов к работе';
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

  // Студия дизайна: Цветовой круг + 3 стиля карточек + порядок текста + режим ✥
  void _openDesignStudio() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Студия дизайна 🎨', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.open_with, size: 18),
                      label: Text(_dragMode ? 'Готово ✔' : 'Подвинуть кнопки'),
                      onPressed: () {
                        setState(() => _dragMode = !_dragMode);
                        Navigator.pop(ctx);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => showColorWheelDialog(
                          context: context,
                          title: 'Цвет фона',
                          current: bgColor,
                          onApply: (c) { setM(() => bgColor = c); setState(() => bgColor = c); _saveAll(); },
                        ),
                        child: const Text('Круг: Фон'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => showColorWheelDialog(
                          context: context,
                          title: 'Цвет шапки',
                          current: topColor,
                          onApply: (c) { setM(() => topColor = c); setState(() => topColor = c); _saveAll(); },
                        ),
                        child: const Text('Круг: Шапка'),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => showColorWheelDialog(
                          context: context,
                          title: 'Карточка Англ',
                          current: enBubble,
                          onApply: (c) { setM(() => enBubble = c); setState(() => enBubble = c); _saveAll(); },
                        ),
                        child: const Text('Круг: Англ'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => showColorWheelDialog(
                          context: context,
                          title: 'Карточка Русс',
                          current: ruBubble,
                          onApply: (c) { setM(() => ruBubble = c); setState(() => ruBubble = c); _saveAll(); },
                        ),
                        child: const Text('Круг: Русс'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('Стиль сообщений:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Заливка'),
                      selected: cardStyle == 0,
                      onSelected: (_) { setM(() => cardStyle = 0); setState(() => cardStyle = 0); _saveAll(); },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Стекло'),
                      selected: cardStyle == 1,
                      onSelected: (_) { setM(() => cardStyle = 1); setState(() => cardStyle = 1); _saveAll(); },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Контур'),
                      selected: cardStyle == 2,
                      onSelected: (_) { setM(() => cardStyle = 2); setState(() => cardStyle = 2); _saveAll(); },
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Перевод сверху (крупно)'),
                  value: translationFirst,
                  onChanged: (v) {
                    setM(() => translationFirst = v);
                    setState(() => translationFirst = v);
                    _saveAll();
                  },
                ),
                Text('Скругление углов: ${cornerRadius.round()}'),
                Slider(
                  value: cornerRadius,
                  min: 2,
                  max: 32,
                  onChanged: (v) { setM(() => cornerRadius = v); setState(() => cornerRadius = v); _saveAll(); },
                ),
                Text('Размер шрифта: ${fontSize.round()}'),
                Slider(
                  value: fontSize,
                  min: 13,
                  max: 24,
                  onChanged: (v) { setM(() => fontSize = v); setState(() => fontSize = v); _saveAll(); },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Настройки: 6 голосов EN/RU + Клонирование голоса из MP3/WAV + Офлайн + Очистка чата
  void _openSettingsMenu() {
    final keyCtrl = TextEditingController(text: _elevenApiKey);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Голоса и Настройки ⚙️', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    TextButton.icon(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      label: const Text('Очистить чат', style: TextStyle(color: Colors.red)),
                      onPressed: () {
                        setState(() {
                          _messages.clear();
                          _seenIds.clear();
                        });
                        _saveChat();
                        Navigator.pop(ctx);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_enVoices.isNotEmpty) ...[
                  const Text('Голос Английский (6 лучших):', style: TextStyle(fontWeight: FontWeight.w600)),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: _enVoices.any((v) => v['name'] == _selectedEnVoice) ? _selectedEnVoice : _enVoices.first['name'],
                    items: _enVoices
                        .map((v) => DropdownMenuItem(value: v['name'], child: Text(v['label'] ?? 'Англ Голос')))
                        .toList(),
                    onChanged: (val) { setM(() => _selectedEnVoice = val); setState(() => _selectedEnVoice = val); _saveAll(); },
                  ),
                ],
                Row(
                  children: [
                    Expanded(child: Text('Скорость EN: ${_enRate.toStringAsFixed(1)}')),
                    TextButton.icon(
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Тест EN'),
                      onPressed: () => _speak('Hello! Welcome to Duskay translator.', true),
                    ),
                  ],
                ),
                Slider(value: _enRate, min: 0.2, max: 1.0, onChanged: (v) { setM(() => _enRate = v); setState(() => _enRate = v); _saveAll(); }),
                const Divider(),
                if (_ruVoices.isNotEmpty) ...[
                  const Text('Голос Русский (6 лучших):', style: TextStyle(fontWeight: FontWeight.w600)),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: _ruVoices.any((v) => v['name'] == _selectedRuVoice) ? _selectedRuVoice : _ruVoices.first['name'],
                    items: _ruVoices
                        .map((v) => DropdownMenuItem(value: v['name'], child: Text(v['label'] ?? 'Русс Голос')))
                        .toList(),
                    onChanged: (val) { setM(() => _selectedRuVoice = val); setState(() => _selectedRuVoice = val); _saveAll(); },
                  ),
                ],
                Row(
                  children: [
                    Expanded(child: Text('Скорость RU: ${_ruRate.toStringAsFixed(1)}')),
                    TextButton.icon(
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Тест RU'),
                      onPressed: () => _speak('Привет! Переводчик Даскай готов к работе.', false),
                    ),
                  ],
                ),
                Slider(value: _ruRate, min: 0.2, max: 1.0, onChanged: (v) { setM(() => _ruRate = v); setState(() => _ruRate = v); _saveAll(); }),
                const Divider(),
                const Text('Свой клонированный голос (MP3 / WAV) 🧬', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                TextField(
                  controller: keyCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Вставьте ElevenLabs API Key',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) {
                    _elevenApiKey = v.trim();
                    _saveAll();
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: _isCloning
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.upload_file),
                        label: Text(_clonedVoiceId != null ? 'Голос загружен ✔' : 'Загрузить файл голоса'),
                        onPressed: _isCloning
                            ? null
                            : () async {
                                if (_elevenApiKey.isEmpty) return;
                                final picked = await FilePicker.platform.pickFiles(type: FileType.audio);
                                if (picked != null && picked.files.single.path != null) {
                                  setM(() => _isCloning = true);
                                  final id = await DuskayServices.cloneVoiceFromFile(
                                    apiKey: _elevenApiKey,
                                    filePath: picked.files.single.path!,
                                  );
                                  setM(() {
                                    _isCloning = false;
                                    if (id != null) {
                                      _clonedVoiceId = id;
                                      _useClonedVoice = true;
                                    }
                                  });
                                  setState(() {});
                                  _saveAll();
                                }
                              },
                      ),
                    ),
                  ],
                ),
                if (_clonedVoiceId != null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Озвучивать моим голосом'),
                    value: _useClonedVoice,
                    onChanged: (v) {
                      setM(() => _useClonedVoice = v);
                      setState(() => _useClonedVoice = v);
                      _saveAll();
                    },
                  ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(_offlineDownloaded ? Icons.check_circle : Icons.download, color: _offlineDownloaded ? Colors.green : topColor),
                  title: Text(_offlineDownloaded ? 'Офлайн-база EN/RU скачана' : 'Скачать базу слов для офлайна'),
                  subtitle: const Text('Перевод без интернета (~60 МБ)'),
                  trailing: _isDownloadingOffline
                      ? const CircularProgressIndicator()
                      : ElevatedButton(
                          onPressed: _offlineDownloaded
                              ? null
                              : () async {
                                  await _downloadOfflineModels();
                                  setM(() {});
                                },
                          child: Text(_offlineDownloaded ? 'Готово' : 'Скачать'),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Единое меню связи: Текстовая комната + Аудиозвонок + Видеозвонок
  void _openConnectHub() {
    final codeCtrl = TextEditingController(text: _roomCode ?? '');
    bool chooseEn = _iAmEnglishSide;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Связь на расстоянии 🌐'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Введите общий 4-значный код комнаты на обоих телефонах:'),
              const SizedBox(height: 10),
              TextField(
                controller: codeCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'Например: 7492', border: OutlineInputBorder()),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(chooseEn ? 'Я говорю на Английском' : 'Я говорю на Русском'),
                value: chooseEn,
                onChanged: (v) => setD(() => chooseEn = v),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.call),
                      label: const Text('Аудио'),
                      onPressed: () {
                        if (codeCtrl.text.trim().isNotEmpty) {
                          DuskayServices.launchCallRoom(codeCtrl.text.trim(), false);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                        icon: const Icon(Icons.videocam),
                      label: const Text('Видео'),
                      onPressed: () {
                        if (codeCtrl.text.trim().isNotEmpty) {
                          DuskayServices.launchCallRoom(codeCtrl.text.trim(), true);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            if (_roomCode != null)
              TextButton(
                onPressed: () {
                  _syncTimer?.cancel();
                  setState(() {
                    _roomCode = null;
                    _status = 'Отключено от комнаты';
                  });
                  Navigator.pop(ctx);
                },
                child: const Text('Выйти'),
              ),
            ElevatedButton(
              onPressed: () {
                if (codeCtrl.text.trim().isNotEmpty) {
                  _startRoomSync(codeCtrl.text.trim(), chooseEn);
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Текстовый чат'),
            ),
          ],
        ),
      ),
    );
  }
  Widget _draggableWrapper({
    required Widget child,
    required Offset offset,
    required Function(Offset) onDrag,
  }) {
    return Transform.translate(
      offset: offset,
      child: GestureDetector(
        onPanUpdate: _dragMode
            ? (details) {
                final next = Offset(
                  (offset.dx + details.delta.dx).clamp(-120.0, 120.0),
                  (offset.dy + details.delta.dy).clamp(-260.0, 40.0),
                );
                onDrag(next);
              }
            : null,
        child: Container(
          decoration: _dragMode
              ? BoxDecoration(
                  border: Border.all(color: Colors.amber, width: 2),
                  borderRadius: BorderRadius.circular(cornerRadius + 4),
                )
              : null,
          child: child,
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final dark = bgColor.computeLuminance() < 0.4;
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: topColor,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: topColor.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.graphic_eq, color: Colors.white, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _roomCode == null ? 'Duskay' : 'Комната $_roomCode',
                          style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          _status,
                          style: const TextStyle(color: Colors.white70, fontSize: 11),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.public, color: Colors.white, size: 21),
                    tooltip: 'Связь и звонки',
                    onPressed: _openConnectHub,
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit, color: Colors.white, size: 21),
                    tooltip: 'Студия дизайна',
                    onPressed: _openDesignStudio,
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings, color: Colors.white, size: 21),
                    tooltip: 'Голоса и настройки',
                    onPressed: _openSettingsMenu,
                  ),
                ],
              ),
            ),
            if (_dragMode)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.amber.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Тяни кнопки пальцем ✥', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _enBtnOffset = Offset.zero;
                              _ruBtnOffset = Offset.zero;
                              _inputBarOffset = Offset.zero;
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
                decoration: BoxDecoration(
                  color: topColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '🎙 $_liveWords',
                  style: TextStyle(fontStyle: FontStyle.italic, color: dark ? Colors.white : Colors.black87),
                ),
              ),

            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _messages.length,
                itemBuilder: (ctx, i) {
                  final m = _messages[i];
                  final baseCard = m.isEn ? enBubble : ruBubble;
                  final darkCard = cardStyle == 0 ? baseCard.computeLuminance() < 0.4 : dark;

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
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
                      decoration: cardDeco,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            topText,
                            style: TextStyle(
                              fontSize: translationFirst ? fontSize : fontSize - 3,
                              fontWeight: translationFirst ? FontWeight.bold : FontWeight.normal,
                              color: darkCard ? Colors.white : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            bottomText,
                            style: TextStyle(
                              fontSize: translationFirst ? fontSize - 3 : fontSize,
                              fontWeight: translationFirst ? FontWeight.normal : FontWeight.bold,
                              color: darkCard ? Colors.white : Colors.black,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(Icons.volume_up, size: 21, color: darkCard ? Colors.white : Colors.black87),
                                onPressed: () => _speak(m.trans, !m.isEn),
                              ),
                              IconButton(
                                icon: Icon(Icons.stop_circle_outlined, size: 20, color: darkCard ? Colors.white70 : Colors.black54),
                                onPressed: () async {
                                  await _tts.stop();
                                  await _player.stop();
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
            Container(
              padding: const EdgeInsets.all(10),
              color: dark ? Colors.black54 : Colors.white,
              child: Column(
                children: [
                  _draggableWrapper(
                    offset: _inputBarOffset,
                    onDrag: (o) => setState(() => _inputBarOffset = o),
                    child: Row(
                      children: [
                        BouncyButton(
                          color: topColor,
                          radius: cornerRadius,
                          onTap: () => setState(() => _manualIsEn = !_manualIsEn),
                          child: Text(_manualIsEn ? 'EN' : 'RU', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: _inputCtrl,
                            style: TextStyle(color: dark ? Colors.white : Colors.black),
                            decoration: InputDecoration(
                              hintText: 'Написать текстом...',
                              isDense: true,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(cornerRadius)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          icon: Icon(Icons.chat_bubble_outline, color: topColor),
                          tooltip: 'Быстрые фразы',
                          onPressed: () => showQuickPhrasesSheet(
                            context: context,
                            onSelect: (txt, isEn) => _handleText(txt, isEn),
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
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _draggableWrapper(
                          offset: _enBtnOffset,
                          onDrag: (o) => setState(() => _enBtnOffset = o),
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
                      const SizedBox(width: 10),
                      Expanded(
                        child: _draggableWrapper(
                          offset: _ruBtnOffset,
                          onDrag: (o) => setState(() => _ruBtnOffset = o),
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
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
