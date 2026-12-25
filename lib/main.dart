import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

void main() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: TranslatorProHome(),
  ));
}

class ChatMessage {
  final String id;
  final String orig;
  final String trans;
  final bool isEn;
  ChatMessage({required this.id, required this.orig, required this.trans, required this.isEn});
}

class BouncyButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final Color color;
  final double radius;

  const BouncyButton({
    super.key,
    required this.child,
    required this.onTap,
    required this.color,
    this.radius = 16,
  });

  @override
  State<BouncyButton> createState() => _BouncyButtonState();
}

class _BouncyButtonState extends State<BouncyButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        HapticFeedback.lightImpact();
        setState(() => _pressed = true);
      },
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(widget.radius),
            boxShadow: _pressed
                ? []
                : [
                    BoxShadow(
                      color: widget.color.withValues(alpha: 0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
class TranslatorProHome extends StatefulWidget {
  const TranslatorProHome({super.key});

  @override
  State<TranslatorProHome> createState() => _TranslatorProHomeState();
}

class _TranslatorProHomeState extends State<TranslatorProHome> {
  Color bgColor = const Color(0xFFF4F6F9);
  Color enBubble = const Color(0xFFE0F2FE);
  Color ruBubble = const Color(0xFFDCFCE7);
  Color topColor = const Color(0xFF6D28D9);
  double cornerRadius = 18.0;
  double fontSize = 16.0;

  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final TextEditingController _inputCtrl = TextEditingController();
  final List<ChatMessage> _messages = [];

  bool _isListening = false;
  bool _manualIsEn = true;
  String _status = 'Готов к работе';

  List<Map<String, String>> _enVoices = [];
  List<Map<String, String>> _ruVoices = [];
  String? _selectedEnVoice;
  String? _selectedRuVoice;
  double _enRate = 0.5;
  double _ruRate = 0.5;
  double _enPitch = 1.0;
  double _ruPitch = 1.0;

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
  Future<void> _loadAll() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      bgColor = Color(p.getInt('bg') ?? bgColor.toARGB32());
      enBubble = Color(p.getInt('en') ?? enBubble.toARGB32());
      ruBubble = Color(p.getInt('ru') ?? ruBubble.toARGB32());
      topColor = Color(p.getInt('top') ?? topColor.toARGB32());
      cornerRadius = p.getDouble('radius') ?? 18.0;
      fontSize = p.getDouble('fontSize') ?? 16.0;
      _enRate = p.getDouble('enRate') ?? 0.5;
      _ruRate = p.getDouble('ruRate') ?? 0.5;
      _enPitch = p.getDouble('enPitch') ?? 1.0;
      _ruPitch = p.getDouble('ruPitch') ?? 1.0;
      _selectedEnVoice = p.getString('enVoice');
      _selectedRuVoice = p.getString('ruVoice');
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
    await p.setDouble('enRate', _enRate);
    await p.setDouble('ruRate', _ruRate);
    await p.setDouble('enPitch', _enPitch);
    await p.setDouble('ruPitch', _ruPitch);
    if (_selectedEnVoice != null) await p.setString('enVoice', _selectedEnVoice!);
    if (_selectedRuVoice != null) await p.setString('ruVoice', _selectedRuVoice!);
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
          if (locale.startsWith('en')) {
            enList.add({'name': name, 'locale': v['locale'].toString()});
          } else if (locale.startsWith('ru')) {
            ruList.add({'name': name, 'locale': v['locale'].toString()});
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
      _status = 'Скачиваю офлайн-базу EN и RU (~60 МБ)...';
    });
    try {
      await _modelManager.downloadModel(TranslateLanguage.english.bcpCode);
      await _modelManager.downloadModel(TranslateLanguage.russian.bcpCode);
      await _checkOfflineModels();
      setState(() => _status = 'Офлайн-база готова!');
    } catch (e) {
      setState(() => _status = 'Ошибка загрузки офлайн-базы');
    } finally {
      setState(() => _isDownloadingOffline = false);
    }
  }
  Future<String> _smartTranslate(String text, bool fromEn) async {
    try {
      final sl = fromEn ? 'en' : 'ru';
      final tl = fromEn ? 'ru' : 'en';
      final uri = Uri.https('translate.googleapis.com', '/translate_a/single', {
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
      _status = 'Комната $code активна (${isEnglishSide ? "Англ" : "Русс"})';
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
              final msg = ChatMessage(
                id: id,
                orig: item['orig'].toString(),
                trans: item['trans'].toString(),
                isEn: item['isEn'] == true,
              );
              setState(() => _messages.add(msg));
              if (msg.isEn != _iAmEnglishSide) {
                await _speak(msg.trans, !_iAmEnglishSide);
              }
            }
          }
        }
      } catch (_) {}
    });
  }

  Future<void> _pushToRoom(ChatMessage msg) async {
    if (_roomCode == null) return;
    try {
      final uri = Uri.https('kvdb.io', '/A7x9mPq2L8vR4nK1/$_roomCode');
      final payload = _messages
          .map((m) => {'id': m.id, 'orig': m.orig, 'trans': m.trans, 'isEn': m.isEn})
          .toList();
      await http.post(uri, body: jsonEncode(payload));
    } catch (_) {}
  }

  Future<void> _handleText(String text, bool isEn) async {
    if (text.trim().isEmpty) return;
    setState(() => _status = 'Перевожу...');
    final translated = await _smartTranslate(text, isEn);
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    _seenIds.add(id);
    final msg = ChatMessage(id: id, orig: text, trans: translated, isEn: isEn);

    setState(() {
      _messages.add(msg);
      _status = _roomCode != null ? 'Комната $_roomCode' : 'Готов к работе';
    });

    await _pushToRoom(msg);
    await _speak(translated, !isEn);
  }

  Future<void> _listen(bool isEn) async {
    if (_isListening) {
      await _speech.stop();
      setState(() {
        _isListening = false;
        _status = 'Готов к работе';
      });
      return;
    }

    bool ok = await _speech.initialize();
    if (!ok) {
      setState(() => _status = 'Нет доступа к микрофону');
      return;
    }

    setState(() {
      _isListening = true;
      _status = isEn ? 'Слушаю английский...' : 'Слушаю русский...';
    });

    _speech.listen(
      localeId: isEn ? 'en_US' : 'ru_RU',
      onResult: (res) {
        if (res.finalResult) {
          setState(() => _isListening = false);
          _handleText(res.recognizedWords, isEn);
        }
      },
    );
  }
  void _openDesignStudio() {
    void pickWheelColor(String title, Color current, Function(Color) onApply) {
      Color temp = current;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(
            child: ColorPicker(
              pickerColor: current,
              onColorChanged: (c) => temp = c,
              enableAlpha: false,
              labelTypes: const [],
              pickerAreaHeightPercent: 0.7,
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
            ElevatedButton(
              onPressed: () {
                setState(() => onApply(temp));
                _saveAll();
                Navigator.pop(ctx);
              },
              child: const Text('Выбрать'),
            ),
          ],
        ),
      );
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Студия дизайна 🎨', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => pickWheelColor('Цвет фона', bgColor, (c) { setM(() => bgColor = c); bgColor = c; }),
                      child: const Text('Круг: Фон'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => pickWheelColor('Цвет шапки', topColor, (c) { setM(() => topColor = c); topColor = c; }),
                      child: const Text('Круг: Шапка'),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => pickWheelColor('Карточка Англ (А)', enBubble, (c) { setM(() => enBubble = c); enBubble = c; }),
                      child: const Text('Круг: Англ (А)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => pickWheelColor('Карточка Русс (Б)', ruBubble, (c) { setM(() => ruBubble = c); ruBubble = c; }),
                      child: const Text('Круг: Русс (Б)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text('Скругление краёв: ${cornerRadius.round()}'),
              Slider(
                value: cornerRadius,
                min: 2,
                max: 32,
                onChanged: (v) {
                  setM(() => cornerRadius = v);
                  setState(() => cornerRadius = v);
                  _saveAll();
                },
              ),
              Text('Размер текста: ${fontSize.round()}'),
              Slider(
                value: fontSize,
                min: 13,
                max: 24,
                onChanged: (v) {
                  setM(() => fontSize = v);
                  setState(() => fontSize = v);
                  _saveAll();
                },
              ),
              const Text('Быстрые стили:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ActionChip(
                    label: const Text('Светлый'),
                    onPressed: () {
                      setState(() {
                        bgColor = const Color(0xFFF4F6F9);
                        enBubble = const Color(0xFFE0F2FE);
                        ruBubble = const Color(0xFFDCFCE7);
                        topColor = const Color(0xFF0284C7);
                      });
                      _saveAll();
                      Navigator.pop(ctx);
                    },
                  ),
                  ActionChip(
                    label: const Text('Тёмный неон'),
                    onPressed: () {
                      setState(() {
                        bgColor = const Color(0xFF0F172A);
                        enBubble = const Color(0xFF1E293B);
                        ruBubble = const Color(0xFF312E81);
                        topColor = const Color(0xFF7C3AED);
                      });
                      _saveAll();
                      Navigator.pop(ctx);
                    },
                  ),
                  ActionChip(
                    label: const Text('Мягкий'),
                    onPressed: () {
                      setState(() {
                        bgColor = const Color(0xFFFFFBEB);
                        enBubble = const Color(0xFFFEF3C7);
                        ruBubble = const Color(0xFFFCE7F3);
                        topColor = const Color(0xFFD97706);
                      });
                      _saveAll();
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openVoiceAndOffline() {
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
                const Text('Голоса и Офлайн-база 🎙', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                if (_enVoices.isNotEmpty) ...[
                  const Text('Голос Английский:', style: TextStyle(fontWeight: FontWeight.w600)),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: _enVoices.any((v) => v['name'] == _selectedEnVoice) ? _selectedEnVoice : _enVoices.first['name'],
                    items: _enVoices
                        .map((v) => DropdownMenuItem(value: v['name'], child: Text('${v['name']} (${v['locale']})', overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (val) {
                      setM(() => _selectedEnVoice = val);
                      setState(() => _selectedEnVoice = val);
                      _saveAll();
                    },
                  ),
                ],
                Row(
                  children: [
                    Expanded(child: Text('Скорость EN: ${_enRate.toStringAsFixed(1)}')),
                    TextButton.icon(
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Тест EN'),
                      onPressed: () => _speak('Hello! How are you doing today?', true),
                    ),
                  ],
                ),
                Slider(value: _enRate, min: 0.2, max: 1.0, onChanged: (v) { setM(() => _enRate = v); setState(() => _enRate = v); _saveAll(); }),
                Text('Тон EN: ${_enPitch.toStringAsFixed(1)}'),
                Slider(value: _enPitch, min: 0.5, max: 1.5, onChanged: (v) { setM(() => _enPitch = v); setState(() => _enPitch = v); _saveAll(); }),
                const Divider(),
                if (_ruVoices.isNotEmpty) ...[
                  const Text('Голос Русский:', style: TextStyle(fontWeight: FontWeight.w600)),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: _ruVoices.any((v) => v['name'] == _selectedRuVoice) ? _selectedRuVoice : _ruVoices.first['name'],
                    items: _ruVoices
                        .map((v) => DropdownMenuItem(value: v['name'], child: Text('${v['name']} (${v['locale']})', overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (val) {
                      setM(() => _selectedRuVoice = val);
                      setState(() => _selectedRuVoice = val);
                      _saveAll();
                    },
                  ),
                ],
                Row(
                  children: [
                    Expanded(child: Text('Скорость RU: ${_ruRate.toStringAsFixed(1)}')),
                    TextButton.icon(
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Тест RU'),
                      onPressed: () => _speak('Привет! Как твои дела сегодня?', false),
                    ),
                  ],
                ),
                Slider(value: _ruRate, min: 0.2, max: 1.0, onChanged: (v) { setM(() => _ruRate = v); setState(() => _ruRate = v); _saveAll(); }),
                Text('Тон RU: ${_ruPitch.toStringAsFixed(1)}'),
                Slider(value: _ruPitch, min: 0.5, max: 1.5, onChanged: (v) { setM(() => _ruPitch = v); setState(() => _ruPitch = v); _saveAll(); }),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(_offlineDownloaded ? Icons.check_circle : Icons.download, color: _offlineDownloaded ? Colors.green : topColor),
                  title: Text(_offlineDownloaded ? 'Офлайн-база EN/RU скачана' : 'Скачать базу слов для офлайна'),
                  subtitle: const Text('Перевод без интернета (~60 МБ)'),
                  trailing: _isDownloadingOffline
                      ? const CircularProgressIndicator()
                      : ElevatedButton(
                          onPressed: _offlineDownloaded ? null : () async {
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

  void _openTwoDevicesDialog() {
    final codeCtrl = TextEditingController();
    bool chooseEn = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Связь 2 телефонов 🌐'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Введите общий 4-значный код на обоих телефонах:'),
              const SizedBox(height: 12),
              TextField(
                controller: codeCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'Например: 7492', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                title: Text(chooseEn ? 'Я говорю на Английском' : 'Я говорю на Русском'),
                value: chooseEn,
                onChanged: (v) => setD(() => chooseEn = v),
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
              child: const Text('Подключиться'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = bgColor.computeLuminance() < 0.4;
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: topColor,
        foregroundColor: Colors.white,
        title: Text(_roomCode == null ? 'Диалог EN ↔ RU' : 'Комната $_roomCode'),
        actions: [
          IconButton(icon: const Icon(Icons.public), tooltip: '2 телефона', onPressed: _openTwoDevicesDialog),
          IconButton(icon: const Icon(Icons.edit), tooltip: 'Дизайн', onPressed: _openDesignStudio),
          IconButton(icon: const Icon(Icons.record_voice_over), tooltip: 'Голоса и офлайн', onPressed: _openVoiceAndOffline),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(6),
            child: Text(_status, style: TextStyle(color: dark ? Colors.white70 : Colors.black54)),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (ctx, i) {
                final m = _messages[i];
                final card = m.isEn ? enBubble : ruBubble;
                final darkCard = card.computeLuminance() < 0.4;
                return Align(
                  alignment: m.isEn ? Alignment.centerLeft : Alignment.centerRight,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(cornerRadius),
                      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.orig, style: TextStyle(fontSize: fontSize - 3, color: darkCard ? Colors.white70 : Colors.black54)),
                        const SizedBox(height: 4),
                        Text(m.trans, style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold, color: darkCard ? Colors.white : Colors.black)),
                        IconButton(
                          icon: Icon(Icons.volume_up, size: 22, color: darkCard ? Colors.white : Colors.black87),
                          onPressed: () => _speak(m.trans, !m.isEn),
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
            child: SafeArea(
              child: Column(
                children: [
                  Row(
                    children: [
                      BouncyButton(
                        color: topColor,
                        radius: cornerRadius,
  void _openVoiceAndOffline() {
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
                const Text('Голоса и Офлайн-база 🎙', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                if (_enVoices.isNotEmpty) ...[
                  const Text('Голос Английский:', style: TextStyle(fontWeight: FontWeight.w600)),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: _enVoices.any((v) => v['name'] == _selectedEnVoice) ? _selectedEnVoice : _enVoices.first['name'],
                    items: _enVoices
                        .map((v) => DropdownMenuItem(value: v['name'], child: Text('${v['name']} (${v['locale']})', overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (val) {
                      setM(() => _selectedEnVoice = val);
                      setState(() => _selectedEnVoice = val);
                      _saveAll();
                    },
                  ),
                ],
                Row(
                  children: [
                    Expanded(child: Text('Скорость EN: ${_enRate.toStringAsFixed(1)}')),
                    TextButton.icon(
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Тест EN'),
                      onPressed: () => _speak('Hello! How are you doing today?', true),
                    ),
                  ],
                ),
                Slider(value: _enRate, min: 0.2, max: 1.0, onChanged: (v) { setM(() => _enRate = v); setState(() => _enRate = v); _saveAll(); }),
                Text('Тон EN: ${_enPitch.toStringAsFixed(1)}'),
                Slider(value: _enPitch, min: 0.5, max: 1.5, onChanged: (v) { setM(() => _enPitch = v); setState(() => _enPitch = v); _saveAll(); }),
                const Divider(),
                if (_ruVoices.isNotEmpty) ...[
                  const Text('Голос Русский:', style: TextStyle(fontWeight: FontWeight.w600)),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: _ruVoices.any((v) => v['name'] == _selectedRuVoice) ? _selectedRuVoice : _ruVoices.first['name'],
                    items: _ruVoices
                        .map((v) => DropdownMenuItem(value: v['name'], child: Text('${v['name']} (${v['locale']})', overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (val) {
                      setM(() => _selectedRuVoice = val);
                      setState(() => _selectedRuVoice = val);
                      _saveAll();
                    },
                  ),
                ],
                Row(
                  children: [
                    Expanded(child: Text('Скорость RU: ${_ruRate.toStringAsFixed(1)}')),
                    TextButton.icon(
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Тест RU'),
                      onPressed: () => _speak('Привет! Как твои дела сегодня?', false),
                    ),
                  ],
                ),
                Slider(value: _ruRate, min: 0.2, max: 1.0, onChanged: (v) { setM(() => _ruRate = v); setState(() => _ruRate = v); _saveAll(); }),
                Text('Тон RU: ${_ruPitch.toStringAsFixed(1)}'),
                Slider(value: _ruPitch, min: 0.5, max: 1.5, onChanged: (v) { setM(() => _ruPitch = v); setState(() => _ruPitch = v); _saveAll(); }),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(_offlineDownloaded ? Icons.check_circle : Icons.download, color: _offlineDownloaded ? Colors.green : topColor),
                  title: Text(_offlineDownloaded ? 'Офлайн-база EN/RU скачана' : 'Скачать базу слов для офлайна'),
                  subtitle: const Text('Перевод без интернета (~60 МБ)'),
                  trailing: _isDownloadingOffline
                      ? const CircularProgressIndicator()
                      : ElevatedButton(
                          onPressed: _offlineDownloaded ? null : () async {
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
  void _openTwoDevicesDialog() {
    final codeCtrl = TextEditingController();
    bool chooseEn = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Связь 2 телефонов 🌐'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Введите общий 4-значный код на обоих телефонах:'),
              const SizedBox(height: 12),
              TextField(
                controller: codeCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'Например: 7492', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                title: Text(chooseEn ? 'Я говорю на Английском' : 'Я говорю на Русском'),
                value: chooseEn,
                onChanged: (v) => setD(() => chooseEn = v),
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
              child: const Text('Подключиться'),
            ),
          ],
        ),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final dark = bgColor.computeLuminance() < 0.4;
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: topColor,
        foregroundColor: Colors.white,
        title: Text(_roomCode == null ? 'Диалог EN ↔ RU' : 'Комната $_roomCode'),
        actions: [
          IconButton(icon: const Icon(Icons.public), tooltip: '2 телефона', onPressed: _openTwoDevicesDialog),
          IconButton(icon: const Icon(Icons.edit), tooltip: 'Дизайн', onPressed: _openDesignStudio),
          IconButton(icon: const Icon(Icons.record_voice_over), tooltip: 'Голоса и офлайн', onPressed: _openVoiceAndOffline),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(6),
            child: Text(_status, style: TextStyle(color: dark ? Colors.white70 : Colors.black54)),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (ctx, i) {
                final m = _messages[i];
                final card = m.isEn ? enBubble : ruBubble;
                final darkCard = card.computeLuminance() < 0.4;
                return Align(
                  alignment: m.isEn ? Alignment.centerLeft : Alignment.centerRight,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(cornerRadius),
                      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.orig, style: TextStyle(fontSize: fontSize - 3, color: darkCard ? Colors.white70 : Colors.black54)),
                        const SizedBox(height: 4),
                        Text(m.trans, style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold, color: darkCard ? Colors.white : Colors.black)),
                        IconButton(
                          icon: Icon(Icons.volume_up, size: 22, color: darkCard ? Colors.white : Colors.black87),
                          onPressed: () => _speak(m.trans, !m.isEn),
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
            child: SafeArea(
              child: Column(
                children: [
                  Row(
                    children: [
                      BouncyButton(
                        color: topColor,
                        radius: cornerRadius,
                        onTap: () => setState(() => _manualIsEn = !_manualIsEn),
                        child: Text(_manualIsEn ? 'EN' : 'RU', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _inputCtrl,
                          style: TextStyle(color: dark ? Colors.white : Colors.black),
                          decoration: InputDecoration(
                            hintText: 'Написать текстом...',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(cornerRadius)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      BouncyButton(
                        color: topColor,
                        radius: cornerRadius,
                        onTap: () {
                          _handleText(_inputCtrl.text, _manualIsEn);
                          _inputCtrl.clear();
                        },
                        child: const Icon(Icons.send, color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: BouncyButton(
                          color: const Color(0xFF0284C7),
                          radius: cornerRadius,
                          onTap: () => _listen(true),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.mic, color: Colors.white),
                              SizedBox(width: 6),
                              Text('Англ (A)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: BouncyButton(
                          color: const Color(0xFF16A34A),
                          radius: cornerRadius,
                          onTap: () => _listen(false),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.mic, color: Colors.white),
                              SizedBox(width: 6),
                              Text('Русс (Б)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
