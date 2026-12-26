import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'models.dart';
import 'services.dart';
import 'stickers_rewards.dart';

class CallsTab extends StatefulWidget {
  final Color topColor;
  final bool isLight;
  final int surfaceMaterial;
  final String? roomCode;
  final bool iAmEnglishSide;
  final List<Map<String, dynamic>> roomMembers;
  final List<CallRecord> callHistory;
  final bool isRu;
  final Function(String, bool) onJoinRoom;
  final VoidCallback onLeaveRoom;
  final Function(CallRecord) onAddCall;
  final Future<String> Function(String, bool) onTranslate;
  final Future<void> Function(String, bool) onSpeak;

  const CallsTab({
    super.key,
    required this.topColor,
    this.isLight = false,
    this.surfaceMaterial = 0,
    required this.roomCode,
    required this.iAmEnglishSide,
    required this.roomMembers,
    required this.callHistory,
    required this.isRu,
    required this.onJoinRoom,
    required this.onLeaveRoom,
    required this.onAddCall,
    required this.onTranslate,
    required this.onSpeak,
  });

  @override
  State<CallsTab> createState() => _CallsTabState();
}

class _CallsTabState extends State<CallsTab> with SingleTickerProviderStateMixin {
  final TextEditingController _codeCtrl = TextEditingController();
  final SpeechToText _callSpeech = SpeechToText();
  bool _iAmEn = false;

