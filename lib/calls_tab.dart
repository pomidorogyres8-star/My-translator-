import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'models.dart';
import 'stickers_rewards.dart';

class DaskayCallOverlay extends StatefulWidget {
  final String peerName;
  final String peerTag;
  final bool startWithVideo;
  final bool isWorldStage;
  final Color accent;
  final bool isLight;
  final int surfaceMaterial;
  final bool isRu;
  final Future<String> Function(String text, bool fromEn) onTranslate;
  final Future<void> Function(String text, bool isEn) onSpeak;
  final VoidCallback onClose;

  const DaskayCallOverlay({
    super.key,
    required this.peerName,
    required this.peerTag,
    this.startWithVideo = true,
    this.isWorldStage = false,
    required this.accent,
    required this.isLight,
    required this.surfaceMaterial,
    required this.isRu,
    required this.onTranslate,
    required this.onSpeak,
    required this.onClose,
  });

  @override
  State<DaskayCallOverlay> createState() => _DaskayCallOverlayState();
}

class _DaskayCallOverlayState extends State<DaskayCallOverlay> {
  final SpeechToText _speech = SpeechToText();
  final TextEditingController _callChatCtrl = TextEditingController();
  final List<String> _liveCaptions = [];
  late bool _videoOn;
  bool _micOn = true;
  bool _autoDubbing = true;
  bool _handRaised = false;
  int _arFilter = 0; // 0: Чистый, 1: Неон-контур, 2: Тёплый закат, 3: Кибер-матрица
  int _seconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _videoOn = widget.startWithVideo;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
    _liveCaptions.add(widget.isRu
        ? 'Эфир защищён • Синхронный перевод RU ↔ EN активен'
        : 'Encrypted stream • Live RU ↔ EN translation active');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _speech.stop();
    _callChatCtrl.dispose();
    super.dispose();
  }

  String get _formattedTime {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _sendCallMessage(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) return;
    _callChatCtrl.clear();
    final isEn = RegExp(r'[A-Za-z]').allMatches(text).length > RegExp(r'[А-Яа-яЁё]').allMatches(text).length;
    final trans = await widget.onTranslate(text, isEn);
    if (!mounted) return;
    setState(() {
      _liveCaptions.add('Вы: $text  →  $trans');
      if (_liveCaptions.length > 6) _liveCaptions.removeAt(0);
    });
    if (_autoDubbing) {
      await widget.onSpeak(trans, !isEn);
    }
    if (widget.peerTag == '@sandbox') {
      Future.delayed(const Duration(milliseconds: 900), () async {
        if (!mounted) return;
        const replyEn = 'Loud and clear! Live video translation is working smoothly.';
        final replyRu = await widget.onTranslate(replyEn, true);
        if (!mounted) return;
        setState(() {
          _liveCaptions.add('${widget.peerName}: $replyEn  →  $replyRu');
          if (_liveCaptions.length > 6) _liveCaptions.removeAt(0);
        });
        if (_autoDubbing) await widget.onSpeak(replyRu, false);
      });
    }
  }

  Future<void> _toggleLiveMic() async {
    HapticFeedback.selectionClick();
    if (!_micOn) {
      setState(() => _micOn = true);
    }
    final ok = await _speech.initialize();
    if (!ok) return;
    await _speech.listen(
      localeId: widget.isRu ? 'ru_RU' : 'en_US',
      pauseFor: const Duration(seconds: 3),
      onResult: (r) {
        if (r.finalResult && r.recognizedWords.trim().isNotEmpty) {
          _sendCallMessage(r.recognizedWords.trim());
        }
      },
    );
  }
  @override
  Widget build(BuildContext context) {
    final txt = widget.isLight ? const Color(0xFF11131C) : Colors.white;
    const arNames = ['Чистый', 'Неон', 'Закат', 'Кибер'];
    const arColors = [Colors.transparent, Color(0xFF9B6BFF), Color(0xFFF43F5E), Color(0xFF22D3EE)];

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 88),
      child: DaskayGlassBox(
        accent: widget.accent,
        isLight: widget.isLight,
        surfaceMaterial: widget.surfaceMaterial,
        radius: 28,
        glow: true,
        child: Column(
          children: [
            Row(
              children: [
                DaskayLiveSymbol(symbolType: 'flame', color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.peerName, style: TextStyle(color: txt, fontSize: 17, fontWeight: FontWeight.bold)),
                      Text('$_formattedTime • 24 ms • HD 60 FPS', style: TextStyle(color: widget.accent, fontSize: 11, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => _arFilter = (_arFilter + 1) % 4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: widget.accent.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(12)),
                    child: Text('AR: ${arNames[_arFilter]}', style: TextStyle(color: txt, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF141326),
                      Color.lerp(const Color(0xFF0A0912), widget.accent, 0.25)!,
                    ],
                  ),
                  border: Border.all(color: widget.accent.withValues(alpha: 0.45), width: 1.4),
                ),
                child: Stack(
                  children: [
                    if (_arFilter > 0)
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          color: arColors[_arFilter].withValues(alpha: 0.16),
                        ),
                      ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DaskayMascotAvatar(presetIndex: 2, tintIndex: 1, frameStyle: _videoOn ? 2 : 1, radius: 42, accent: widget.accent),
                          const SizedBox(height: 10),
                          Text(
                            _videoOn
                                ? (widget.isRu ? 'Видеопоток HD активен' : 'HD Video Stream Active')
                                : (widget.isRu ? 'Голосовой эфир' : 'Voice Stream'),
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    if (widget.isWorldStage)
                      Positioned(
                        top: 12,
                        right: 12,
                        child: DaskayButton(
                          accent: widget.accent,
                          primary: _handRaised,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          onTap: () => setState(() => _handRaised = !_handRaised),
                          child: Text(_handRaised ? 'В очереди спикеров' : 'Поднять руку', style: const TextStyle(fontSize: 11)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ..._liveCaptions.map((line) => Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(line, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 11)),
                  )),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _callChatCtrl,
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                          decoration: InputDecoration(
                            hintText: widget.isRu ? 'Написать и перевести в эфир...' : 'Type & translate to call...',
                            hintStyle: const TextStyle(color: Colors.white38, fontSize: 11),
                            isDense: true,
                            border: InputBorder.none,
                          ),
                          onSubmitted: _sendCallMessage,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _sendCallMessage(_callChatCtrl.text),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(shape: BoxShape.circle, color: widget.accent),
                          child: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 15),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _callRoundBtn(icon: _micOn ? Icons.mic_rounded : Icons.mic_off_rounded, active: _micOn, accent: widget.accent, onTap: _toggleLiveMic),
                _callRoundBtn(icon: _autoDubbing ? Icons.record_voice_over_rounded : Icons.volume_off_rounded, active: _autoDubbing, accent: widget.accent, size: 56, onTap: () => setState(() => _autoDubbing = !_autoDubbing)),
                _callRoundBtn(icon: _videoOn ? Icons.videocam_rounded : Icons.videocam_off_rounded, active: _videoOn, accent: widget.accent, onTap: () => setState(() => _videoOn = !_videoOn)),
                _callRoundBtn(icon: Icons.call_end_rounded, active: true, accent: Colors.redAccent, onTap: widget.onClose),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _callRoundBtn({required IconData icon, required bool active, required Color accent, double size = 48, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.mediumImpact();
        onTap();
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? accent : Colors.white.withValues(alpha: 0.12),
          boxShadow: active ? [BoxShadow(color: accent.withValues(alpha: 0.42), blurRadius: 14)] : [],
        ),
        child: Icon(icon, color: Colors.white, size: size * 0.46),
      ),
    );
  }
}

