import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: TranslatorHome(),
  ));
}

class ChatMessage {
  final String orig;
  final String trans;
  final bool isEn;
  ChatMessage(this.orig, this.trans, this.isEn);
}

class TranslatorHome extends StatefulWidget {
  const TranslatorHome({super.key});

  @override
  State<TranslatorHome> createState() => _TranslatorHomeState();
}

class _TranslatorHomeState extends State<TranslatorHome> {
  Color bgColor = const Color(0xFFF4F6F9);
  Color enBubble = const Color(0xFFE0F2FE);
  Color ruBubble = const Color(0xFFDCFCE7);
  Color topColor = const Color(0xFF0284C7);

  final List<Color> colors = [
    const Color(0xFFF4F6F9), const Color(0xFF121212), const Color(0xFF1E293B),
    const Color(0xFFE0F2FE), const Color(0xFFDCFCE7), const Color(0xFFFEF3C7),
    const Color(0xFFFCE7F3), const Color(0xFFEDE9FE), const Color(0xFF0284C7),
    const Color(0xFF16A34A), const Color(0xFF9333EA), const Color(0xFFE11D48),
  ];

  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final TextEditingController _inputCtrl = TextEditingController();
  final List<ChatMessage> _messages = [];

  bool _isListening = false;
  bool _manualIsEn = true;
  String _status = 'Готов к работе';

  double _enRate = 0.5;
  double _ruRate = 0.5;
  double _enPitch = 1.0;
  double _ruPitch = 1.0;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      bgColor = Color(p.getInt('bg') ?? bgColor.toARGB32());
      enBubble = Color(p.getInt('en') ?? enBubble.toARGB32());
      ruBubble = Color(p.getInt('ru') ?? ruBubble.toARGB32());
      topColor = Color(p.getInt('top') ?? topColor.toARGB32());
      _enRate = p.getDouble('enRate') ?? 0.5;
      _ruRate = p.getDouble('ruRate') ?? 0.5;
      _enPitch = p.getDouble('enPitch') ?? 1.0;
      _ruPitch = p.getDouble('ruPitch') ?? 1.0;
    });
  }

  Future<void> _saveSettings() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('bg', bgColor.toARGB32());
    await p.setInt('en', enBubble.toARGB32());
    await p.setInt('ru', ruBubble.toARGB32());
    await p.setInt('top', topColor.toARGB32());
    await p.setDouble('enRate', _enRate);
    await p.setDouble('ruRate', _ruRate);
    await p.setDouble('enPitch', _enPitch);
    await p.setDouble('ruPitch', _ruPitch);
  }

  Future<String> _translate(String text, bool fromEn) async {
    try {
      final pair = fromEn ? 'en|ru' : 'ru|en';
      final uri = Uri.https('api.mymemory.translated.net', '/get', {'q': text, 'langpair': pair});
      final res = await http.get(uri);
      final data = jsonDecode(res.body);
      return data['responseData']['translatedText'] ?? 'Ошибка перевода';
    } catch (e) {
      return 'Нет интернета для перевода';
    }
  }

  Future<void> _speak(String text, bool speakEn) async {
    await _tts.stop();
    await _tts.setLanguage(speakEn ? 'en-US' : 'ru-RU');
    await _tts.setSpeechRate(speakEn ? _enRate : _ruRate);
    await _tts.setPitch(speakEn ? _enPitch : _ruPitch);
    await _tts.speak(text);
  }

  Future<void> _handleText(String text, bool isEn) async {
    if (text.trim().isEmpty) return;
    setState(() => _status = 'Перевожу...');
    final translated = await _translate(text, isEn);
    setState(() {
      _messages.add(ChatMessage(text, translated, isEn));
      _status = 'Готов к работе';
    });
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
  void _openPalette() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) {
          Widget row(String label, Color cur, Function(Color) pick) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: colors.map((c) => GestureDetector(
                      onTap: () {
                        setM(() => pick(c));
                        setState(() => pick(c));
                        _saveSettings();
                      },
                      child: Container(
                        width: 40,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(width: c == cur ? 3 : 1, color: Colors.black54),
                        ),
                      ),
                    )).toList(),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            );
          }

          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Настройка цветов', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 14),
                row('Фон экрана', bgColor, (c) => bgColor = c),
                row('Карточка Англ (A)', enBubble, (c) => enBubble = c),
                row('Карточка Русс (Б)', ruBubble, (c) => ruBubble = c),
                row('Шапка и кнопки', topColor, (c) => topColor = c),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openVoiceSettings() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Настройка голосов', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Text('Скорость Англ: ${_enRate.toStringAsFixed(1)}'),
              Slider(value: _enRate, min: 0.2, max: 1.0, onChanged: (v) { setM(() => _enRate = v); setState(() => _enRate = v); _saveSettings(); }),
              Text('Тон Англ: ${_enPitch.toStringAsFixed(1)}'),
              Slider(value: _enPitch, min: 0.5, max: 1.5, onChanged: (v) { setM(() => _enPitch = v); setState(() => _enPitch = v); _saveSettings(); }),
              const Divider(),
              Text('Скорость Русс: ${_ruRate.toStringAsFixed(1)}'),
              Slider(value: _ruRate, min: 0.2, max: 1.0, onChanged: (v) { setM(() => _ruRate = v); setState(() => _ruRate = v); _saveSettings(); }),
              Text('Тон Русс: ${_ruPitch.toStringAsFixed(1)}'),
              Slider(value: _ruPitch, min: 0.5, max: 1.5, onChanged: (v) { setM(() => _ruPitch = v); setState(() => _ruPitch = v); _saveSettings(); }),
            ],
          ),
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
        title: const Text('Диалог EN ↔ RU'),
        actions: [
          IconButton(icon: const Icon(Icons.edit), onPressed: _openPalette),
          IconButton(icon: const Icon(Icons.record_voice_over), onPressed: _openVoiceSettings),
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
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(14)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.orig, style: TextStyle(fontSize: 13, color: darkCard ? Colors.white70 : Colors.black54)),
                        const SizedBox(height: 4),
                        Text(m.trans, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: darkCard ? Colors.white : Colors.black)),
                        IconButton(
                          icon: Icon(Icons.volume_up, size: 20, color: darkCard ? Colors.white : Colors.black87),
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
                      ActionChip(
                        label: Text(_manualIsEn ? 'EN' : 'RU'),
                        onPressed: () => setState(() => _manualIsEn = !_manualIsEn),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _inputCtrl,
                          style: TextStyle(color: dark ? Colors.white : Colors.black),
                          decoration: const InputDecoration(hintText: 'Написать текстом...', border: OutlineInputBorder()),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.send, color: topColor),
                        onPressed: () {
                          _handleText(_inputCtrl.text, _manualIsEn);
                          _inputCtrl.clear();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0284C7), foregroundColor: Colors.white),
                          icon: const Icon(Icons.mic),
                          label: const Text('Англ (A)'),
                          onPressed: () => _listen(true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF16A34A), foregroundColor: Colors.white),
                          icon: const Icon(Icons.mic),
                          label: const Text('Русс (Б)'),
                          onPressed: () => _listen(false),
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