  // Тест-звонок / Тест-видеозвонок с Alex (New York) на одном телефоне
  bool _inTestCall = false;
  bool _isVideoTest = false;
  bool _micMuted = false;
  bool _camOn = true;
  bool _alexSpeaking = false;
  int _callSeconds = 0;
  Timer? _callTimer;
  String _subOrig = '';
  String _subTrans = '';
  final List<ChatMessage> _testCallHistory = [];
  late AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _callTimer?.cancel();
    _codeCtrl.dispose();
    _pulseCtrl.dispose();
    _callSpeech.stop();
    super.dispose();
  }

  String _genCode() => (100000 + Random().nextInt(900000)).toString();

  void _startSoloTestCall(bool video) {
    setState(() {
      _inTestCall = true;
      _isVideoTest = video;
      _micMuted = false;
      _camOn = video;
      _callSeconds = 0;
      _subOrig = 'Alex: Hey! Ready to test live translation?';
      _subTrans = 'Алекс: Привет! Готов протестировать живой перевод?';
    });
    widget.onAddCall(CallRecord(roomCode: 'ALEX-NY', isVideo: video, date: 'Test Call', participants: 2));
    widget.onSpeak('Hey! Ready to test live translation?', true);
    _callTimer?.cancel();
    _callTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _callSeconds++);
    });
  }

  void _endSoloTestCall() {
    _callTimer?.cancel();
    _callSpeech.stop();
    setState(() => _inTestCall = false);
  }

  Future<void> _speakToAlexInCall() async {
    if (_micMuted) return;
    final ok = await _callSpeech.initialize();
    if (!ok) return;
    setState(() => _subOrig = widget.isRu ? 'Слушаю тебя...' : 'Listening...');
    await _callSpeech.listen(
      localeId: widget.isRu ? 'ru_RU' : 'en_US',
      pauseFor: const Duration(seconds: 3),
      onResult: (res) async {
        if (res.finalResult && res.recognizedWords.trim().isNotEmpty) {
          final mySpoken = res.recognizedWords.trim();
          final myEn = await widget.onTranslate(mySpoken, false);
          if (!mounted) return;
          setState(() {
            _subOrig = mySpoken;
            _subTrans = myEn;
            _alexSpeaking = true;
          });
          await widget.onSpeak(myEn, true);
          final alexEn = await DaskayServices.askAlexNewYorkBot(_testCallHistory, myEn);
          final alexRu = await widget.onTranslate(alexEn, true);
          if (!mounted) return;
          _testCallHistory.add(ChatMessage(id: '${DateTime.now().millisecondsSinceEpoch}', orig: alexEn, trans: alexRu, isEn: true, senderTag: '@alex_ny'));
          setState(() {
            _subOrig = 'Alex: $alexEn';
            _subTrans = alexRu;
          });
          await widget.onSpeak(alexEn, true);
          if (mounted) setState(() => _alexSpeaking = false);
        }
      },
    );
  }
  @override
  Widget build(BuildContext context) {
    final txt = widget.isLight ? const Color(0xFF11131C) : Colors.white;
    if (_inTestCall) {
      final mm = (_callSeconds ~/ 60).toString().padLeft(2, '0');
      final ss = (_callSeconds % 60).toString().padLeft(2, '0');
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 105),
        child: DaskayGlassBox(
          accent: widget.topColor,
          isLight: widget.isLight,
          surfaceMaterial: widget.surfaceMaterial,
          glow: true,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_isVideoTest ? 'Video Call • Alex (NY)' : 'Voice Call • Alex (NY)', style: TextStyle(color: txt, fontWeight: FontWeight.bold)),
                  Text('$mm:$ss', style: TextStyle(color: widget.topColor, fontWeight: FontWeight.bold)),
                ],
              ),
              const Spacer(),
              AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (_, __) => Container(
                  padding: EdgeInsets.all(14 + (_alexSpeaking ? _pulseCtrl.value * 14 : 4)),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.topColor.withValues(alpha: _alexSpeaking ? 0.28 : 0.12),
                  ),
                  child: DaskayMascotAvatar(presetIndex: 3, tintIndex: 2, frameStyle: 2, radius: 46, accent: widget.topColor),
                ),
              ),
              const SizedBox(height: 12),
              Text(_alexSpeaking ? 'Alex is speaking...' : (widget.isRu ? 'Нажми микрофон и говори по-русски' : 'Tap mic & speak'), style: TextStyle(color: widget.topColor, fontSize: 12)),
              if (_isVideoTest && _camOn) ...[
                const SizedBox(height: 10),
                DaskayGlassBox(
                  accent: widget.topColor,
                  radius: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Text(widget.isRu ? '◈ Твоя фронтальная камера активна' : '◈ Your front camera active', style: TextStyle(color: txt, fontSize: 11)),
                ),
              ],
              const Spacer(),
              DaskayGlassBox(
                accent: widget.topColor,
                isLight: widget.isLight,
                child: Column(
                  children: [
                    Text(_subOrig, textAlign: TextAlign.center, style: TextStyle(color: txt.withValues(alpha: 0.7), fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(_subTrans, textAlign: TextAlign.center, style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    icon: Icon(_micMuted ? Icons.mic_off_rounded : Icons.mic_rounded, color: _micMuted ? Colors.redAccent : txt),
                    onPressed: () => setState(() => _micMuted = !_micMuted),
                  ),
                  GestureDetector(
                    onTap: _speakToAlexInCall,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(shape: BoxShape.circle, color: widget.topColor),
                      child: const Icon(Icons.record_voice_over_rounded, color: Colors.white, size: 26),
                    ),
                  ),
                  if (_isVideoTest)
                    IconButton(
                      icon: Icon(_camOn ? Icons.videocam_rounded : Icons.videocam_off_rounded, color: txt),
                      onPressed: () => setState(() => _camOn = !_camOn),
                    ),
                  GestureDetector(
                    onTap: _endSoloTestCall,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.redAccent),
                      child: const Icon(Icons.call_end_rounded, color: Colors.white, size: 22),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        Text(widget.isRu ? 'Звонки и Пати-комнаты ✦' : 'Calls & Party Rooms ✦', style: TextStyle(color: txt, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        DaskayGlassBox(
          accent: widget.topColor,
          isLight: widget.isLight,
          surfaceMaterial: widget.surfaceMaterial,
          glow: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.isRu ? 'Тест-звонок на одном телефоне (Alex • NY)' : 'Solo Test Call (Alex • NY)', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 4),
              Text(widget.isRu ? 'Проверь живой голосовой и видео-перевод в одиночку без второго устройства' : 'Test live voice & video translation solo without a second phone', style: TextStyle(color: txt.withValues(alpha: 0.65), fontSize: 11)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: widget.topColor),
                      icon: const Icon(Icons.call_rounded, size: 17),
                      label: Text(widget.isRu ? 'Аудиозвонок' : 'Voice Call', style: const TextStyle(fontSize: 12)),
                      onPressed: () => _startSoloTestCall(false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: txt, side: BorderSide(color: widget.topColor)),
                      icon: const Icon(Icons.videocam_rounded, size: 17),
                      label: Text(widget.isRu ? 'Видеозвонок' : 'Video Call', style: const TextStyle(fontSize: 12)),
                      onPressed: () => _startSoloTestCall(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (widget.roomCode != null)
          DaskayGlassBox(
            accent: const Color(0xFF34D399),
            isLight: widget.isLight,
            surfaceMaterial: widget.surfaceMaterial,
            child: Column(
              children: [
                Text('${widget.isRu ? "Активная комната:" : "Active Room:"} #${widget.roomCode}', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                  child: QrImageView(data: 'DASKAY:${widget.roomCode}', size: 120),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton.icon(
                      icon: Icon(Icons.copy_rounded, color: widget.topColor, size: 17),
                      label: Text(widget.isRu ? 'Скопировать код' : 'Copy Code', style: TextStyle(color: widget.topColor)),
                      onPressed: () => Clipboard.setData(ClipboardData(text: widget.roomCode!)),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.exit_to_app_rounded, color: Colors.redAccent, size: 17),
                      label: Text(widget.isRu ? 'Выйти' : 'Leave', style: const TextStyle(color: Colors.redAccent)),
                      onPressed: widget.onLeaveRoom,
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          DaskayGlassBox(
            accent: widget.topColor,
            isLight: widget.isLight,
            surfaceMaterial: widget.surfaceMaterial,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.isRu ? 'Совместная комната с переводчиком' : 'Live Translator Room', style: TextStyle(color: txt, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ChoiceChip(label: const Text('Я говорю RU'), selected: !_iAmEn, onSelected: (_) => setState(() => _iAmEn = false)),
                    const SizedBox(width: 8),
                    ChoiceChip(label: const Text('I speak EN'), selected: _iAmEn, onSelected: (_) => setState(() => _iAmEn = true)),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: widget.topColor),
                    onPressed: () {
                      final code = _genCode();
                      widget.onJoinRoom(code, _iAmEn);
                      widget.onAddCall(CallRecord(roomCode: code, isVideo: false, date: 'Party Room', participants: 1));
                    },
                    child: Text(widget.isRu ? 'Создать комнату ✦' : 'Create Room ✦'),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _codeCtrl,
                        keyboardType: TextInputType.number,
                        style: TextStyle(color: txt),
                        decoration: InputDecoration(
                          hintText: widget.isRu ? '6-значный код...' : '6-digit code...',
                          hintStyle: TextStyle(color: txt.withValues(alpha: 0.4), fontSize: 12),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: widget.topColor),
                      onPressed: () {
                        if (_codeCtrl.text.trim().length >= 4) {
                          widget.onJoinRoom(_codeCtrl.text.trim(), _iAmEn);
                        }
                      },
                      child: Text(widget.isRu ? 'Войти' : 'Join'),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
